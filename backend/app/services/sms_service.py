"""
SMS Service — Twilio integration with console fallback.
Set SMS_ENABLED=true and fill Twilio credentials in .env
to activate real SMS in production.
"""
import os
import logging

logger = logging.getLogger(__name__)

SMS_ENABLED = os.getenv("SMS_ENABLED", "false").lower() == "true"
TWILIO_ACCOUNT_SID = os.getenv("TWILIO_ACCOUNT_SID", "")
TWILIO_AUTH_TOKEN = os.getenv("TWILIO_AUTH_TOKEN", "")
TWILIO_FROM_NUMBER = os.getenv("TWILIO_FROM_NUMBER", "")


def send_otp_sms(phone_number: str, otp_code: str) -> bool:
    """
    Send OTP via SMS. Returns True on success, False on failure.
    Falls back to console logging when SMS_ENABLED=false.
    """
    if not SMS_ENABLED:
        logger.warning(
            f"[SMS DISABLED] OTP for {phone_number}: {otp_code}"
        )
        return True  # Treat as success in development

    if not all([TWILIO_ACCOUNT_SID, TWILIO_AUTH_TOKEN, TWILIO_FROM_NUMBER]):
        logger.error(
            "SMS_ENABLED=true but Twilio credentials are missing in .env"
        )
        return False

    try:
        from twilio.rest import Client
        client = Client(TWILIO_ACCOUNT_SID, TWILIO_AUTH_TOKEN)
        message = client.messages.create(
            body=f"رمز التحقق الخاص بك في تطبيق سند هو: {otp_code}",
            from_=TWILIO_FROM_NUMBER,
            to=phone_number,
        )
        logger.info(f"SMS sent to {phone_number}. SID: {message.sid}")
        return True
    except Exception as e:
        logger.error(f"Failed to send SMS to {phone_number}: {e}")
        return False
