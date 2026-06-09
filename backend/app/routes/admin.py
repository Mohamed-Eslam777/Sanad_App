from fastapi import APIRouter, Depends, HTTPException
from fastapi.responses import FileResponse
from sqlmodel import Session, select, func
from pathlib import Path
from typing import List
from app.database import get_session, engine
from app.models.user import User, UserPublic
from app.models.help_request import HelpRequest
from app.models.rating import Rating
from app.security import get_current_user

router = APIRouter()


def _require_admin(current_user: dict) -> None:
    """Raise 403 if the JWT payload does not carry the admin role."""
    if current_user.get("role") != "admin":
        raise HTTPException(status_code=403, detail="Admin privileges required")


@router.get("/admin/users", response_model=List[UserPublic])
def get_all_users(current_user: dict = Depends(get_current_user)):
    _require_admin(current_user)
    with Session(engine) as session:
        users = session.exec(select(User)).all()
        return [UserPublic.model_validate(u) for u in users]


@router.get("/admin/volunteers-with-ratings")
async def get_volunteers_with_ratings(current_user: dict = Depends(get_current_user)):
    _require_admin(current_user)
    with Session(engine) as session:
        # Single aggregate query: fetch all volunteers with their rating stats in 2 DB round-trips.
        # Avoids N+1 session.exec(select(Rating)...) per volunteer.
        volunteers = session.exec(select(User).where(User.role == "volunteer")).all()

        # Build a lookup: volunteer_id -> (avg_rating, total_ratings) via one aggregate query.
        rating_rows = session.exec(
            select(
                Rating.volunteer_id,
                func.count(Rating.id).label("total"),
                func.avg(Rating.rating).label("avg"),
            ).group_by(Rating.volunteer_id)
        ).all()
        rating_stats = {
            row.volunteer_id: (round(row.avg, 2), row.total)
            for row in rating_rows
        }

        result = [
            {
                "id": v.id, "name": v.name, "email": v.email,
                "phone": v.phone, "age": v.age, "gender": v.gender,
                "selfie_path": v.selfie_path, "id_card_path": v.id_card_path,
                "is_active": v.is_active,
                "average_rating": rating_stats.get(v.id, (0, 0))[0],
                "total_ratings": rating_stats.get(v.id, (0, 0))[1],
            }
            for v in volunteers
        ]
        result.sort(key=lambda x: x["average_rating"])
        return result


@router.get("/admin/individuals")
async def get_all_individuals(current_user: dict = Depends(get_current_user)):
    _require_admin(current_user)
    with Session(engine) as session:
        individuals = session.exec(select(User).where(User.role == "needy")).all()

        # Single aggregate query: count requests per individual — avoids N+1 func.count per row.
        count_rows = session.exec(
            select(
                HelpRequest.individual_id,
                func.count(HelpRequest.id).label("total"),
            ).group_by(HelpRequest.individual_id)
        ).all()
        request_counts = {row.individual_id: row.total for row in count_rows}

        return [
            {
                "id": ind.id, "name": ind.name, "email": ind.email,
                "phone": ind.phone, "age": ind.age, "gender": ind.gender,
                "disability_type": ind.disability_type, "selfie_path": ind.selfie_path,
                "id_card_path": ind.id_card_path, "is_active": ind.is_active,
                "total_requests": request_counts.get(ind.id, 0),
            }
            for ind in individuals
        ]


@router.post("/admin/toggle-user-status/{user_id}")
async def toggle_user_status(user_id: int, current_user: dict = Depends(get_current_user)):
    _require_admin(current_user)
    with Session(engine) as session:
        user = session.get(User, user_id)
        if not user:
            raise HTTPException(status_code=404, detail="المستخدم غير موجود")

        user.is_active = not user.is_active
        session.add(user)
        session.commit()

        action = "تم تفعيل" if user.is_active else "تم حظر"
        return {"status": "success", "message": f"{action} المستخدم بنجاح", "is_active": user.is_active}


@router.patch("/admin/volunteers/{volunteer_id}/verify")
async def verify_volunteer(volunteer_id: int, current_user: dict = Depends(get_current_user)):
    """Mark a volunteer account as verified so they can accept help requests."""
    _require_admin(current_user)
    with Session(engine) as session:
        user = session.get(User, volunteer_id)
        if not user:
            raise HTTPException(status_code=404, detail="المستخدم غير موجود")
        if user.role != "volunteer":
            raise HTTPException(status_code=400, detail="المستخدم ليس متطوعاً")

        user.is_verified = True
        session.add(user)
        session.commit()

        return {
            "status": "success",
            "message": f"تم توثيق حساب المتطوع {user.name} بنجاح",
            "volunteer_id": volunteer_id,
            "is_verified": user.is_verified,
        }


@router.get("/admin/statistics")
async def get_admin_statistics(current_user: dict = Depends(get_current_user)):
    _require_admin(current_user)
    with Session(engine) as session:
        total_users = session.exec(select(func.count(User.id))).one()
        total_volunteers = session.exec(select(func.count(User.id)).where(User.role == "volunteer")).one()
        total_individuals = session.exec(select(func.count(User.id)).where(User.role == "needy")).one()
        total_requests = session.exec(select(func.count(HelpRequest.id))).one()
        completed_requests = session.exec(
            select(func.count(HelpRequest.id)).where(HelpRequest.status == "completed")
        ).one()
        banned_users = session.exec(select(func.count(User.id)).where(User.is_active == False)).one()

        return {
            "total_users": total_users, "total_volunteers": total_volunteers,
            "total_individuals": total_individuals, "total_requests": total_requests,
            "completed_requests": completed_requests, "banned_users": banned_users
        }


@router.get("/admin/users/{user_id}")
async def get_user_details(user_id: int, current_user: dict = Depends(get_current_user)):
    _require_admin(current_user)
    with Session(engine) as session:
        user = session.get(User, user_id)
        if not user:
            raise HTTPException(status_code=404, detail="المستخدم غير موجود")

        additional_data = {}
        if user.role == "volunteer":
            ratings = session.exec(select(Rating).where(Rating.volunteer_id == user_id)).all()
            avg_rating = 0.0
            total_ratings = len(ratings)
            if total_ratings > 0:
                avg_rating = round(sum(r.rating for r in ratings) / total_ratings, 2)

            total_accepted = session.exec(
                select(func.count(HelpRequest.id)).where(HelpRequest.volunteer_id == user_id)
            ).one()
            completed = session.exec(
                select(func.count(HelpRequest.id)).where(
                    HelpRequest.volunteer_id == user_id, HelpRequest.status == "completed"
                )
            ).one()

            additional_data = {
                "average_rating": avg_rating, "total_ratings": total_ratings,
                "total_accepted_requests": total_accepted, "completed_requests": completed
            }
        elif user.role == "needy":
            total_requests = session.exec(
                select(func.count(HelpRequest.id)).where(HelpRequest.individual_id == user_id)
            ).one()
            completed = session.exec(
                select(func.count(HelpRequest.id)).where(
                    HelpRequest.individual_id == user_id, HelpRequest.status == "completed"
                )
            ).one()

            additional_data = {"total_requests": total_requests, "completed_requests": completed}

        return {
            "id": user.id, "name": user.name, "email": user.email, "phone": user.phone,
            "role": user.role, "age": user.age, "gender": user.gender,
            "disability_type": user.disability_type, "selfie_path": user.selfie_path,
            "id_card_path": user.id_card_path, "is_active": user.is_active,
            "is_verified": user.is_verified, **additional_data
        }


@router.get("/admin/users/image/{filename}")
async def get_user_image(filename: str, current_user: dict = Depends(get_current_user)):
    _require_admin(current_user)
    if ".." in filename or "/" in filename or "\\" in filename:
        raise HTTPException(status_code=400, detail="اسم ملف غير صالح")

    file_path = Path("uploads") / filename
    if not file_path.exists() or not file_path.is_file():
        raise HTTPException(status_code=404, detail="الصورة غير موجودة")

    return FileResponse(
        path=str(file_path), media_type="image/jpeg",
        headers={"Cache-Control": "public, max-age=3600"}
    )


@router.delete("/admin/reviews/{review_id}")
async def delete_review(review_id: int, current_user: dict = Depends(get_current_user),
                        session: Session = Depends(get_session)):
    _require_admin(current_user)
    review = session.get(Rating, review_id)
    if not review:
        raise HTTPException(status_code=404, detail="التعليق غير موجود")

    session.delete(review)
    session.commit()
    return {"message": "✅ تم حذف التعليق بنجاح"}
