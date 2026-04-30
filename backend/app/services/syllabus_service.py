from io import BytesIO
import logging
import re
from zipfile import BadZipFile, ZipFile
from xml.etree import ElementTree as ET

from docx import Document
from docx.document import Document as DocxDocument
from docx.oxml.table import CT_Tbl
from docx.oxml.text.paragraph import CT_P
from docx.table import Table, _Cell
from docx.text.paragraph import Paragraph
from fastapi import UploadFile
import fitz

from app.core.config import settings
from app.schemas.syllabus import (
    SyllabusAskRequest,
    SyllabusAskResponse,
    SyllabusDeleteResponse,
    SyllabusExtractTopicsRequest,
    SyllabusExtractTopicsResponse,
    SyllabusProcessResponse,
    TopicCandidate,
)
from app.services.ai_service import AIConfigurationError, AIQuotaExceededError, ai_service
from app.services.supabase_service import supabase_service

logger = logging.getLogger(__name__)


class SyllabusService:
    _allowed_extensions = {"pdf", "docx", "txt", "md", "rtf"}

    async def process_upload(
        self,
        *,
        upload: UploadFile,
        subject_title: str,
        subject_id: str | None,
        user_id: str,
        language: str,
    ) -> SyllabusProcessResponse:
        file_name = (upload.filename or "").strip()
        extension = self._extension(file_name)

        if not file_name:
            raise ValueError("Uploaded file must have a file name.")
        if extension not in self._allowed_extensions:
            raise ValueError("Unsupported file format. Allowed: PDF, DOCX, TXT, MD, RTF.")

        content = await upload.read()
        if not content:
            raise ValueError("Uploaded file is empty.")
        if len(content) > settings.max_upload_bytes:
            raise ValueError(
                f"File is too large. Maximum allowed size is {settings.max_upload_mb} MB."
            )

        logger.info(
            "syllabus.process_upload.start file=%s extension=%s size=%s subject_id=%s",
            file_name,
            extension,
            len(content),
            subject_id,
        )

        record_id: str | None = None
        storage_path: str | None = None
        extracted_text = ""
        created_record: dict | None = None
        can_persist = bool(subject_id and supabase_service.enabled)

        try:
            if can_persist:
                active_count = supabase_service.count_active_syllabuses_excluding_subject(
                    user_id=user_id,
                    subject_id=subject_id,
                )
                if active_count >= 3:
                    raise ValueError(
                        "Active syllabus limit reached. Delete an old syllabus before uploading a new one."
                    )

                supabase_service.get_subject_for_user(
                    user_id=user_id,
                    subject_id=subject_id,
                )
                supabase_service.deactivate_previous_active_syllabuses(
                    subject_id=subject_id,
                )
                storage_path = supabase_service.upload_syllabus_file(
                    user_id=user_id,
                    subject_id=subject_id,
                    file_name=file_name,
                    content=content,
                )
                created_record = supabase_service.create_syllabus_record(
                    user_id=user_id,
                    subject_id=subject_id,
                    file_name=file_name,
                    storage_path=storage_path,
                    size_bytes=len(content),
                )
                record_id = str(created_record["id"])

            try:
                extracted_text = self._extract_text(file_name=file_name, content=content)
            except ValueError as exc:
                raise ValueError(f"Syllabus text extraction failed: {exc}") from exc
            except Exception as exc:
                raise RuntimeError(f"Syllabus text extraction failed: {exc}") from exc

            if settings.enable_ocr_fallback and not self._is_text_usable(extracted_text):
                try:
                    ocr_text = self._extract_text_with_ocr(
                        file_name=file_name,
                        content=content,
                    )
                except Exception:
                    ocr_text = ""
                if len(ocr_text.strip()) > len(extracted_text.strip()):
                    extracted_text = ocr_text

            if not extracted_text.strip():
                raise ValueError(
                    "Could not extract readable text from the syllabus. "
                    "If this is a scanned PDF, OCR support is required. "
                    "If this is a DOCX, make sure the text is selectable and not embedded as images."
                )

            topics = ai_service.extract_topics(
                subject_title=subject_title,
                syllabus_text=extracted_text,
                language=language,
            )

            if record_id:
                supabase_service.update_syllabus_record_success(
                    record_id=record_id,
                    extracted_text=extracted_text,
                    topics=topics,
                )

            return SyllabusProcessResponse(
                record_id=record_id,
                subject_id=subject_id,
                file_name=file_name,
                storage_path=storage_path,
                size_bytes=len(content),
                status="ready",
                is_active=True,
                created_at=created_record["created_at"] if created_record else None,
                extracted_text=extracted_text,
                topics=topics,
                extraction_success=True,
                error_message=None,
            )
        except Exception as exc:
            logger.exception(
                "syllabus.process_upload.failed file=%s record_id=%s error=%s",
                file_name,
                record_id,
                exc,
            )
            if record_id:
                supabase_service.update_syllabus_record_failure(
                    record_id=record_id,
                    error_message=str(exc),
                    extracted_text=extracted_text.strip() or None,
                )
            raise

    def ask_question(self, *, user_id: str, payload: SyllabusAskRequest) -> SyllabusAskResponse:
        extracted_text = (payload.extracted_text or "").strip()
        source = "payload"

        if not extracted_text and payload.record_id:
            if not supabase_service.enabled:
                raise RuntimeError(
                    "Supabase persistence is disabled. record_id lookup is unavailable."
                )
            record = supabase_service.get_syllabus_record(payload.record_id, user_id=user_id)
            extracted_text = str(record.get("extracted_text") or "").strip()
            source = "record"

        if not extracted_text:
            raise ValueError("Provide extracted_text or a valid record_id.")

        answer = ai_service.answer_about_syllabus(
            syllabus_text=extracted_text,
            question=payload.question,
            subject_title=payload.subject_title,
            language=payload.language,
        )
        return SyllabusAskResponse(answer=answer, source=source)

    def extract_topics(
        self,
        *,
        user_id: str,
        payload: SyllabusExtractTopicsRequest,
    ) -> SyllabusExtractTopicsResponse:
        extracted_text = self._normalize(payload.syllabus_text)
        if not extracted_text:
            raise ValueError("Syllabus text is empty.")

        try:
            topics = ai_service.extract_topics(
                subject_title=payload.subject_title,
                syllabus_text=extracted_text,
                language=payload.language,
            )
        except ValueError as exc:
            raise ValueError(f"Syllabus topic extraction failed: {exc}") from exc
        except AIConfigurationError:
            raise
        except AIQuotaExceededError:
            raise
        except RuntimeError as exc:
            raise RuntimeError(f"Syllabus topic extraction failed: {exc}") from exc
        except Exception as exc:
            raise RuntimeError(
                f"Syllabus topic extraction failed due to an unexpected error: {exc}"
            ) from exc

        if payload.record_id:
            if not supabase_service.enabled:
                raise RuntimeError(
                    "Supabase persistence is disabled. record_id update is unavailable."
                )
            supabase_service.get_syllabus_record(payload.record_id, user_id=user_id)
            supabase_service.update_syllabus_record_success(
                record_id=payload.record_id,
                extracted_text=extracted_text,
                topics=topics,
            )

        return SyllabusExtractTopicsResponse(
            record_id=payload.record_id,
            extracted_text=extracted_text,
            topics=topics,
            extraction_success=True,
            error_message=None,
        )

    def list_records(self, *, user_id: str, subject_id: str) -> list[SyllabusProcessResponse]:
        if not supabase_service.enabled:
            raise RuntimeError(
                "Supabase persistence is disabled. Fill backend/.env to enable it."
            )
        supabase_service.get_subject_for_user(user_id=user_id, subject_id=subject_id)
        return [
            self._build_process_response(record)
            for record in supabase_service.list_syllabus_records_by_subject(subject_id)
        ]

    def list_all_records(self, *, user_id: str) -> list[SyllabusProcessResponse]:
        if not supabase_service.enabled:
            raise RuntimeError(
                "Supabase persistence is disabled. Fill backend/.env to enable it."
            )
        return [
            self._build_process_response(record)
            for record in supabase_service.list_syllabus_records_by_user(user_id)
        ]

    def get_record(self, *, user_id: str, record_id: str) -> SyllabusProcessResponse:
        if not supabase_service.enabled:
            raise RuntimeError(
                "Supabase persistence is disabled. Fill backend/.env to enable it."
            )
        return self._build_process_response(
            supabase_service.get_syllabus_record(record_id, user_id=user_id)
        )

    def delete_record(
        self,
        *,
        user_id: str,
        record_id: str,
        delete_imported_topics: bool,
    ) -> SyllabusDeleteResponse:
        if not supabase_service.enabled:
            raise RuntimeError(
                "Supabase persistence is disabled. Fill backend/.env to enable it."
            )
        supabase_service.delete_syllabus_record(
            user_id=user_id,
            record_id=record_id,
            delete_imported_topics=delete_imported_topics,
        )
        return SyllabusDeleteResponse(record_id=record_id, deleted=True)

    def _extract_text(self, *, file_name: str, content: bytes) -> str:
        extension = self._extension(file_name)
        if extension in {"txt", "md", "rtf"}:
            return self._normalize(self._decode_text(content))
        if extension == "docx":
            return self._normalize(self._extract_docx(content))
        if extension == "pdf":
            return self._normalize(self._extract_pdf(content))
        raise ValueError(f"Unsupported file format: .{extension}")

    def _extract_docx(self, content: bytes) -> str:
        document = Document(BytesIO(content))
        chunks: list[str] = []

        self._append_docx_blocks(document, chunks)
        for section in document.sections:
            self._append_docx_blocks(section.header, chunks)
            self._append_docx_blocks(section.footer, chunks)

        if chunks:
            return "\n".join(chunks)

        return self._extract_docx_xml_fallback(content)

    def _extract_pdf(self, content: bytes) -> str:
        document = fitz.open(stream=content, filetype="pdf")
        try:
            pages = [page.get_text("text") for page in document]
        finally:
            document.close()
        return "\n".join(pages)

    def _decode_text(self, content: bytes) -> str:
        for encoding in ("utf-8", "utf-8-sig", "cp1251", "latin-1"):
            try:
                return content.decode(encoding)
            except UnicodeDecodeError:
                continue
        raise ValueError("Could not decode the text file.")

    def _extract_text_with_ocr(self, *, file_name: str, content: bytes) -> str:
        extension = self._extension(file_name)
        if extension == "pdf":
            return self._normalize(self._extract_pdf_ocr(content))
        if extension == "docx":
            return self._normalize(self._extract_docx_image_ocr(content))
        return ""

    def _extract_pdf_ocr(self, content: bytes) -> str:
        document = fitz.open(stream=content, filetype="pdf")
        try:
            texts: list[str] = []
            max_pages = max(1, settings.ocr_max_pages)
            for page_index, page in enumerate(document):
                if page_index >= max_pages:
                    break
                try:
                    pix = page.get_pixmap(matrix=fitz.Matrix(2, 2), alpha=False)
                    ocr_text = self._ocr_image_bytes(pix.tobytes("png"))
                except Exception:
                    ocr_text = ""
                if ocr_text.strip():
                    texts.append(ocr_text)
            return "\n".join(texts)
        finally:
            document.close()

    def _extract_docx_image_ocr(self, content: bytes) -> str:
        texts: list[str] = []
        max_images = max(1, settings.ocr_max_docx_images)

        try:
            with ZipFile(BytesIO(content)) as archive:
                image_entries = sorted(
                    name
                    for name in archive.namelist()
                    if name.startswith("word/media/")
                )
                for entry_name in image_entries[:max_images]:
                    try:
                        image_bytes = archive.read(entry_name)
                    except KeyError:
                        continue
                    ocr_text = self._ocr_image_bytes(image_bytes)
                    if ocr_text.strip():
                        texts.append(ocr_text)
        except BadZipFile:
            return ""

        return "\n".join(texts)

    def _ocr_image_bytes(self, image_bytes: bytes) -> str:
        try:
            from PIL import Image
            import pytesseract
        except Exception:
            return ""

        try:
            if settings.tesseract_cmd:
                pytesseract.pytesseract.tesseract_cmd = settings.tesseract_cmd
            with Image.open(BytesIO(image_bytes)) as image:
                prepared = image.convert("RGB")
                return str(
                    pytesseract.image_to_string(
                        prepared,
                        lang=settings.ocr_languages,
                    )
                    or ""
                )
        except Exception:
            return ""

    def _normalize(self, raw: str) -> str:
        text = raw.replace("\r", "\n")
        text = re.sub(r"\n{3,}", "\n\n", text)
        text = re.sub(r"[ \t]+", " ", text)
        return text.strip()

    def _is_text_usable(self, text: str) -> bool:
        return len((text or "").strip()) >= max(1, settings.min_extracted_text_chars)

    def _append_docx_blocks(self, parent, chunks: list[str]) -> None:
        for block in self._iter_docx_blocks(parent):
            if isinstance(block, Paragraph):
                text = block.text.strip()
                if text:
                    chunks.append(text)
                continue

            if isinstance(block, Table):
                self._append_docx_table(block, chunks)

    def _append_docx_table(self, table: Table, chunks: list[str]) -> None:
        for row in table.rows:
            for cell in row.cells:
                self._append_docx_blocks(cell, chunks)

    def _iter_docx_blocks(self, parent):
        if isinstance(parent, DocxDocument):
            parent_element = parent.element.body
        elif isinstance(parent, _Cell):
            parent_element = parent._tc
        else:
            parent_element = parent._element

        for child in parent_element.iterchildren():
            if isinstance(child, CT_P):
                yield Paragraph(child, parent)
            elif isinstance(child, CT_Tbl):
                yield Table(child, parent)

    def _extract_docx_xml_fallback(self, content: bytes) -> str:
        namespaces = {"w": "http://schemas.openxmlformats.org/wordprocessingml/2006/main"}
        texts: list[str] = []

        try:
            with ZipFile(BytesIO(content)) as archive:
                part_names = sorted(
                    name
                    for name in archive.namelist()
                    if name.startswith("word/")
                    and name.endswith(".xml")
                    and (
                        name == "word/document.xml"
                        or "/header" in name
                        or "/footer" in name
                        or "/footnotes" in name
                        or "/endnotes" in name
                    )
                )

                for part_name in part_names:
                    xml_bytes = archive.read(part_name)
                    root = ET.fromstring(xml_bytes)
                    for node in root.findall(".//w:t", namespaces):
                        text = "".join(node.itertext()).strip()
                        if text:
                            texts.append(text)
        except (BadZipFile, ET.ParseError, KeyError):
            return ""

        return "\n".join(texts)

    def _extension(self, file_name: str) -> str:
        parts = file_name.rsplit(".", 1)
        return parts[1].lower() if len(parts) == 2 else ""

    def _build_process_response(self, record: dict) -> SyllabusProcessResponse:
        topics = [
            TopicCandidate(
                id=item.get("id"),
                title=str(item.get("title") or "").strip(),
                note=item.get("note") or None,
                sort_order=item.get("sort_order"),
                is_selected=item.get("is_selected"),
                is_imported=item.get("is_imported"),
            )
            for item in supabase_service.list_syllabus_candidate_topics(
                upload_id=str(record.get("id") or "")
            )
            if str(item.get("title") or "").strip()
        ]
        return SyllabusProcessResponse(
            record_id=record.get("id"),
            subject_id=record.get("subject_id"),
            file_name=record.get("file_name") or "",
            storage_path=record.get("storage_path"),
            size_bytes=record.get("size_bytes"),
            status=record.get("status") or "uploaded",
            is_active=bool(record.get("is_active", True)),
            created_at=record.get("created_at"),
            extracted_text=record.get("extracted_text"),
            topics=topics,
            extraction_success=bool(record.get("extraction_success")),
            error_message=record.get("error_message"),
        )


syllabus_service = SyllabusService()
