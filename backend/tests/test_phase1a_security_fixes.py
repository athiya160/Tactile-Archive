import uuid
import pytest
from fastapi.testclient import TestClient

from app.main import app
from app.core.database import SessionLocal
from app.models.user import User
from app.models.book import Book
from app.models.order import Order, OrderItem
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


def _create_user(db, prefix: str, *, role: str = "customer", is_admin: bool = False, provider_enabled: bool = False):
    unique = uuid.uuid4().hex[:8]
    user = User(
        email=f"{prefix}_{unique}@test.com",
        password=hash_password("SecTest123!"),
        name=f"{prefix}_{unique}",
        role=role,
        user_type="customer",
        active_experience="customer",
        is_admin=is_admin,
        provider_enabled=provider_enabled,
        provider_status="active" if provider_enabled else "not_enrolled",
        is_verified=True,
        onboarding_completed=True,
    )
    db.add(user)
    db.commit()
    db.refresh(user)
    token = create_access_token({"sub": user.email, "role": user.role, "is_admin": user.is_admin})
    return user, {"Authorization": f"Bearer {token}"}


def _seed_order_graph(db):
    buyer, buyer_headers = _create_user(db, "p1a_buyer")
    provider, provider_headers = _create_user(db, "p1a_provider", role="provider", provider_enabled=True)
    outsider, outsider_headers = _create_user(db, "p1a_outsider")
    admin, admin_headers = _create_user(db, "p1a_admin", is_admin=True)

    book = Book(
        title="Security Audit Handbook",
        author="Audit Author",
        price=450.0,
        stock=5,
        owner_id=provider.id,
        approval_status="approved",
    )
    db.add(book)
    db.commit()
    db.refresh(book)

    order = Order(
        user_id=buyer.id,
        status="processing",
        total_items=2,
        total_amount=520.0,
        payment_status="paid",
        shipping_status="pending",
    )
    db.add(order)
    db.commit()
    db.refresh(order)

    buy_item = OrderItem(
        order_id=order.id,
        book_id=book.id,
        book_title=book.title,
        book_author=book.author,
        is_purchase=True,
        quantity=1,
        price=450.0,
        provider_id=provider.id,
        transaction_type="buy",
    )
    rent_item = OrderItem(
        order_id=order.id,
        book_id=book.id,
        book_title=book.title,
        book_author=book.author,
        is_purchase=False,
        rental_days=14,
        quantity=1,
        price=70.0,
        provider_id=provider.id,
        transaction_type="rent",
    )
    db.add(buy_item)
    db.add(rent_item)
    db.commit()
    db.refresh(buy_item)
    db.refresh(rent_item)

    return {
        "buyer": buyer,
        "buyer_headers": buyer_headers,
        "provider": provider,
        "provider_headers": provider_headers,
        "outsider": outsider,
        "outsider_headers": outsider_headers,
        "admin": admin,
        "admin_headers": admin_headers,
        "book": book,
        "order": order,
        "buy_item": buy_item,
    }


def test_public_users_endpoint_removed_and_admin_users_protected(client, db_session):
    _, outsider_headers = _create_user(db_session, "p1a_std")
    _, admin_headers = _create_user(db_session, "p1a_adm", is_admin=True)

    # 1. Public /users enumeration endpoint must not exist or expose users
    res_unauth = client.get("/users")
    assert res_unauth.status_code in [401, 403, 404, 405]

    res_std = client.get("/users", headers=outsider_headers)
    assert res_std.status_code in [401, 403, 404, 405]

    # 2. /admin/users enforces admin auth and never exposes password hashes
    assert client.get("/admin/users").status_code in [401, 403]
    assert client.get("/admin/users", headers=outsider_headers).status_code == 403

    admin_res = client.get("/admin/users", headers=admin_headers)
    assert admin_res.status_code == 200
    rows = admin_res.json()
    assert isinstance(rows, list) and len(rows) >= 1
    assert "password" not in rows[0]


def test_orders_stats_not_shadowed_and_requires_auth(client, db_session):
    assert client.get("/orders/stats").status_code in [401, 403]

    env = _seed_order_graph(db_session)
    res = client.get("/orders/stats", headers=env["buyer_headers"])
    assert res.status_code == 200, res.text
    data = res.json()
    assert data["purchaseCount"] == 1
    assert data["rentalCount"] == 1
    assert "totalArchiveValue" in data


def test_order_tracking_ownership_enforced(client, db_session):
    env = _seed_order_graph(db_session)
    item_id = env["buy_item"].id

    # Unauthenticated blocked
    assert client.put(
        f"/orders/{item_id}/tracking",
        json={"shipping_status": "shipped"},
    ).status_code in [401, 403]

    # Unrelated outsider blocked
    assert client.put(
        f"/orders/{item_id}/tracking",
        json={"shipping_status": "shipped", "tracking_id": "FAKE-99"},
        headers=env["outsider_headers"],
    ).status_code == 403

    # Buyer cannot self-update tracking status
    assert client.put(
        f"/orders/{item_id}/tracking",
        json={"shipping_status": "delivered"},
        headers=env["buyer_headers"],
    ).status_code == 403

    # Book provider succeeds
    prov_res = client.put(
        f"/orders/{item_id}/tracking",
        json={"shipping_status": "shipped", "tracking_id": "TRK-101", "carrier": "Delhivery"},
        headers=env["provider_headers"],
    )
    assert prov_res.status_code == 200, prov_res.text

    db_session.refresh(env["order"])
    assert env["order"].shipping_status == "shipped"
    assert env["order"].tracking_id == "TRK-101"

    # Admin also permitted
    adm_res = client.put(
        f"/orders/{item_id}/tracking",
        json={"shipping_status": "delivered"},
        headers=env["admin_headers"],
    )
    assert adm_res.status_code == 200


def test_qr_handoff_authorization_and_strict_token_verification(client, db_session):
    env = _seed_order_graph(db_session)
    order_id = env["order"].id

    # 1. Unauthenticated and outsider blocked from reading QR tokens
    assert client.get(f"/orders/{order_id}/qr-code").status_code in [401, 403]
    assert client.get(f"/orders/{order_id}/qr-code", headers=env["outsider_headers"]).status_code == 403

    # 2. Buyer gets only borrower token; provider gets only lender token
    buyer_qr_res = client.get(f"/orders/{order_id}/qr-code", headers=env["buyer_headers"])
    assert buyer_qr_res.status_code == 200, buyer_qr_res.text
    buyer_qr = buyer_qr_res.json()
    assert buyer_qr["role"] == "borrower"
    assert buyer_qr["qr_token"].startswith(f"BORROWER-{order_id}-")

    prov_qr_res = client.get(f"/orders/{order_id}/qr-code", headers=env["provider_headers"])
    assert prov_qr_res.status_code == 200, prov_qr_res.text
    prov_qr = prov_qr_res.json()
    assert prov_qr["role"] == "lender"
    assert prov_qr["qr_token"].startswith(f"LENDER-{order_id}-")
    assert prov_qr["qr_token"] != buyer_qr["qr_token"]

    # 3. Outsider blocked from verifying QR (even with wildcard prefix)
    assert client.post(
        f"/orders/{order_id}/verify-qr",
        json={"qr_token": "BORROWER-fake", "role": "borrower"},
        headers=env["outsider_headers"],
    ).status_code == 403

    # 4. Cross-role spoofing rejected (buyer cannot verify lender, provider cannot verify borrower)
    assert client.post(
        f"/orders/{order_id}/verify-qr",
        json={"qr_token": prov_qr["qr_token"], "role": "lender"},
        headers=env["buyer_headers"],
    ).status_code == 403
    assert client.post(
        f"/orders/{order_id}/verify-qr",
        json={"qr_token": buyer_qr["qr_token"], "role": "borrower"},
        headers=env["provider_headers"],
    ).status_code == 403

    # 5. Substring/wildcard tokens and invalid roles rejected without releasing escrow
    assert client.post(
        f"/orders/{order_id}/verify-qr",
        json={"qr_token": "BORROWER-spoofed", "role": "borrower"},
        headers=env["buyer_headers"],
    ).status_code == 400
    assert client.post(
        f"/orders/{order_id}/verify-qr",
        json={"qr_token": "LENDER-spoofed", "role": "lender"},
        headers=env["provider_headers"],
    ).status_code == 400
    assert client.post(
        f"/orders/{order_id}/verify-qr",
        json={"qr_token": "anything", "role": "hub_override"},
        headers=env["buyer_headers"],
    ).status_code == 400

    db_session.refresh(env["order"])
    assert env["order"].escrow_released_at is None
    assert env["order"].payment_status == "paid"

    # 6. Legitimate two-party verification releases escrow only after BOTH scan
    step1 = client.post(
        f"/orders/{order_id}/verify-qr",
        json={"qr_token": buyer_qr["qr_token"], "role": "borrower"},
        headers=env["buyer_headers"],
    )
    assert step1.status_code == 200
    assert step1.json()["escrow_released"] is False

    step2 = client.post(
        f"/orders/{order_id}/verify-qr",
        json={"qr_token": prov_qr["qr_token"], "role": "lender"},
        headers=env["provider_headers"],
    )
    assert step2.status_code == 200
    assert step2.json()["escrow_released"] is True
    assert step2.json()["handoff_status"] == "handoff_completed"

    db_session.refresh(env["order"])
    assert env["order"].payment_status == "escrow_released"
    assert env["order"].escrow_released_at is not None


def test_dev_register_frontend_disabled_in_production(client, monkeypatch):
    monkeypatch.setenv("ENV", "production")
    res = client.post("/dev/register-frontend", json={"url": "https://evil.example.com"})
    assert res.status_code == 404

