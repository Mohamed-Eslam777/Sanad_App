import asyncio
import logging
from datetime import datetime, timedelta
from sqlmodel import Session, select
from app.database import engine
from app.models.help_request import HelpRequest, HelpRequestStatus

logger = logging.getLogger(__name__)

async def cancel_expired_requests_job():
    """
    Runs in the background, checking every hour for pending requests
    that are older than 24 hours, and automatically cancels them.
    """
    logger.info("Auto-expiry background job started.")
    while True:
        try:
            with Session(engine) as session:
                # Calculate the cutoff time and convert to ISO string
                # (created_at is stored as VARCHAR — must compare like-for-like)
                cutoff_time = datetime.utcnow() - timedelta(hours=24)
                cutoff_time_str = cutoff_time.isoformat()

                # Find all pending requests older than 24 hours
                statement = select(HelpRequest).where(
                    HelpRequest.status == HelpRequestStatus.PENDING,
                    HelpRequest.created_at < cutoff_time_str
                )
                expired_requests = session.exec(statement).all()
                
                if expired_requests:
                    for req in expired_requests:
                        req.status = HelpRequestStatus.CANCELLED
                        session.add(req)
                    
                    session.commit()
                    logger.info(f"Auto-cancelled {len(expired_requests)} expired requests.")
                    
        except Exception as e:
            logger.error(f"Error in auto-expiry job: {e}")
        
        # Sleep for 1 hour (3600 seconds) before checking again
        await asyncio.sleep(3600)
