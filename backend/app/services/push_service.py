import logging
from typing import List, Optional

import firebase_admin
from firebase_admin import credentials, messaging

from app.core.config import settings

logger = logging.getLogger(__name__)

class PushNotificationService:
    _max_tokens_per_batch = 500

    def __init__(self):
        self._initialized = False
        self._initialize_firebase()

    def _initialize_firebase(self):
        if not settings.firebase_credentials_path:
            logger.warning("FIREBASE_CREDENTIALS_PATH not set. Push notifications are disabled.")
            return

        try:
            cred = credentials.Certificate(settings.firebase_credentials_path)
            if not firebase_admin._apps:
                firebase_admin.initialize_app(cred)
            self._initialized = True
            logger.info("Firebase Admin SDK initialized successfully.")
        except Exception as e:
            logger.error("Failed to initialize Firebase Admin SDK: %s", e)

    @property
    def enabled(self) -> bool:
        return self._initialized

    def send_multicast(self, tokens: List[str], title: str, body: str, data: Optional[dict] = None) -> int:
        """Sends a notification to multiple FCM tokens."""
        if not self.enabled or not tokens:
            return 0

        unique_tokens = list(dict.fromkeys(token for token in tokens if token))
        total_success = 0

        for start in range(0, len(unique_tokens), self._max_tokens_per_batch):
            batch = unique_tokens[start:start + self._max_tokens_per_batch]
            message = messaging.MulticastMessage(
                notification=messaging.Notification(
                    title=title,
                    body=body,
                ),
                data=self._stringify_data(data or {}),
                tokens=batch,
            )

            try:
                response = messaging.send_each_for_multicast(message)
                total_success += response.success_count
                if response.failure_count > 0:
                    failed_tokens = [
                        batch[idx]
                        for idx, resp in enumerate(response.responses)
                        if not resp.success
                    ]
                    logger.warning(
                        "Failed to send to %s devices. Failed tokens: %s",
                        response.failure_count,
                        failed_tokens,
                    )
            except Exception as e:
                logger.error("Error sending multicast message: %s", e)

        return total_success

    def send_to_user(self, user_id: str, title: str, body: str, data: Optional[dict] = None) -> int:
        """Helper function if we want to query tokens and send directly from this service."""
        from app.services.supabase_service import supabase_service
        if not self.enabled or not supabase_service.enabled:
            return 0
            
        client = supabase_service._get_client()
        response = client.table("user_devices").select("fcm_token").eq("user_id", user_id).eq("is_active", True).execute()
        tokens = [row["fcm_token"] for row in response.data or []]
        
        if tokens:
            return self.send_multicast(tokens, title, body, data)
        return 0

    def _stringify_data(self, data: dict) -> dict[str, str]:
        return {str(key): str(value) for key, value in data.items() if value is not None}

push_service = PushNotificationService()
