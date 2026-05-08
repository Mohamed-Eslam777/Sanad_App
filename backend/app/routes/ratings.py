from fastapi import APIRouter, Form, HTTPException
from sqlmodel import Session, select
from app.database import engine
from app.models.user import User
from app.models.help_request import HelpRequest
from app.models.rating import Rating

router = APIRouter()

@router.post("/ratings/")
async def create_rating(
    request_id: int = Form(...),
    volunteer_id: int = Form(...),
    rating: int = Form(...),
    comment: str = Form("")
):
    if rating < 1 or rating > 5:
        raise HTTPException(status_code=400, detail="التقييم يجب أن يكون بين 1 و 5")
    
    with Session(engine) as session:
        request = session.get(HelpRequest, request_id)
        if not request:
            raise HTTPException(status_code=404, detail="الطلب غير موجود")
        if request.status != "completed":
            raise HTTPException(status_code=400, detail="يمكن التقييم فقط بعد إكمال الطلب")
        
        existing_rating = session.exec(select(Rating).where(Rating.request_id == request_id)).first()
        if existing_rating:
            raise HTTPException(status_code=400, detail="تم تقييم هذا الطلب مسبقاً")
        
        new_rating = Rating(
            request_id=request_id,
            volunteer_id=volunteer_id,
            individual_id=request.individual_id,
            rating=rating,
            comment=comment if comment else None
        )
        
        session.add(new_rating)
        session.commit()
        return {"status": "success", "message": "تم إضافة التقييم بنجاح"}


@router.get("/ratings/volunteer/{volunteer_id}")
async def get_volunteer_ratings(volunteer_id: int):
    with Session(engine) as session:
        ratings = session.exec(select(Rating).where(Rating.volunteer_id == volunteer_id)).all()
        
        if not ratings:
            return {"volunteer_id": volunteer_id, "average_rating": 0, "total_ratings": 0, "ratings": []}
        
        total = sum(r.rating for r in ratings)
        average = total / len(ratings)
        
        ratings_list = []
        for r in ratings:
            individual = session.get(User, r.individual_id)
            ratings_list.append({
                "rating": r.rating,
                "comment": r.comment,
                "individual_name": individual.name if individual else "Unknown",
                "created_at": r.created_at
            })
        
        return {
            "volunteer_id": volunteer_id,
            "average_rating": round(average, 2),
            "total_ratings": len(ratings),
            "ratings": ratings_list
        }


@router.get("/ratings/check/{request_id}")
async def check_rating_exists(request_id: int):
    with Session(engine) as session:
        rating = session.exec(select(Rating).where(Rating.request_id == request_id)).first()
        return {"exists": rating is not None}
