import sys
import os
sys.path.insert(0, os.path.abspath(os.path.join(os.path.dirname(__file__), '..')))

from datetime import datetime, timedelta
from fastapi.testclient import TestClient
from app.main import app
from app.core.database import SessionLocal
from app.models.user import User
from app.models.book import Book
from app.models.meetup_point import MeetupPoint
from app.models.order import Order, OrderItem, BorrowRequest, RentalOrder, PurchaseOrder
from app.api.auth import create_access_token

client = TestClient(app)


def _setup_phase5_fixtures():
    db = SessionLocal()
    try:
        provider = db.query(User).filter(User.email == "phase5_provider@libriflow.test").first()
        if not provider:
            provider = User(
                email="phase5_provider@libriflow.test",
                name="Phase5 Provider",
                role="provider",
                user_type="provider",
                active_experience="provider",
                provider_enabled=True,
                provider_status="approved",
                password="x",
                is_verified=True,
                token_version=1,
            )
            db.add(provider)

        buyer = db.query(User).filter(User.email == "phase5_buyer@libriflow.test").first()
        if not buyer:
            buyer = User(
                email="phase5_buyer@libriflow.test",
                name="Phase5 Buyer",
                role="customer",
                user_type="customer",
                active_experience="customer",
                password="x",
                is_verified=True,
                token_version=1,
            )
            db.add(buyer)

        db.commit()
        db.refresh(provider)
        db.refresh(buyer)

        book = Book(
            title="Phase 5 Distributed Systems",
            author="Martin Test",
            price=500.0,
            rental_price=100.0,
            security_deposit=200.0,
            listing_type="rent",
            category="Technology",
            stock=2,
            pages="240",
            owner_id=provider.id,
            approval_status="approved",
        )
        db.add(book)

        meetup = db.query(MeetupPoint).first()
        if not meetup:
            meetup = MeetupPoint(
                name="Phase5 Safe Hub",
                address="Main Library Quad",
                city="Campus",
            )
            db.add(meetup)

        db.commit()
        db.refresh(book)
        db.refresh(meetup)
        return provider.id, buyer.id, book.id, meetup.id
    finally:
        db.close()


def test_mood_recommendations_public_and_valid_cover_fields():
    _setup_phase5_fixtures()
    res = client.post(
        "/recommendations/mood",
        json={"mood": "Focused", "goal": "Exams", "timing": "Morning Ritual", "length": "Medium (200-350 pgs)"},
    )
    assert res.status_code == 200
    body = res.json()
    assert body["status"] == "success"
    assert len(body["matches"]) >= 1
    first = body["matches"][0]
    assert "cover_url" in first and "image_url" in first and "cover_image" in first


def test_shelf_scan_does_not_return_hardcoded_14_mock_books():
    import io
    from PIL import Image
    _, buyer_id, _, _ = _setup_phase5_fixtures()
    token = create_access_token({"user_id": buyer_id, "sub": "phase5_buyer@libriflow.test", "token_version": 1})
    buf = io.BytesIO()
    Image.new("RGB", (20, 20), "white").save(buf, format="PNG")
    res = client.post(
        "/shelf-scan/upload",
        files={"file": ("shelf.png", buf.getvalue(), "image/png")},
        headers={"Authorization": f"Bearer {token}"},
    )
    assert res.status_code == 200
    body = res.json()
    assert body["detected_count"] == 0
    assert body["detected_books"] == []


def test_meetup_scheduling_requires_order_ownership_and_persists():
    provider_id, buyer_id, book_id, meetup_id = _setup_phase5_fixtures()
    buyer_token = create_access_token({"user_id": buyer_id, "sub": "phase5_buyer@libriflow.test", "token_version": 1})
    provider_token = create_access_token({"user_id": provider_id, "sub": "phase5_provider@libriflow.test", "token_version": 1})

    db = SessionLocal()
    try:
        order = Order(user_id=buyer_id, status="pending", total_items=1, total_amount=100.0)
        db.add(order)
        db.commit()
        db.refresh(order)
        order_id = order.id
    finally:
        db.close()

    # Non-participant provider (not linked via OrderItem on this empty test order) cannot schedule -> 403
    forb = client.post(
        f"/orders/{order_id}/schedule-meetup",
        json={"meetup_point_id": meetup_id, "scheduled_time": "Tomorrow 5 PM"},
        headers={"Authorization": f"Bearer {provider_token}"},
    )
    assert forb.status_code == 403

    ok = client.post(
        f"/orders/{order_id}/schedule-meetup",
        json={"meetup_point_id": meetup_id, "scheduled_time": "Tomorrow 5 PM", "notes": "Gate 2"},
        headers={"Authorization": f"Bearer {buyer_token}"},
    )
    assert ok.status_code == 200
    assert ok.json()["meetup_point_id"] == meetup_id

    db = SessionLocal()
    try:
        updated = db.query(Order).filter(Order.id == order_id).first()
        assert updated.meetup_point_id == meetup_id
        assert updated.delivery_method == "meetup"
    finally:
        db.close()


def test_provider_earnings_real_math_and_request_type_disambiguation_and_rental_return():
    provider_id, buyer_id, book_id, _ = _setup_phase5_fixtures()
    provider_token = create_access_token({"user_id": provider_id, "sub": "phase5_provider@libriflow.test", "token_version": 1})
    buyer_token = create_access_token({"user_id": buyer_id, "sub": "phase5_buyer@libriflow.test", "token_version": 1})

    db = SessionLocal()
    try:
        # Completed purchase (settled) + active rental (escrow held)
        po = PurchaseOrder(
            user_id=buyer_id,
            book_id=book_id,
            price=400.0,
            payment_method="online",
            shipping_address="Test",
            status="completed",
            created_at=datetime.utcnow(),
        )
        ro = RentalOrder(
            user_id=buyer_id,
            book_id=book_id,
            rental_days=7,
            rental_fee=100.0,
            payment_method="online",
            shipping_address="Test",
            status="active",
            created_at=datetime.utcnow() - timedelta(days=10),  # 2 overdue days past 7+1 grace
        )
        order = Order(
            user_id=buyer_id,
            status="confirmed",
            total_items=1,
            total_amount=300.0,
            deposit_total_paise=20000,
            created_at=ro.created_at,
        )
        db.add_all([po, ro, order])
        db.commit()
        db.refresh(ro)
        db.refresh(order)
        db.add(OrderItem(
            order_id=order.id,
            book_id=book_id,
            book_title="Phase 5 Distributed Systems",
            book_author="Martin Test",
            book_image="",
            is_purchase=False,
            transaction_type="rent",
            rental_days=7,
            provider_id=provider_id,
            price=100.0,
            status="active",
        ))
        db.commit()
        rental_order_id = ro.id
    finally:
        db.close()

    earn = client.get("/provider/earnings", headers={"Authorization": f"Bearer {provider_token}"})
    assert earn.status_code == 200
    eb = earn.json()
    # Active rental is pending escrow (100.0 per rental_fee or sum), purchase (400.0) is available
    assert eb["pending_escrow"] >= 100.0
    assert eb["available_for_payout"] >= 400.0
    assert eb["total_earned"] == round(eb["pending_escrow"] + eb["available_for_payout"], 2)

    payout = client.post("/provider/payout-request", headers={"Authorization": f"Bearer {provider_token}"})
    assert payout.status_code == 200
    assert payout.json()["status"] == "pending_manual_settlement"

    # Explicitly specify request_type=rental so BorrowRequest table isn't hit by same ID
    app_rental = client.post(
        f"/provider/requests/{rental_order_id}/approve?request_type=rental",
        headers={"Authorization": f"Bearer {provider_token}"},
    )
    assert app_rental.status_code == 200
    assert app_rental.json()["request_type"] == "rental"

    # Rental return with overdue calculation (10 elapsed - (7 + 1 grace) = 2 days * 10 = Rs. 20 penalty on Rs. 200 deposit)
    ret = client.post(
        f"/library/rentals/{book_id}/return",
        headers={"Authorization": f"Bearer {buyer_token}"},
    )
    assert ret.status_code == 200
    rb = ret.json()
    assert rb["status"] == "returned"
    assert rb["overdue_days"] == 2
    assert rb["overdue_penalty"] == 20.0
    assert rb["refundable_deposit"] == 180.0
