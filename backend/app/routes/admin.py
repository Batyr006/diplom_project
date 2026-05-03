import logging
import datetime
from collections import defaultdict
from typing import Any, Optional

from fastapi import APIRouter, Depends, HTTPException
from pydantic import BaseModel

from app.core.auth import CurrentUser, require_admin, require_superuser
from app.services.supabase_service import supabase_service
from app.services.push_service import push_service
from app.services.email_service import email_service

logger = logging.getLogger(__name__)

router = APIRouter(prefix="/api/v1/admin", tags=["admin"])


# ──────────────────── Dashboard Stats ────────────────────

@router.get("/dashboard/stats")
def get_dashboard_stats(
    period: str = "7d",
    user: CurrentUser = Depends(require_admin),
) -> dict[str, Any]:
    """Get overall dashboard stats. Accessible by admin and superuser.
    
    period: 24h, 7d, 30d, all
    """
    if not supabase_service.enabled:
        raise HTTPException(status_code=503, detail="Supabase not configured")

    client = supabase_service._get_client()
    try:
        # Total users
        users_resp = client.table("profiles").select("id", count="exact").execute()
        total_users = users_resp.count or 0

        # Period calculation
        days = _period_to_days(period)
        if days:
            period_dt = datetime.datetime.utcnow() - datetime.timedelta(days=days)
            period_iso = period_dt.isoformat()
        else:
            period_dt = datetime.datetime(2020, 1, 1)
            period_iso = period_dt.isoformat()

        # Active users
        active_resp = client.table("profiles").select("id", count="exact").gte("updated_at", period_iso).execute()
        active_users_week = active_resp.count or 0

        # Total subjects
        subjects_resp = client.table("subjects").select("id", count="exact").execute()
        total_subjects = subjects_resp.count or 0

        # Total topics
        topics_resp = client.table("topics").select("id", count="exact").execute()
        total_topics = topics_resp.count or 0

        # Total quizzes
        quizzes_resp = client.table("quiz_attempts").select("id", count="exact").execute()
        total_quizzes = quizzes_resp.count or 0

        # Average score
        avg_score = 0.0
        try:
            score_resp = client.table("quiz_attempts").select("score_percent").execute()
            scores = [row.get("score_percent") or 0 for row in (score_resp.data or []) if row.get("score_percent") is not None]
            if scores:
                avg_score = round(sum(scores) / len(scores), 1)
        except Exception:
            pass

        # Registrations chart
        chart_days = days or 365
        chart_dt = datetime.datetime.utcnow() - datetime.timedelta(days=chart_days)
        chart_iso = chart_dt.isoformat()

        reg_resp = client.table("profiles").select("created_at").gte("created_at", chart_iso).execute()
        reg_counts: dict[str, int] = defaultdict(int)
        for i in range(min(chart_days, 30)):
            d = (chart_dt + datetime.timedelta(days=i)).strftime("%Y-%m-%d")
            reg_counts[d] = 0
        for row in (reg_resp.data or []):
            day = row["created_at"][:10]
            reg_counts[day] = reg_counts.get(day, 0) + 1
        registrations_chart = [{"date": k, "count": v} for k, v in sorted(reg_counts.items())]
        # Limit chart points to last 30
        registrations_chart = registrations_chart[-30:]

        # Activity chart (quiz attempts)
        act_resp = client.table("quiz_attempts").select("created_at").gte("created_at", chart_iso).execute()
        act_counts: dict[str, int] = defaultdict(int)
        for i in range(min(chart_days, 30)):
            d = (chart_dt + datetime.timedelta(days=i)).strftime("%Y-%m-%d")
            act_counts[d] = 0
        for row in (act_resp.data or []):
            day = row["created_at"][:10]
            act_counts[day] = act_counts.get(day, 0) + 1
        activity_chart = [{"date": k, "count": v} for k, v in sorted(act_counts.items())]
        activity_chart = activity_chart[-30:]

        return {
            "total_users": total_users,
            "active_users_week": active_users_week,
            "total_subjects": total_subjects,
            "total_topics": total_topics,
            "total_quizzes": total_quizzes,
            "avg_score": avg_score,
            "registrations_chart": registrations_chart,
            "activity_chart": activity_chart,
            "push_enabled": push_service.enabled,
            "smtp_enabled": email_service.enabled,
        }
    except Exception as exc:
        logger.exception("Failed to fetch dashboard stats")
        raise HTTPException(status_code=500, detail="Failed to fetch dashboard stats") from exc


def _period_to_days(period: str) -> int:
    """Convert period string to number of days. Returns 0 for 'all'."""
    mapping = {"24h": 1, "7d": 7, "30d": 30, "all": 0}
    return mapping.get(period, 7)


# ──────────────────── Users CRUD ────────────────────

class RoleUpdateRequest(BaseModel):
    role: str


@router.get("/users")
def get_all_users(
    search: str = "",
    role: str = "",
    page: int = 1,
    per_page: int = 50,
    user: CurrentUser = Depends(require_admin),
) -> dict[str, Any]:
    """Get a list of all users with search/filter/pagination."""
    if not supabase_service.enabled:
        raise HTTPException(status_code=503, detail="Supabase not configured")

    try:
        client = supabase_service._get_client()
        query = client.table("profiles").select("id, email, full_name, role, updated_at, created_at", count="exact")

        if role and role in ("user", "admin", "superadmin"):
            query = query.eq("role", role)

        if search:
            # Search by email or full_name using ilike
            query = query.or_(f"email.ilike.%{search}%,full_name.ilike.%{search}%")

        # Pagination
        offset = (page - 1) * per_page
        query = query.order("updated_at", desc=True).range(offset, offset + per_page - 1)

        response = query.execute()
        return {
            "users": response.data or [],
            "total": response.count or 0,
            "page": page,
            "per_page": per_page,
        }
    except Exception as exc:
        logger.exception("Failed to fetch users list")
        raise HTTPException(status_code=500, detail="Failed to fetch users") from exc


@router.get("/users/{target_user_id}/stats")
def get_user_stats(
    target_user_id: str,
    user: CurrentUser = Depends(require_admin),
) -> dict[str, Any]:
    """Get stats for a specific user."""
    if not supabase_service.enabled:
        raise HTTPException(status_code=503, detail="Supabase not configured")

    client = supabase_service._get_client()
    try:
        subjects_resp = (
            client.table("subjects")
            .select("id", count="exact")
            .eq("user_id", target_user_id)
            .execute()
        )
        
        subjects_data = (
            client.table("subjects")
            .select("id")
            .eq("user_id", target_user_id)
            .execute()
        )
        subject_ids = [s["id"] for s in (subjects_data.data or [])]
        topics_count = 0
        if subject_ids:
            topics_resp = (
                client.table("topics")
                .select("id", count="exact")
                .in_("subject_id", subject_ids)
                .execute()
            )
            topics_count = topics_resp.count or 0
        
        quizzes_resp = (
            client.table("quiz_attempts")
            .select("id", count="exact")
            .eq("user_id", target_user_id)
            .execute()
        )

        return {
            "subjects_count": subjects_resp.count if subjects_resp else 0,
            "topics_count": topics_count,
            "quizzes_count": quizzes_resp.count if quizzes_resp else 0,
        }
    except Exception as exc:
        logger.exception("Failed to fetch user stats")
        raise HTTPException(status_code=500, detail="Failed to fetch user stats") from exc


@router.patch("/users/{target_user_id}/role")
def update_user_role(
    target_user_id: str,
    payload: RoleUpdateRequest,
    user: CurrentUser = Depends(require_superuser),
) -> dict[str, Any]:
    """Change a user's role. Accessible ONLY by superuser."""
    if payload.role not in ("user", "admin", "superadmin"):
        raise HTTPException(status_code=400, detail="Invalid role specified.")

    if not supabase_service.enabled:
        raise HTTPException(status_code=503, detail="Supabase not configured")

    client = supabase_service._get_client()
    try:
        response = (
            client.table("profiles")
            .update({"role": payload.role})
            .eq("id", target_user_id)
            .execute()
        )
        data = response.data or []
        if not data:
            raise HTTPException(status_code=404, detail="User not found.")
        return data[0]
    except HTTPException:
        raise
    except Exception as exc:
        logger.exception("Failed to update user role")
        raise HTTPException(status_code=500, detail="Failed to update user role") from exc


class CreateUserRequest(BaseModel):
    email: str
    password: str
    full_name: str
    role: str


@router.post("/users")
def create_user(payload: CreateUserRequest, user: CurrentUser = Depends(require_superuser)) -> dict[str, Any]:
    """Create a new user. Accessible ONLY by superuser."""
    if payload.role not in ("user", "admin", "superadmin"):
        raise HTTPException(status_code=400, detail="Invalid role specified.")

    if not supabase_service.enabled:
        raise HTTPException(status_code=503, detail="Supabase not configured")

    client = supabase_service._get_client()
    try:
        auth_resp = client.auth.admin.create_user({
            "email": payload.email,
            "password": payload.password,
            "email_confirm": True,
            "user_metadata": {
                "full_name": payload.full_name,
                "role": payload.role
            }
        })
        new_user = auth_resp.user
        
        if new_user:
            client.table("profiles").update({
                "role": payload.role, 
                "full_name": payload.full_name
            }).eq("id", new_user.id).execute()
            
        return {"id": new_user.id if new_user else None, "email": payload.email, "role": payload.role}
    except Exception as exc:
        logger.exception("Failed to create user")
        raise HTTPException(status_code=500, detail=str(exc)) from exc


@router.delete("/users/{target_user_id}")
def delete_user(target_user_id: str, user: CurrentUser = Depends(require_superuser)) -> dict[str, Any]:
    """Delete a user. Accessible ONLY by superuser."""
    if not supabase_service.enabled:
        raise HTTPException(status_code=503, detail="Supabase not configured")

    if target_user_id == user.id:
        raise HTTPException(status_code=400, detail="Cannot delete yourself.")

    client = supabase_service._get_client()
    try:
        client.auth.admin.delete_user(target_user_id)
        return {"status": "ok", "deleted_user_id": target_user_id}
    except Exception as exc:
        logger.exception("Failed to delete user")
        raise HTTPException(status_code=500, detail=str(exc)) from exc


# ──────────────────── Subjects (admin view) ────────────────────

@router.get("/subjects")
def get_all_subjects(
    user_id: str = "",
    search: str = "",
    page: int = 1,
    per_page: int = 50,
    user: CurrentUser = Depends(require_admin),
) -> dict[str, Any]:
    """Get all subjects across all users."""
    if not supabase_service.enabled:
        raise HTTPException(status_code=503, detail="Supabase not configured")

    client = supabase_service._get_client()
    try:
        query = client.table("subjects").select("id, title, user_id, created_at, updated_at", count="exact")

        if user_id:
            query = query.eq("user_id", user_id)
        if search:
            query = query.ilike("title", f"%{search}%")

        offset = (page - 1) * per_page
        query = query.order("created_at", desc=True).range(offset, offset + per_page - 1)

        response = query.execute()

        # Enrich with user email
        subjects = response.data or []
        user_ids = list(set(s.get("user_id") for s in subjects if s.get("user_id")))
        user_map: dict[str, str] = {}
        if user_ids:
            try:
                profiles = client.table("profiles").select("id, email, full_name").in_("id", user_ids).execute()
                for p in (profiles.data or []):
                    user_map[p["id"]] = p.get("email") or p.get("full_name") or p["id"]
            except Exception:
                pass

        for s in subjects:
            s["user_email"] = user_map.get(s.get("user_id", ""), "")

        return {
            "subjects": subjects,
            "total": response.count or 0,
            "page": page,
            "per_page": per_page,
        }
    except Exception as exc:
        logger.exception("Failed to fetch subjects")
        raise HTTPException(status_code=500, detail="Failed to fetch subjects") from exc


# ──────────────────── Push Notifications ────────────────────

class PushSendRequest(BaseModel):
    user_id: str
    title: str
    body: str


class PushBroadcastRequest(BaseModel):
    title: str
    body: str


@router.post("/push/send")
def send_push_to_user(
    payload: PushSendRequest,
    user: CurrentUser = Depends(require_admin),
) -> dict[str, Any]:
    """Send a push notification to a specific user."""
    if not push_service.enabled:
        raise HTTPException(status_code=503, detail="Firebase push is not configured. Set FIREBASE_CREDENTIALS_PATH.")
    
    try:
        sent = push_service.send_to_user(
            payload.user_id,
            payload.title,
            payload.body,
            {"type": "admin_push", "sender_id": user.id},
        )
        # Log notification
        _log_notification(
            sender_id=user.id,
            target_user_id=payload.user_id,
            title=payload.title,
            body=payload.body,
            sent_count=sent,
        )
        return {"status": "ok", "sent": sent}
    except Exception as exc:
        logger.exception("Failed to send push notification")
        raise HTTPException(status_code=500, detail=str(exc)) from exc


@router.post("/push/broadcast")
def broadcast_push(
    payload: PushBroadcastRequest,
    user: CurrentUser = Depends(require_superuser),
) -> dict[str, Any]:
    """Send a push notification to all users with active devices."""
    if not push_service.enabled:
        raise HTTPException(status_code=503, detail="Firebase push is not configured.")

    if not supabase_service.enabled:
        raise HTTPException(status_code=503, detail="Supabase not configured")

    client = supabase_service._get_client()
    try:
        devices = client.table("user_devices").select("fcm_token").eq("is_active", True).execute()
        tokens = list(dict.fromkeys(row["fcm_token"] for row in (devices.data or []) if row.get("fcm_token")))

        if not tokens:
            return {"status": "ok", "sent": 0, "message": "No active devices found"}

        sent = push_service.send_multicast(
            tokens,
            payload.title,
            payload.body,
            {"type": "admin_broadcast", "sender_id": user.id},
        )
        _log_notification(
            sender_id=user.id,
            target_user_id="broadcast",
            title=payload.title,
            body=payload.body,
            sent_count=sent,
        )
        return {"status": "ok", "sent": sent, "total_devices": len(tokens)}
    except Exception as exc:
        logger.exception("Failed to broadcast push notification")
        raise HTTPException(status_code=500, detail=str(exc)) from exc


@router.get("/push/history")
def get_push_history(
    page: int = 1,
    per_page: int = 20,
    user: CurrentUser = Depends(require_admin),
) -> dict[str, Any]:
    """Get push notification history."""
    if not supabase_service.enabled:
        raise HTTPException(status_code=503, detail="Supabase not configured")

    client = supabase_service._get_client()
    try:
        offset = (page - 1) * per_page
        response = (
            client.table("notification_logs")
            .select("*", count="exact")
            .order("created_at", desc=True)
            .range(offset, offset + per_page - 1)
            .execute()
        )
        return {
            "notifications": response.data or [],
            "total": response.count or 0,
            "page": page,
            "per_page": per_page,
        }
    except Exception as exc:
        # Table might not exist yet — return empty list
        logger.warning("notification_logs table not found or error: %s", exc)
        return {"notifications": [], "total": 0, "page": page, "per_page": per_page}


def _log_notification(*, sender_id: str, target_user_id: str, title: str, body: str, sent_count: int) -> None:
    """Best-effort log of sent notifications."""
    if not supabase_service.enabled:
        return
    try:
        client = supabase_service._get_client()
        client.table("notification_logs").insert({
            "sender_id": sender_id,
            "target_user_id": target_user_id,
            "title": title,
            "body": body,
            "sent_count": sent_count,
            "created_at": datetime.datetime.utcnow().isoformat(),
        }).execute()
    except Exception as exc:
        logger.warning("Failed to log notification: %s", exc)


# ──────────────────── Email ────────────────────

class EmailTestRequest(BaseModel):
    to_email: str


@router.post("/email/test")
def send_test_email(
    payload: EmailTestRequest,
    user: CurrentUser = Depends(require_admin),
) -> dict[str, Any]:
    """Send a test email to verify SMTP configuration."""
    if not email_service.enabled:
        raise HTTPException(
            status_code=503,
            detail="SMTP is not configured. Set SMTP_HOST, SMTP_USERNAME, SMTP_PASSWORD in backend/.env",
        )

    success = email_service.send_test_email(to_email=payload.to_email)
    if success:
        return {"status": "ok", "message": f"Test email sent to {payload.to_email}"}
    raise HTTPException(status_code=500, detail="Failed to send test email. Check SMTP settings and server logs.")


@router.get("/email/status")
def get_email_status(user: CurrentUser = Depends(require_admin)) -> dict[str, Any]:
    """Check SMTP configuration status."""
    from app.core.config import settings
    return {
        "smtp_enabled": email_service.enabled,
        "smtp_host": settings.smtp_host or None,
        "smtp_port": settings.smtp_port,
        "smtp_from_email": settings.smtp_from_email or settings.smtp_username or None,
    }


@router.get("/push/status")
def get_push_status(user: CurrentUser = Depends(require_admin)) -> dict[str, Any]:
    """Check Firebase push configuration status."""
    from app.core.config import settings

    total_devices = 0
    active_devices = 0
    if supabase_service.enabled:
        try:
            client = supabase_service._get_client()
            total_resp = client.table("user_devices").select("id", count="exact").execute()
            active_resp = (
                client.table("user_devices")
                .select("id", count="exact")
                .eq("is_active", True)
                .execute()
            )
            total_devices = total_resp.count or 0
            active_devices = active_resp.count or 0
        except Exception as exc:
            logger.warning("Failed to read device counts: %s", exc)

    return {
        "push_enabled": push_service.enabled,
        "firebase_credentials_configured": bool(settings.firebase_credentials_path),
        "total_devices": total_devices,
        "active_devices": active_devices,
    }
