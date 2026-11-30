import sys
import os
import pytest
from io import BytesIO
from fastapi.testclient import TestClient
from starlette.requests import Request

sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))

from app.main import app
from app.core.database import SessionLocal
from app.models.user import User
from app.models.book import Book
from app.api.auth import hash_password, create_access_token

client = TestClient(app)

@pytest.fixture(scope="module")
def setup_master_marketplace():
    db = SessionLocal()
    test_emails = [
        "cust_workflow@example.com",
        "student_workflow@example.com",
        "reader_workflow@example.com",
        "provider_workflow@example.com",
        "admin_workflow@example.com"
    ]
    for email in test_emails:
        u = db.query(User).filter(User.email == email).first()
        if u:
            db.query(Book).filter(Book.owner_id == u.id).delete()
            db.delete(u)
    db.commit()

    # 1. Customer User
    customer = User(
        name="Marketplace Customer",
        email="cust_workflow@example.com",
        password=hash_password("Pass123!"),
        role="customer",
        persona="customer",
        is_admin=False,
        provider_enabled=False,
        provider_status="not_enrolled",
        is_verified=True
    )
    db.add(customer)

    # 2. Student User
    student = User(
        name="Academic Scholar",
        email="student_workflow@example.com",
        password=hash_password("Pass123!"),
        role="student",
        persona="student",
        is_admin=False,
        provider_enabled=False,
        is_verified=True
    )
    db.add(student)

    # 3. Reader User
    reader = User(
        name="Book Reader",
        email="reader_workflow@example.com",
        password=hash_password("Pass123!"),
        role="reader",
        persona="reader",
        is_admin=False,
        provider_enabled=False,
        is_verified=True
    )
    db.add(reader)

    # 4. Provider User
    provider = User(
        name="Archival Book Provider",
        email="provider_workflow@example.com",
        password=hash_password("Pass123!"),
        role="provider",
        persona="customer",
        is_admin=False,
        provider_enabled=True,
        provider_status="active",
        is_verified=True
    )
    db.add(provider)

    # 5. Admin User
    admin = User(
        name="Platform Administrator",
        email="admin_workflow@example.com",
        password=hash_password("AdminPass123!"),
        role="admin",
        persona="reader",
        is_admin=True,
        provider_enabled=True,
        provider_status="active",
        is_verified=True
    )
    db.add(admin)

    db.commit()
    db.refresh(customer)
    db.refresh(student)
    db.refresh(reader)
    db.refresh(provider)
    db.refresh(admin)

    tokens = {
        "customer": create_access_token(data={"sub": customer.email, "role": customer.role}),
        "student": create_access_token(data={"sub": student.email, "role": student.role}),
        "reader": create_access_token(data={"sub": reader.email, "role": reader.role}),
        "provider": create_access_token(data={"sub": provider.email, "role": provider.role}),
        "admin": create_access_token(data={"sub": admin.email, "role": admin.role})
    }

    yield {
        "customer": customer,
        "student": student,
        "reader": reader,
        "provider": provider,
        "admin": admin,
        "tokens": tokens
    }

    # Teardown
    db = SessionLocal()
    for email in test_emails:
        u = db.query(User).filter(User.email == email).first()
        if u:
            db.query(Book).filter(Book.owner_id == u.id).delete()
            db.delete(u)
    db.commit()
    db.close()


def test_customer_registration_and_experience_isolation(setup_master_marketplace):
    """Test public Customer registration and verified role isolation."""
    email = "new_customer_onboarding@example.com"
    db = SessionLocal()
    try:
        u = db.query(User).filter(User.email == email).first()
        if u:
            db.delete(u)
            db.commit()
    finally:
        db.close()

    res = client.post("/register", json={
        "name": "New Customer User",
        "email": email,
        "password": "Password123!",
        "persona": "customer"
    })
    assert res.status_code == 200, res.text
    data = res.json()
    assert data["persona"] == "customer"
    assert data["user_type"] == "customer"

    # Verify admin role cannot be self-assigned during registration
    res_admin_spoof = client.post("/register", json={
        "name": "Spoof Admin",
        "email": "spoof_admin@example.com",
        "password": "Password123!",
        "persona": "admin"
    })
    # Either rejected or sanitized to non-admin
    if res_admin_spoof.status_code == 200:
        spoof_data = res_admin_spoof.json()
        assert spoof_data.get("is_admin") is not True
        assert spoof_data.get("role") != "admin"


def test_customer_becomes_provider_single_account(setup_master_marketplace):
    """A customer can activate provider capabilities on the exact same account."""
    tokens = setup_master_marketplace["tokens"]
    headers = {"Authorization": f"Bearer {tokens['customer']}"}

    # 1. Check initially customer is not provider
    res_check = client.get("/auth/me", headers=headers)
    assert res_check.status_code == 200
    user_info = res_check.json()
    assert user_info["email"] == "cust_workflow@example.com"

    # 2. Activate provider capability
    res_activate = client.post("/provider/activate", headers=headers)
    assert res_activate.status_code in [200, 201]

    # Verify provider status updated
    res_after = client.get("/auth/me", headers=headers)
    assert res_after.status_code == 200
    after_data = res_after.json()
    assert after_data["provider_enabled"] is True
    # Email and customer identity remain identical
    assert after_data["email"] == "cust_workflow@example.com"


def test_provider_four_step_listing_and_commercial_terms(setup_master_marketplace):
    """
    Test Step 1-4 listing wizard:
    - Option 1: SELL (price, condition, photos)
    - Option 2: RENT (rental price, duration, security deposit, rental terms)
    - Option 3: LEND (lending duration, deposit, borrowing terms)
    - Pending review gate: Listings must NOT show in explore until admin approval.
    """
    tokens = setup_master_marketplace["tokens"]
    headers = {"Authorization": f"Bearer {tokens['provider']}"}

    # 1. Listing Option 1: SELL
    sell_payload = {
        "title": "Mastering Modern Typography",
        "author": "Josef Muller-Brockmann",
        "category": "Design",
        "condition": "Like New",
        "binding_type": "Hardcover",
        "price": 650.0,
        "stock": 3,
        "listing_type": "sell",
        "is_price_negotiable": True,
        "shipping_preference": "both",
        "defects_description": "Clean pages, no tears or markings.",
        "description": "Essential grid systems and typography handbook."
    }
    res_sell = client.post("/books", json=sell_payload, headers=headers)
    assert res_sell.status_code == 200, res_sell.text
    sell_data = res_sell.json()
    sell_id = sell_data["id"]
    assert sell_data["approval_status"] == "pending_approval"
    assert sell_data["listing_type"] == "sell"
    assert sell_data["is_price_negotiable"] is True
    assert sell_data["binding_type"] == "Hardcover"

    # 2. Listing Option 2: RENT
    rent_payload = {
        "title": "Advanced Organic Chemistry",
        "author": "Francis A. Carey",
        "category": "Academic & Textbooks",
        "condition": "Very Good",
        "binding_type": "Paperback",
        "price": 0.0,
        "stock": 2,
        "listing_type": "rent",
        "rental_price": 95.0,
        "rental_duration": "weekly",
        "min_rental_days": 7,
        "max_rental_days": 30,
        "security_deposit": 250.0,
        "rental_terms": "Return without water damage or spine tear.",
        "description": "Semester textbook available for weekly rental."
    }
    res_rent = client.post("/books", json=rent_payload, headers=headers)
    assert res_rent.status_code == 200, res_rent.text
    rent_data = res_rent.json()
    rent_id = rent_data["id"]
    assert rent_data["approval_status"] == "pending_approval"
    assert rent_data["listing_type"] == "rent"
    assert rent_data["rental_price"] == 95.0
    assert rent_data["security_deposit"] == 250.0

    # 3. Listing Option 3: LEND
    lend_payload = {
        "title": "Clean Architecture & Design Patterns",
        "author": "Robert C. Martin",
        "category": "Tech & Programming",
        "condition": "Good",
        "binding_type": "Paperback",
        "price": 0.0,
        "stock": 1,
        "listing_type": "lend",
        "lending_duration_days": 21,
        "security_deposit": 100.0,
        "lending_terms": "Free peer lending. Return in 3 weeks.",
        "description": "Community lending copy for software engineers."
    }
    res_lend = client.post("/books", json=lend_payload, headers=headers)
    assert res_lend.status_code == 200, res_lend.text
    lend_data = res_lend.json()
    lend_id = lend_data["id"]
    assert lend_data["approval_status"] == "pending_approval"
    assert lend_data["listing_type"] == "lend"
    assert lend_data["lending_duration_days"] == 21

    # 4. REVIEW GATE: unapproved listings MUST NOT appear in public catalog
    res_public = client.get("/books?q=Mastering+Modern+Typography")
    assert res_public.status_code == 200
    public_items = res_public.json().get("data", [])
    found_unapproved = any(b["id"] == sell_id for b in public_items)
    assert not found_unapproved, "Pending approval listing must not appear in public catalog"

    # 5. ADMIN APPROVAL WORKFLOW
    admin_headers = {"Authorization": f"Bearer {tokens['admin']}"}
    res_approve = client.post(f"/admin/books/{sell_id}/approve", headers=admin_headers)
    assert res_approve.status_code == 200, res_approve.text

    # Also approve rent and lend books
    client.post(f"/admin/books/{rent_id}/approve", headers=admin_headers)
    client.post(f"/admin/books/{lend_id}/approve", headers=admin_headers)

    # 6. VERIFY IN EXPLORE CATALOG
    res_explore = client.get("/books?q=Mastering+Modern+Typography")
    assert res_explore.status_code == 200
    explore_items = res_explore.json().get("data", [])
    approved_book = next((b for b in explore_items if b["id"] == sell_id), None)
    assert approved_book is not None, "Approved listing must appear in marketplace"
    assert approved_book["listing_type"] == "sell"
    assert approved_book["can_buy"] is True
    assert approved_book["can_rent"] is False

    # 7. VERIFY RENT AND LEND MODALITIES
    res_explore_rent = client.get("/books?q=Advanced+Organic+Chemistry")
    rent_items = res_explore_rent.json().get("data", [])
    rented_book = next((b for b in rent_items if b["id"] == rent_id), None)
    assert rented_book is not None
    assert rented_book["can_rent"] is True
    assert rented_book["can_buy"] is False
    assert rented_book["rental_price"] == 95.0

    res_explore_lend = client.get("/books?q=Clean+Architecture")
    lend_items = res_explore_lend.json().get("data", [])
    lent_book = next((b for b in lend_items if b["id"] == lend_id), None)
    assert lent_book is not None
    assert lent_book["can_borrow"] is True
    assert lent_book["can_buy"] is False


def test_video_upload_validation(setup_master_marketplace):
    """Test 60-second condition verification video upload security and content checks."""
    tokens = setup_master_marketplace["tokens"]
    headers = {"Authorization": f"Bearer {tokens['provider']}"}

    # 1. Valid MP4 upload
    fake_video = BytesIO(b"\x00\x00\x00\x1cftypisom\x00\x00\x02\x00isomiso2mp41" + b"0" * 1024)
    res_vid = client.post(
        "/uploads/video",
        files={"file": ("condition_inspection.mp4", fake_video, "video/mp4")},
        headers=headers
    )
    assert res_vid.status_code == 200, res_vid.text
    vid_data = res_vid.json()
    assert "video_url" in vid_data
    assert ".mp4" in vid_data["video_url"]
    assert "/images/" in vid_data["video_url"]

    # 2. Reject unsupported non-video mime types
    fake_doc = BytesIO(b"malicious script content")
    res_bad = client.post(
        "/uploads/video",
        files={"file": ("malicious.exe", fake_doc, "application/octet-stream")},
        headers=headers
    )
    assert res_bad.status_code in [400, 422]
