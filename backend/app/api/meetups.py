from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.orm import Session
from pydantic import BaseModel
from typing import Optional, List
from app.core.database import SessionLocal
from app.models.meetup_point import MeetupPoint
from app.models.user import User
from app.api.auth import get_current_user

router = APIRouter()

def get_db():
    db = SessionLocal()
    try:
        yield db
    finally:
        db.close()

class MeetupSchedulePayload(BaseModel):
    meetup_point_id: int
    scheduled_time: str # e.g. "Tomorrow at 04:00 PM"
    notes: Optional[str] = None

@router.get("/meetups/safe-zones")
def list_safe_exchange_zones(db: Session = Depends(get_db)):
    """Returns verified campus & neighborhood safe drop-off zones for book rentals."""
    points = db.query(MeetupPoint).all()
    if not points:
        # Provide default campus safe hubs if DB is empty
        default_hubs = [
            {
                "id": 1,
                "name": "Central Campus Library — Ground Floor Exchange Desk",
                "address": "Building A, 1st Floor Lobby, University Main Quad",
                "city": "Main Campus",
                "is_verified_hub": True,
                "operating_hours": "08:00 AM - 10:00 PM",
                "security_features": "24/7 CCTV • Verified Library Staff Counter"
            },
            {
                "id": 2,
                "name": "Student Union Cafe & Lounge",
                "address": "North Wing, Student Activity Center",
                "city": "Main Campus",
                "is_verified_hub": True,
                "operating_hours": "09:00 AM - 08:00 PM",
                "security_features": "High Footfall Public Area • Campus Security Guard"
            },
            {
                "id": 3,
                "name": "SciTech Innovation Hub Hubspot",
                "address": "Science Block 3, Entrance Lounge",
                "city": "East Campus",
                "is_verified_hub": True,
                "operating_hours": "08:30 AM - 07:00 PM",
                "security_features": "Smart Locker Drop-box Available"
            },
            {
                "id": 4,
                "name": "Community Bookstore Exchange Counter",
                "address": "42 University Avenue",
                "city": "Downtown",
                "is_verified_hub": True,
                "operating_hours": "10:00 AM - 09:00 PM",
                "security_features": "Verified Partner Merchant"
            }
        ]
        return {"status": "success", "count": len(default_hubs), "safe_zones": default_hubs}
        
    return {"status": "success", "count": len(points), "safe_zones": points}

@router.post("/orders/{order_id}/schedule-meetup")
def schedule_rental_meetup(
    order_id: int,
    payload: MeetupSchedulePayload,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db)
):
    """Schedules and persists a safe exchange meetup location and time slot for a verified order."""
    from app.models.order import Order, OrderItem
    from app.models.book import Book
    from app.api.notifications import send_notification

    order = db.query(Order).filter(Order.id == order_id).first()
    if not order:
        raise HTTPException(status_code=404, detail="Order not found")

    is_buyer = order.user_id == user.id
    is_provider = False
    if not is_buyer and not user.is_admin:
        order_items = db.query(OrderItem).filter(OrderItem.order_id == order.id).all()
        for item in order_items:
            if item.provider_id == user.id:
                is_provider = True
                break
            book = db.query(Book).filter(Book.id == item.book_id).first()
            if book and book.owner_id == user.id:
                is_provider = True
                break

    if not (is_buyer or is_provider or user.is_admin):
        raise HTTPException(status_code=403, detail="Not authorized to schedule a meetup for this order")

    meetup_point = db.query(MeetupPoint).filter(MeetupPoint.id == payload.meetup_point_id).first()
    if not meetup_point:
        raise HTTPException(status_code=404, detail="Selected meetup safe zone not found")

    order.meetup_point_id = payload.meetup_point_id
    order.delivery_method = "meetup"
    summary = f"Meetup @ {meetup_point.name} | {payload.scheduled_time}"
    if payload.notes:
        summary += f" | Notes: {payload.notes.strip()}"
    order.delivery_address = summary
    db.commit()
    db.refresh(order)

    if order.user_id:
        send_notification(
            db,
            order.user_id,
            "Meetup Scheduled",
            f"Order #{order.id} exchange scheduled at {meetup_point.name} ({payload.scheduled_time}).",
        )

    return {
        "status": "success",
        "order_id": order.id,
        "meetup_point_id": order.meetup_point_id,
        "meetup_point_name": meetup_point.name,
        "scheduled_time": payload.scheduled_time,
        "notes": payload.notes,
        "message": f"Rental exchange saved for {payload.scheduled_time} at {meetup_point.name}."
    }
