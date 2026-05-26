from fastapi import APIRouter, Depends, Form, HTTPException
from sqlmodel import Session, select
from sqlalchemy.orm import aliased
from app.database import engine, get_session
from app.models.user import User
from app.models.help_request import HelpRequest, HelpRequestStatus
from app.models.rating import Rating
from app.security import get_current_user

router = APIRouter()


@router.get("/ratings/volunteer")
async def get_my_ratings(
    session: Session = Depends(get_session),
    current_user: dict = Depends(get_current_user),
):
    """Return ratings for the currently authenticated volunteer."""
    volunteer_id = int(current_user["sub"])
    IndividualUser = aliased(User)
    rows = session.exec(
        select(Rating, IndividualUser)
        .join(IndividualUser, Rating.individual_id == IndividualUser.id)
        .where(Rating.volunteer_id == volunteer_id)
    ).all()

    if not rows:
        return {
            "volunteer_id": volunteer_id,
            "average_rating": 0,
            "total_ratings": 0,
            "ratings": [],
        }

    total = sum(r.rating for r, _ in rows)
    average = total / len(rows)

    return {
        "volunteer_id": volunteer_id,
        "average_rating": round(average, 2),
        "total_ratings": len(rows),
        "ratings": [
            {
                "rating": r.rating,
                "comment": r.comment,
                "individual_name": individual.name,
                "created_at": r.created_at,
            }
            for r, individual in rows
        ],
    }


@router.post("/ratings/")
async def create_rating(
    request_id: int = Form(...),
    volunteer_id: int = Form(...),
    rating: int = Form(...),
    comment: str = Form(""),
    current_user: dict = Depends(get_current_user),
):
    if rating < 1 or rating > 5:
        raise HTTPException(status_code=400, detail="التقييم يجب أن يكون بين 1 و 5")

    with Session(engine) as session:
        help_request = session.get(HelpRequest, request_id)
        if not help_request:
            raise HTTPException(status_code=404, detail="الطلب غير موجود")

        # Rule 1 – Completion: only completed requests can be rated.
        if help_request.status != HelpRequestStatus.COMPLETED:
            raise HTTPException(
                status_code=400,
                detail="لا يمكن التقييم إلا بعد اكتمال الطلب",
            )

        # Rule 2 – Ownership: only the individual who made the request can rate it.
        if int(current_user["sub"]) != help_request.individual_id:
            raise HTTPException(
                status_code=403,
                detail="You can only rate your own requests",
            )

        # Rule 3 – Correct volunteer: the rated volunteer must be the one who
        # actually served this request (prevents rating arbitrary volunteers).
        if volunteer_id != help_request.volunteer_id:
            raise HTTPException(
                status_code=400,
                detail="This volunteer did not serve this request",
            )

        existing_rating = session.exec(select(Rating).where(Rating.request_id == request_id)).first()
        if existing_rating:
            raise HTTPException(status_code=400, detail="تم تقييم هذا الطلب مسبقاً")

        new_rating = Rating(
            request_id=request_id,
            volunteer_id=volunteer_id,
            individual_id=help_request.individual_id,
            rating=rating,
            comment=comment if comment else None,
        )

        session.add(new_rating)
        session.commit()
        return {"status": "success", "message": "تم إضافة التقييم بنجاح"}


@router.get("/ratings/volunteer/{volunteer_id}")
async def get_volunteer_ratings(volunteer_id: int):
    with Session(engine) as session:
        IndividualUser = aliased(User)
        rows = session.exec(
            select(Rating, IndividualUser)
            .join(IndividualUser, Rating.individual_id == IndividualUser.id)
            .where(Rating.volunteer_id == volunteer_id)
        ).all()

        if not rows:
            return {"volunteer_id": volunteer_id, "average_rating": 0, "total_ratings": 0, "ratings": []}

        total = sum(r.rating for r, _ in rows)
        average = total / len(rows)

        return {
            "volunteer_id": volunteer_id,
            "average_rating": round(average, 2),
            "total_ratings": len(rows),
            "ratings": [
                {
                    "rating": r.rating,
                    "comment": r.comment,
                    "individual_name": individual.name,
                    "created_at": r.created_at,
                }
                for r, individual in rows
            ],
        }


@router.get("/ratings/check/{request_id}")
async def check_rating_exists(request_id: int):
    with Session(engine) as session:
        rating = session.exec(select(Rating).where(Rating.request_id == request_id)).first()
        return {"exists": rating is not None}
