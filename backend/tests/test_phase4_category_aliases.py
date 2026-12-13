import uuid
import pytest
from fastapi.testclient import TestClient

from app.main import app
from app.core.database import SessionLocal
from app.models.book import Book
from app.models.user import User
from app.api.auth import hash_password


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


def test_homepage_six_category_aliases_and_created_at(client, db_session):
    owner = User(
        name="Phase4 Owner",
        email=f"p4_owner_{uuid.uuid4().hex[:6]}@example.com",
        password=hash_password("TestPass123!"),
        role="provider",
        user_type="customer",
        active_experience="customer",
        provider_enabled=True,
        provider_status="active",
        is_verified=True,
    )
    db_session.add(owner)
    db_session.commit()
    db_session.refresh(owner)

    tag = uuid.uuid4().hex[:6]
    samples = [
        ("Academic & Textbooks", f"OS Principles {tag}"),
        ("Fiction", f"Hidden Garden Tale {tag}"),
        ("Romance", f"Autumn Letters {tag}"),
        ("Tech & Programming", f"Distributed Code {tag}"),
        ("Classic Literature", f"Odyssey Print {tag}"),
        ("Rare Finds", f"First Folio Fragment {tag}"),
    ]
    for cat, title in samples:
        db_session.add(
            Book(
                title=title,
                author="Archive Author",
                category=cat,
                price=299.0,
                rating=4.8,
                approval_status="approved",
                owner_id=owner.id,
            )
        )
    db_session.commit()

    query_map = {
        "Academic Textbooks": f"OS Principles {tag}",
        "Fiction": f"Hidden Garden Tale {tag}",
        "Romance": f"Autumn Letters {tag}",
        "Computer Science": f"Distributed Code {tag}",
        "Classics": f"Odyssey Print {tag}",
        "Rare Finds": f"First Folio Fragment {tag}",
    }

    for requested_category, expected_title in query_map.items():
        res = client.get("/books", params={"category": requested_category, "limit": 100})
        assert res.status_code == 200
        payload = res.json()
        titles = [item["title"] for item in payload["data"]]
        assert expected_title in titles, f"{requested_category} failed to match {expected_title}"
        matched = next(item for item in payload["data"] if item["title"] == expected_title)
        assert matched["created_at"] is not None
