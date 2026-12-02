from datetime import datetime
from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.orm import Session
from app.core.database import SessionLocal
from app.api.auth import get_current_user
from app.models.user import User
from app.models.order import Order, OrderItem, RentalOrder
from app.models.book import Book

router = APIRouter()

def get_db():
    db = SessionLocal()
    try:
        yield db
    finally:
        db.close()

@router.get("/library/rentals")
def get_rentals(db: Session = Depends(get_db), user: User = Depends(get_current_user)):
    orders = db.query(Order).filter(Order.user_id == user.id).all()
    rented_books = []
    
    for order in orders:
        if (order.status or "").lower() in ("cancelled", "returned"):
            continue
        for item in order.items:
            if not item.is_purchase and (item.transaction_type or "").lower() in ("rent", "rental", "borrow", ""):
                rented_books.append({
                    "id": str(item.book_id),
                    "order_id": order.id,
                    "title": item.book_title,
                    "author": item.book_author,
                    "coverUrl": item.book_image,
                    "rentalDays": item.rental_days,
                    "orderDate": order.created_at,
                    "status": order.status
                })
                
    return rented_books


@router.post("/library/rentals/{book_id}/return")
def return_rental_book(
    book_id: int,
    db: Session = Depends(get_db),
    user: User = Depends(get_current_user)
):
    """Marks an active rental/borrow returned, restores book stock, and computes overdue penalties/deposit refund."""
    orders = (
        db.query(Order)
        .filter(Order.user_id == user.id, Order.status.notin_(["cancelled", "returned"]))
        .order_by(Order.created_at.desc())
        .all()
    )

    target_order = None
    target_item = None
    for order in orders:
        for item in order.items:
            if item.book_id == book_id and not item.is_purchase:
                target_order = order
                target_item = item
                break
        if target_order:
            break

    rental_ord = (
        db.query(RentalOrder)
        .filter(
            RentalOrder.user_id == user.id,
            RentalOrder.book_id == book_id,
            RentalOrder.status != "returned",
        )
        .order_by(RentalOrder.id.desc())
        .first()
    )

    if not target_order and not rental_ord:
        raise HTTPException(status_code=404, detail="No active rental found for this book.")

    book = db.query(Book).filter(Book.id == book_id).first()
    allowed_days = (
        (target_item.rental_days if target_item and target_item.rental_days else None)
        or (rental_ord.rental_days if rental_ord and rental_ord.rental_days else 14)
    )
    started_at = (target_order.created_at if target_order else rental_ord.created_at) or datetime.utcnow()
    elapsed_days = max(0, (datetime.utcnow() - started_at).days)
    overdue_days = max(0, elapsed_days - (allowed_days + 1))  # 24-hour grace period per policy
    overdue_penalty_rupees = float(overdue_days * 10.0)

    deposit_rupees = 0.0
    if target_order and target_order.deposit_total_paise:
        deposit_rupees = round(target_order.deposit_total_paise / 100.0, 2)
    elif book and book.security_deposit:
        deposit_rupees = float(book.security_deposit)

    refundable_deposit = round(max(0.0, deposit_rupees - overdue_penalty_rupees), 2)

    if target_order:
        target_order.status = "returned"
        target_order.handoff_status = "returned_completed"
        if target_item:
            target_item.status = "returned"
    if rental_ord:
        rental_ord.status = "returned"
    if book:
        book.stock = (book.stock or 0) + 1

    db.commit()
    return {
        "status": "returned",
        "book_id": book_id,
        "order_id": target_order.id if target_order else None,
        "overdue_days": overdue_days,
        "overdue_penalty": overdue_penalty_rupees,
        "security_deposit": deposit_rupees,
        "refundable_deposit": refundable_deposit,
        "message": "Book returned successfully."
    }

@router.get("/library/uploads")
def get_uploads(db: Session = Depends(get_db), user: User = Depends(get_current_user)):
    books = db.query(Book).filter(Book.owner_id == user.id).all()
    uploaded_books = []
    
    for book in books:
        uploaded_books.append({
            "id": str(book.id),
            "title": book.title,
            "author": book.author,
            "coverUrl": book.image_url,
            "price": book.price,
            "rating": book.rating,
            "status": "active" if book.approval_status == "approved" else "pending"
        })
        
    return uploaded_books

@router.delete("/library/uploads/{book_id}")
def delete_upload(book_id: int, db: Session = Depends(get_db), user: User = Depends(get_current_user)):
    book = db.query(Book).filter(Book.id == book_id).first()
    if not book:
        raise HTTPException(status_code=404, detail="Book not found")
    if book.owner_id != user.id:
        raise HTTPException(status_code=403, detail="Not authorized to delete this book")
    
    db.delete(book)
    db.commit()
    return {"status": "success", "message": "Book deleted successfully"}
