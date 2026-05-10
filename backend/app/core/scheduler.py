import logging
import datetime
import pytz
from apscheduler.schedulers.asyncio import AsyncIOScheduler
from apscheduler.triggers.cron import CronTrigger
from apscheduler.triggers.interval import IntervalTrigger

from app.services.supabase_service import supabase_service
from app.services.push_service import push_service

logger = logging.getLogger(__name__)

# Explicitly use pytz.UTC to avoid 'zoneinfo' attribute errors in Python 3.12+
scheduler = AsyncIOScheduler(timezone=pytz.UTC)

async def send_daily_engagement_push():
    """
    Background job to send an automatic push notification to users.
    Example: Send a push to users who haven't been active recently.
    """
    if not push_service.enabled or not supabase_service.enabled:
        logger.warning("Scheduler: Push or Supabase disabled. Skipping daily push.")
        return

    logger.info("Scheduler: Running daily engagement push task...")
    client = supabase_service._get_client()

    try:
        # Example logic: Get all active devices
        devices_resp = client.table("user_devices").select("fcm_token").eq("is_active", True).execute()
        tokens = list(dict.fromkeys(row["fcm_token"] for row in (devices_resp.data or []) if row.get("fcm_token")))

        if not tokens:
            logger.info("Scheduler: No active devices found to send pushes to.")
            return

        # Send a gentle reminder
        title = "Время учиться! 📚"
        body = "Не забывайте проходить тесты и повторять материал. Уделите 10 минут сегодня!"
        
        sent = push_service.send_multicast(
            tokens,
            title=title,
            body=body,
            data={"type": "automated_reminder"}
        )
        logger.info(f"Scheduler: Successfully sent automated push to {sent} devices out of {len(tokens)}.")

        # Log to notification history (as system)
        try:
            client.table("notification_logs").insert({
                "title": title,
                "body": body,
                "sent_count": sent,
                "created_at": datetime.datetime.utcnow().isoformat(),
            }).execute()
        except Exception as e:
            logger.warning(f"Scheduler: Failed to log notification: {e}")

    except Exception as e:
        logger.error(f"Scheduler: Error during daily push task: {e}")


from app.services.reminder_service import reminder_service

def dispatch_reminders_job():
    try:
        res = reminder_service.dispatch_due_reminders()
        if res.processed > 0:
            logger.info(f"Scheduler: Processed {res.processed} due reminders (sent: {res.sent}, skipped: {res.skipped}).")
    except Exception as e:
        logger.error(f"Scheduler: Error dispatching reminders: {e}")

def start_scheduler():
    """Start the APScheduler for background tasks."""
    if scheduler.running:
        return
        
    # Schedule the engagement push (daily at 10:00 UTC)
    scheduler.add_job(
        send_daily_engagement_push, 
        CronTrigger(hour=10, minute=0, timezone=pytz.UTC), 
        id="daily_engagement_push", 
        replace_existing=True
    )

    # Schedule the dynamic reminders check (every minute)
    scheduler.add_job(
        dispatch_reminders_job,
        IntervalTrigger(minutes=1),
        id="dispatch_reminders",
        replace_existing=True
    )

    scheduler.start()
    logger.info("Scheduler started successfully.")
