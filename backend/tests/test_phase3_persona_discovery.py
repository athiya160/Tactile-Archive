import json
import uuid
import pytest
from fastapi.testclient import TestClient

from app.main import app
from app.core.database import SessionLocal
from app.models.user import User
from app.models.book import Book
from app.models.student_profile import StudentProfile
from app.models.student_data import StudentSubject
from app.models.reader_profile import ReaderProfile
from app.api.auth import hash_password, create_access_token


@pytest.fixture(scope="module")
def client():
    with TestClient(app) as c:
        yield c


@pytest.fixture
def db_session():
    db = SessionLocal()
    try:
        yield db
    finally:
        db.close()


def _mk_user(db, prefix: str, *, user_type: str = "customer", active_experience: str | None = None):
    unique = uuid.uuid4().hex[:8]
    exp = active_experience or user_type
    u = User(
        email=f"{prefix}_{unique}@test.com",
        password=hash_password("Phase3Pass123!"),
        name=f"{prefix}_{unique}",
        role="customer",
        user_type=user_type,
        active_experience=exp,
        is_verified=True,
        onboarding_completed=True,
    )
    db.add(u)
    db.commit()
    db.refresh(u)
    tok = create_access_token({"sub": u.email, "role": u.role, "user_type": u.user_type, "is_admin": False})
    return u, {"Authorization": f"Bearer {tok}"}


def _mk_book(
    db,
    owner_id: int,
    *,
    title: str,
    category: str,
    approval_status: str = "approved",
    listing_type: str = "sell",
    price: float = 250.0,
    rating: float = 0.0,
    edition: str = "1st Edition",
    description: str = "",
):
    b = Book(
        title=title,
        author="Phase 3 Author",
        description=description,
        category=category,
        price=price,
        rating=rating,
        edition=edition,
        condition="Good",
        stock=3,
        owner_id=owner_id,
        approval_status=approval_status,
        condition_verification="verified" if approval_status == "approved" else "pending",
        listing_type=listing_type,
    )
    db.add(b)
    db.commit()
    db.refresh(b)
    return b


def test_student_discovery_prioritizes_academic_and_excludes_unrelated_fiction_and_unapproved(client, db_session):
    owner, _ = _mk_user(db_session, "p3_owner")
    student, stud_headers = _mk_user(db_session, "p3_stud", user_type="student")

    sp = StudentProfile(
        user_id=student.id,
        education_level="Undergraduate",
        course="Computer Science",
        semester="Semester 5",
        syllabus_details="Distributed Systems Raft Consensus Operating Systems",
        subjects=json.dumps(["Distributed Systems", "Algorithms"]),
        exam_goal="Semester Exams",
    )
    db_session.add(sp)
    db_session.add(
        StudentSubject(
            user_id=student.id,
            name="Distributed Systems",
            code="CS501",
            syllabus="Consensus, Replication, Fault Tolerance",
        )
    )
    db_session.commit()

    tag = uuid.uuid4().hex[:6]
    approved_textbook = _mk_book(
        db_session,
        owner.id,
        title=f"Distributed Systems Semester 5 Textbook {tag}",
        category="Academic & Textbooks",
        approval_status="approved",
        listing_type="rent",
        price=120.0,
        rating=0.0,
        edition="Academic Semester 5 Edition",
        description="Computer Science CS501 consensus and replication syllabus guide.",
    )
    approved_cs = _mk_book(
        db_session,
        owner.id,
        title=f"Algorithms in Practice {tag}",
        category="Computer Science",
        approval_status="approved",
        listing_type="sell",
        price=450.0,
        rating=4.6,
    )
    approved_math = _mk_book(
        db_session,
        owner.id,
        title=f"Linear Algebra Essentials {tag}",
        category="Mathematics",
        approval_status="approved",
        listing_type="lend",
        price=0.0,
        rating=4.4,
    )
    approved_romance = _mk_book(
        db_session,
        owner.id,
        title=f"Unrelated Midnight Romance {tag}",
        category="Romance",
        approval_status="approved",
        listing_type="sell",
        price=299.0,
        rating=5.0,
    )
    approved_fiction = _mk_book(
        db_session,
        owner.id,
        title=f"Unrelated Sunset Fiction {tag}",
        category="Fiction",
        approval_status="approved",
        listing_type="sell",
        price=350.0,
        rating=5.0,
    )
    pending_textbook = _mk_book(
        db_session,
        owner.id,
        title=f"Unapproved CS501 Semester 5 Draft {tag}",
        category="Academic & Textbooks",
        approval_status="pending_approval",
        listing_type="sell",
        price=200.0,
        rating=5.0,
        description="Computer Science Semester 5 Distributed Systems syllabus",
    )

    # 1. Student recommendations: approved academic only, prioritized by course/semester/subject, never unapproved or unrelated fiction/romance, and never invented ratings
    rec_res = client.get("/recommendations/me?limit=50", headers=stud_headers)
    assert rec_res.status_code == 200
    recs = rec_res.json()["recommendations"]
    rec_ids = [r["id"] for r in recs]

    assert approved_textbook.id in rec_ids
    assert approved_cs.id in rec_ids
    assert approved_math.id in rec_ids
    assert pending_textbook.id not in rec_ids
    assert approved_romance.id not in rec_ids
    assert approved_fiction.id not in rec_ids

    # Semester 5 + Course + Subject matched textbook must outrank generic math
    assert rec_ids.index(approved_textbook.id) < rec_ids.index(approved_math.id)
    textbook_rec = next(r for r in recs if r["id"] == approved_textbook.id)
    # Actual rating 0.0 must be preserved (no invented 4.5)
    assert textbook_rec["rating"] == 0.0
    assert textbook_rec["can_rent"] is True

    # 2. Student default catalog discovery (/books?persona=student): excludes unrelated fiction/romance & unapproved
    cat_res = client.get("/books?persona=student&limit=100", headers=stud_headers)
    assert cat_res.status_code == 200
    cat_items = cat_res.json()["data"]
    cat_ids = [b["id"] for b in cat_items]
    assert approved_textbook.id in cat_ids
    assert approved_cs.id in cat_ids
    assert approved_math.id in cat_ids
    assert approved_romance.id not in cat_ids
    assert approved_fiction.id not in cat_ids
    assert pending_textbook.id not in cat_ids

    # 3. Student Explore All (/books?persona=student&explore_all=true) CAN access Fiction & Romance (no permanent hiding)
    explore_res = client.get("/books?persona=student&explore_all=true&limit=200", headers=stud_headers)
    assert explore_res.status_code == 200
    explore_ids = [b["id"] for b in explore_res.json()["data"]]
    assert approved_romance.id in explore_ids
    assert approved_fiction.id in explore_ids
    assert approved_textbook.id in explore_ids
    assert pending_textbook.id not in explore_ids

    # 4. Student explicit category filter (/books?persona=student&category=Fiction) & search still reach other categories
    fic_res = client.get("/books?persona=student&category=Fiction&limit=200", headers=stud_headers)
    assert fic_res.status_code == 200
    assert approved_fiction.id in [b["id"] for b in fic_res.json()["data"]]

    search_res = client.get(f"/books/search?q={tag}&persona=student", headers=stud_headers)
    assert search_res.status_code == 200
    search_ids = [b["id"] for b in search_res.json()["data"]]
    assert approved_romance.id in search_ids
    assert approved_textbook.id in search_ids
    assert pending_textbook.id not in search_ids

    # 5. Student categories endpoint omits non-academic Romance/Fiction unless explore_all=true
    stud_cats = client.get("/books/categories?persona=student").json()
    all_cats = client.get("/books/categories?persona=student&explore_all=true").json()
    assert "Romance" not in stud_cats
    assert "Fiction" not in stud_cats
    assert "Romance" in all_cats
    assert "Fiction" in all_cats


def test_customer_discovery_prioritizes_general_reading_and_preserves_buy_rent_borrow(client, db_session):
    owner, _ = _mk_user(db_session, "p3_cust_owner")
    customer, cust_headers = _mk_user(db_session, "p3_cust", user_type="customer")
    db_session.add(
        ReaderProfile(
            user_id=customer.id,
            genres=json.dumps(["Romance", "Classic Literature"]),
        )
    )
    db_session.commit()

    tag = uuid.uuid4().hex[:6]
    classic_buy = _mk_book(
        db_session,
        owner.id,
        title=f"Classic Echoes {tag}",
        category="Classic Literature",
        approval_status="approved",
        listing_type="sell",
        price=399.0,
        rating=4.8,
    )
    romance_rent = _mk_book(
        db_session,
        owner.id,
        title=f"Autumn Romance {tag}",
        category="Romance",
        approval_status="approved",
        listing_type="rent",
        price=150.0,
        rating=4.9,
    )
    science_borrow = _mk_book(
        db_session,
        owner.id,
        title=f"Organic Chemistry Lab {tag}",
        category="Science",
        approval_status="approved",
        listing_type="lend",
        price=100.0,
        rating=4.2,
    )
    scifi_book = _mk_book(
        db_session,
        owner.id,
        title=f"Nebula Odyssey {tag}",
        category="Science Fiction",
        approval_status="approved",
        listing_type="sell",
        price=280.0,
        rating=4.7,
    )
    textbook_only = _mk_book(
        db_session,
        owner.id,
        title=f"Engineering Mechanics Vol 1 {tag}",
        category="Textbooks",
        approval_status="approved",
        listing_type="sell",
        price=500.0,
        rating=4.5,
    )
    unapproved_romance = _mk_book(
        db_session,
        owner.id,
        title=f"Hidden Unapproved Romance {tag}",
        category="Romance",
        approval_status="pending_approval",
        listing_type="sell",
        price=200.0,
        rating=5.0,
    )

    # 1. Customer catalog prioritizes general-reading categories ahead of pure Textbooks, while keeping Textbooks accessible
    cust_res = client.get("/books?persona=customer&limit=200", headers=cust_headers)
    assert cust_res.status_code == 200
    items = cust_res.json()["data"]
    ids = [b["id"] for b in items]

    assert classic_buy.id in ids
    assert romance_rent.id in ids
    assert textbook_only.id in ids
    assert unapproved_romance.id not in ids
    assert ids.index(classic_buy.id) < ids.index(textbook_only.id)
    assert ids.index(romance_rent.id) < ids.index(textbook_only.id)

    # 2. Customer recommendations never include unapproved books and prioritize general reading / preferences
    rec_res = client.get("/recommendations/me?limit=20", headers=cust_headers)
    assert rec_res.status_code == 200
    rec_ids = [r["id"] for r in rec_res.json()["recommendations"]]
    assert romance_rent.id in rec_ids
    assert classic_buy.id in rec_ids
    assert unapproved_romance.id not in rec_ids

    # 3. Science category filter matches Science, NOT Science Fiction
    sci_res = client.get("/books?category=Science&limit=200")
    assert sci_res.status_code == 200
    sci_ids = [b["id"] for b in sci_res.json()["data"]]
    assert science_borrow.id in sci_ids
    assert scifi_book.id not in sci_ids

    # 4. Buy, Rent, Borrow filters still work cleanly
    buy_ids = [b["id"] for b in client.get("/books?listing_type=forSale&limit=200").json()["data"]]
    rent_ids = [b["id"] for b in client.get("/books?listing_type=forRent&limit=200").json()["data"]]
    borrow_ids = [b["id"] for b in client.get("/books?listing_type=borrow&limit=200").json()["data"]]
    assert classic_buy.id in buy_ids
    assert romance_rent.id in rent_ids
    assert science_borrow.id in borrow_ids

    # 5. Popular (rating) and New Arrivals (newest) sorting still work
    pop_res = client.get("/books?persona=customer&sort_by=rating&limit=10")
    new_res = client.get("/books?persona=customer&sort_by=newest&limit=10")
    assert pop_res.status_code == 200 and len(pop_res.json()["data"]) > 0
    assert new_res.status_code == 200 and len(new_res.json()["data"]) > 0
