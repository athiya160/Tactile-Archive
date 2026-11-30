from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.orm import Session
from app.core.database import SessionLocal
from app.models.user import User
from app.api.auth import get_current_user
from app.models.book import Book
import uuid

router = APIRouter()

def get_db():
    db = SessionLocal()
    try:
        yield db
    finally:
        db.close()

# Temporary in-memory store for drafts for demo purposes
DRAFTS_STORE = {}

@router.get("/drafts/my")
def get_my_drafts(user: User = Depends(get_current_user)):
    user_drafts = [
        {"draftId": k, **v} for k, v in DRAFTS_STORE.items()
        if v.get("owner_id") == user.id or not v.get("owner_id")
    ]
    return user_drafts

@router.get("/drafts/{draft_id}/review")
def get_draft_review(draft_id: str):
    if draft_id not in DRAFTS_STORE:
        # Generate a mock draft if it doesn't exist
        DRAFTS_STORE[draft_id] = {
            "draftId": draft_id,
            "title": "Untitled Draft",
            "author": "Unknown Author",
            "isbn13": "Unknown",
            "editionLabel": "1st Edition",
            "coverUrl": "https://via.placeholder.com/150",
            "progressPercent": 100,
            "summaryText": "This is a placeholder draft summary."
        }
    return DRAFTS_STORE[draft_id]

@router.post("/drafts/{draft_id}/save")
def save_draft(
    draft_id: str,
    data: dict,
    user: User = Depends(get_current_user)
):
    data["owner_id"] = user.id
    if draft_id in DRAFTS_STORE:
        DRAFTS_STORE[draft_id].update(data)
    else:
        DRAFTS_STORE[draft_id] = data
    return {"message": "Draft saved", "draftId": draft_id}

@router.post("/drafts/{draft_id}/publish")
def publish_draft(
    draft_id: str,
    db: Session = Depends(get_db),
    user: User = Depends(get_current_user)
):
    if draft_id not in DRAFTS_STORE:
        raise HTTPException(status_code=404, detail="Draft not found")
        
    draft = DRAFTS_STORE[draft_id]
    
    # Intention and terms
    l_type = draft.get("listing_type", "sell")
    price = float(draft.get("price", 0.0) or 0.0)
    rental_price = float(draft.get("rental_price", 0.0) or 0.0)
    security_deposit = float(draft.get("security_deposit", 0.0) or 0.0)

    # Status: pending_approval for quality review
    status = "approved" if user.is_admin else "pending_approval"
    verification = "verified" if user.is_admin else "pending"

    # Create the book from the draft
    new_book = Book(
        title=draft.get("title", "Untitled"),
        author=draft.get("author", "Unknown"),
        description=draft.get("description") or draft.get("summaryText", ""),
        price=price,
        category=(draft.get("category") or "Fiction").strip().title(),
        cover_url=draft.get("cover_url") or draft.get("coverUrl", ""),
        isbn=draft.get("isbn") or draft.get("isbn13", ""),
        edition=draft.get("edition") or draft.get("editionLabel", ""),
        pages=str(draft.get("pages", "")),
        condition=draft.get("condition", "Good"),
        stock=int(draft.get("stock", 1) or 1),
        owner_id=user.id,
        approval_status=status,
        condition_verification=verification,
        video_url=draft.get("video_url"),
        listing_type=l_type,
        rental_price=rental_price,
        rental_duration=draft.get("rental_duration", "weekly"),
        min_rental_days=int(draft.get("min_rental_days", 7) or 7),
        max_rental_days=int(draft.get("max_rental_days", 30) or 30),
        security_deposit=security_deposit,
        rental_terms=draft.get("rental_terms"),
        lending_duration_days=int(draft.get("lending_duration_days", 14) or 14),
        lending_terms=draft.get("lending_terms"),
        is_price_negotiable=bool(draft.get("is_price_negotiable", False)),
        shipping_preference=draft.get("shipping_preference", "both"),
        defects_description=draft.get("defects_description"),
        binding_type=draft.get("binding_type")
    )
    db.add(new_book)
    db.commit()
    db.refresh(new_book)

    # Extra gallery images
    images = draft.get("images", [])
    if images:
        from app.models.book import BookImage
        for img_url in images:
            if img_url:
                db.add(BookImage(book_id=new_book.id, image_url=img_url))
        db.commit()
        db.refresh(new_book)

    # Clean up draft
    if draft_id in DRAFTS_STORE:
        del DRAFTS_STORE[draft_id]
    
    return {"message": "Draft submitted for review successfully", "bookId": new_book.id, "approval_status": status}
