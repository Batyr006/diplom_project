"""
Custom SMTP email service — like Django's email backend.

Configure via environment variables:
  SMTP_HOST=smtp.gmail.com
  SMTP_PORT=587
  SMTP_USERNAME=your-email@gmail.com
  SMTP_PASSWORD=your-app-password
  SMTP_FROM_EMAIL=your-email@gmail.com
  SMTP_FROM_NAME=My App
  SMTP_USE_TLS=true
"""

import logging
import smtplib
import ssl
from email.mime.multipart import MIMEMultipart
from email.mime.text import MIMEText
from typing import Optional

from app.core.config import settings

logger = logging.getLogger(__name__)


class EmailService:
    def __init__(self):
        self._host = settings.smtp_host
        self._port = settings.smtp_port
        self._username = settings.smtp_username
        self._password = settings.smtp_password
        self._from_email = settings.smtp_from_email or self._username
        self._from_name = settings.smtp_from_name
        self._use_tls = settings.smtp_use_tls

    @property
    def enabled(self) -> bool:
        return bool(self._host and self._username and self._password)

    def send_email(
        self,
        *,
        to_email: str,
        subject: str,
        html_body: str,
        text_body: Optional[str] = None,
    ) -> bool:
        """Send an email via SMTP. Returns True on success."""
        if not self.enabled:
            logger.warning("SMTP is not configured. Cannot send email.")
            return False

        msg = MIMEMultipart("alternative")
        msg["Subject"] = subject
        msg["From"] = f"{self._from_name} <{self._from_email}>" if self._from_name else self._from_email
        msg["To"] = to_email

        if text_body:
            msg.attach(MIMEText(text_body, "plain", "utf-8"))
        msg.attach(MIMEText(html_body, "html", "utf-8"))

        try:
            if self._use_tls:
                context = ssl.create_default_context()
                with smtplib.SMTP(self._host, self._port, timeout=15) as server:
                    server.ehlo()
                    server.starttls(context=context)
                    server.ehlo()
                    server.login(self._username, self._password)
                    server.sendmail(self._from_email, [to_email], msg.as_string())
            else:
                with smtplib.SMTP(self._host, self._port, timeout=15) as server:
                    server.ehlo()
                    if self._username:
                        server.login(self._username, self._password)
                    server.sendmail(self._from_email, [to_email], msg.as_string())

            logger.info("Email sent successfully to %s", to_email)
            return True
        except Exception as e:
            logger.error("Failed to send email to %s: %s", to_email, e, exc_info=True)
            return False

    def send_confirmation_email(self, *, to_email: str, confirmation_url: str) -> bool:
        """Send a registration confirmation email."""
        subject = "Подтвердите ваш email"
        html_body = f"""
        <div style="font-family: 'Segoe UI', Arial, sans-serif; max-width: 600px; margin: 0 auto; padding: 40px 20px;">
            <div style="background: linear-gradient(135deg, #7c3aed 0%, #a855f7 100%); border-radius: 16px; padding: 40px; text-align: center; margin-bottom: 24px;">
                <h1 style="color: white; margin: 0; font-size: 28px;">Подтверждение Email</h1>
            </div>
            <div style="background: #1e1b2e; border-radius: 12px; padding: 32px; color: #e2e8f0;">
                <p style="font-size: 16px; margin-bottom: 24px;">Здравствуйте!</p>
                <p style="font-size: 14px; color: #94a3b8; margin-bottom: 24px;">
                    Для завершения регистрации нажмите на кнопку ниже:
                </p>
                <div style="text-align: center; margin: 32px 0;">
                    <a href="{confirmation_url}" 
                       style="background: linear-gradient(135deg, #7c3aed 0%, #a855f7 100%); 
                              color: white; text-decoration: none; padding: 14px 32px; 
                              border-radius: 8px; font-weight: 600; font-size: 16px;
                              display: inline-block;">
                        Подтвердить Email
                    </a>
                </div>
                <p style="font-size: 12px; color: #64748b; margin-top: 24px;">
                    Если вы не регистрировались, просто проигнорируйте это письмо.
                </p>
            </div>
        </div>
        """
        return self.send_email(to_email=to_email, subject=subject, html_body=html_body)

    def send_password_reset_email(self, *, to_email: str, reset_url: str) -> bool:
        """Send a password reset email."""
        subject = "Сброс пароля"
        html_body = f"""
        <div style="font-family: 'Segoe UI', Arial, sans-serif; max-width: 600px; margin: 0 auto; padding: 40px 20px;">
            <div style="background: linear-gradient(135deg, #7c3aed 0%, #a855f7 100%); border-radius: 16px; padding: 40px; text-align: center; margin-bottom: 24px;">
                <h1 style="color: white; margin: 0; font-size: 28px;">Сброс пароля</h1>
            </div>
            <div style="background: #1e1b2e; border-radius: 12px; padding: 32px; color: #e2e8f0;">
                <p style="font-size: 16px; margin-bottom: 24px;">Здравствуйте!</p>
                <p style="font-size: 14px; color: #94a3b8; margin-bottom: 24px;">
                    Мы получили запрос на сброс пароля. Нажмите на кнопку ниже для создания нового пароля:
                </p>
                <div style="text-align: center; margin: 32px 0;">
                    <a href="{reset_url}" 
                       style="background: linear-gradient(135deg, #7c3aed 0%, #a855f7 100%); 
                              color: white; text-decoration: none; padding: 14px 32px; 
                              border-radius: 8px; font-weight: 600; font-size: 16px;
                              display: inline-block;">
                        Сбросить пароль
                    </a>
                </div>
                <p style="font-size: 12px; color: #64748b; margin-top: 24px;">
                    Если вы не запрашивали сброс пароля, просто проигнорируйте это письмо.
                </p>
            </div>
        </div>
        """
        return self.send_email(to_email=to_email, subject=subject, html_body=html_body)

    def send_test_email(self, *, to_email: str) -> bool:
        """Send a test email to verify SMTP configuration."""
        subject = "Тестовое письмо — SMTP работает!"
        html_body = """
        <div style="font-family: 'Segoe UI', Arial, sans-serif; max-width: 600px; margin: 0 auto; padding: 40px 20px;">
            <div style="background: linear-gradient(135deg, #10b981 0%, #059669 100%); border-radius: 16px; padding: 40px; text-align: center; margin-bottom: 24px;">
                <h1 style="color: white; margin: 0; font-size: 28px;">✅ SMTP работает!</h1>
            </div>
            <div style="background: #1e1b2e; border-radius: 12px; padding: 32px; color: #e2e8f0;">
                <p style="font-size: 16px;">Поздравляем! Настройка SMTP завершена успешно.</p>
                <p style="font-size: 14px; color: #94a3b8;">
                    Теперь ваше приложение может отправлять email для подтверждения регистрации и сброса пароля.
                </p>
            </div>
        </div>
        """
        return self.send_email(to_email=to_email, subject=subject, html_body=html_body)


email_service = EmailService()
