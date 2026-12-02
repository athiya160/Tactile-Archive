import sys
import os
sys.path.insert(0, os.path.abspath(os.path.join(os.path.dirname(__file__), '..')))

from fastapi.testclient import TestClient
from app.main import app
from app.core.database import SessionLocal
from app.models.user import User
from app.models.book import Book
from app.models.order import Order, BorrowRequest
from app.api.auth import create_access_token

client = TestClient(app)


def _setup_users_and_book():
    db = SessionLocal()
    try:
        owner = db.query(User).filter(User.email == "phase4_owner@libriflow.test").first()
        if not owner:
            owner = User(
                email="phase4_owner@libriflow.test",
                name="Phase4 Owner",
                role="provider",
                user_type="provider",
                active_experience="provider",
                provider_enabled=True,
                provider_status="approved",
                password="x",
                is_verified=True,
                token_version=1,
            )
            db.add(owner)
        borrower = db.query(User).filter(User.email == "phase4_borrower@libriflow.test").first()
        if not borrower:
            borrower = User(
                email="phase4_borrower@libriflow.test",
                name="Phase4 Borrower",
                role="customer",
                user_type="customer",
                active_experience="customer",
                password="x",
                is_verified=True,
                token_version=1,
            )
            db.add(borrower)
        db.commit()
        db.refresh(owner)
        db.refresh(borrower)

        book = Book(
            title="Phase 4 Borrowable Book",
            author="Test Author",
            price=25.0,
            listing_type="lend",
            category="Science",
            stock=2,
            owner_id=owner.id,
            approval_status="approved",
            description="Clean hardcover edition",
        )
        db.add(book)
        db.commit()
        db.refresh(book)
        return owner.id, borrower.id, book.id
    finally:
        db.close()


def test_borrow_filter_returns_lend_books_without_contradictory_price_zero_filter():
    owner_id, _, book_id = _setup_users_and_book()
    res = client.get("/books?listing_type=borrow")
    assert res.status_code == 200
    data = res.json()
    items = data.get("data", []) if isinstance(data, dict) else data
    assert any(b.get("id") == book_id for b in items), "Lend book with non-zero reference price must match borrow filter"


def test_favorite_route_registered_once_and_toggles_cleanly():
    _, borrower_id, book_id = _setup_users_and_book()
    favorite_routes = [
        r for r in app.routes
        if getattr(r, "path", None) == "/books/{book_id}/favorite" and "POST" in getattr(r, "methods", set())
    ]
    assert len(favorite_routes) == 1

    token = create_access_token({"user_id": borrower_id, "sub": "phase4_borrower@libriflow.test", "token_version": 1})
    headers = {"Authorization": f"Bearer {token}"}
    r1 = client.post(f"/books/{book_id}/favorite", headers=headers)
    assert r1.status_code == 200
    r2 = client.post(f"/books/{book_id}/favorite", headers=headers)
    assert r2.status_code == 200
    assert r1.json()["isFavorite"] != r2.json()["isFavorite"]


def test_borrow_request_enforces_ownership_stock_and_pending_approval():
    owner_id, borrower_id, book_id = _setup_users_and_book()
    owner_token = create_access_token({"user_id": owner_id, "sub": "phase4_owner@libriflow.test", "token_version": 1})
    borrower_token = create_access_token({"user_id": borrower_id, "sub": "phase4_borrower@libriflow.test", "token_version": 1})

    # Owner cannot borrow their own book
    own_res = client.post(
        "/orders/borrow",
        json={"book_id": book_id, "duration_days": 14},
        headers={"Authorization": f"Bearer {owner_token}"},
    )
    assert own_res.status_code == 400

    # Borrower creates pending BorrowRequest + pending Order
    ok_res = client.post(
        "/orders/borrow",
        json={"book_id": book_id, "duration_days": 14},
        headers={"Authorization": f"Bearer {borrower_token}"},
    )
    assert ok_res.status_code == 200
    body = ok_res.json()
    assert body["status"] == "pending"
    assert "order_id" in body

    db = SessionLocal()
    try:
        order = db.query(Order).filter(Order.id == body["order_id"]).first()
        req = db.query(BorrowRequest).filter(BorrowRequest.id == body["id"]).first()
        assert order is not None and order.status == "pending"
        assert req is not None and req.status == "pending" and req.user_id == borrower_id and req.book_id == book_id
    finally:
        db.close()
