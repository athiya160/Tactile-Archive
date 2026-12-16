"""
Seed script - adds 20 realistic curated books with complete dynamic metadata
to the database using the shared catalog seeder.
"""
import sys
import os

# Add parent directory to sys.path so app modules import cleanly
sys.path.insert(0, os.path.abspath(os.path.join(os.path.dirname(__file__), "..")))

# Import all models to satisfy SQLAlchemy relationships
from app.models.user import User  # noqa: F401
from app.models.book import Book, BookImage  # noqa: F401
from app.models.cart import Cart, CartItem  # noqa: F401
from app.models.favorite import Favorite  # noqa: F401
from app.models.order import Order, OrderItem, BorrowRequest, RentalOrder, PurchaseOrder  # noqa: F401
from app.models.address import Address  # noqa: F401
from app.models.notification import Notification, FCMToken  # noqa: F401
from app.models.review import Review  # noqa: F401
from app.models.student_profile import StudentProfile  # noqa: F401
from app.models.reader_profile import ReaderProfile  # noqa: F401
from app.models.badge import Badge, UserBadge  # noqa: F401
from app.models.subscription import NeighborhoodSubscription  # noqa: F401
from app.models.password_reset import PasswordReset  # noqa: F401
from app.models.payment import Payment  # noqa: F401
from app.models.otp_code import OTPCode  # noqa: F401

from app.core.database import Base, SessionLocal, engine
from app.core.seed_catalog import CURATED_CATALOG_BOOKS, ensure_catalog_seeded

BOOKS = CURATED_CATALOG_BOOKS


def seed():
    Base.metadata.create_all(bind=engine)
    added = ensure_catalog_seeded(force_upsert=True)
    db = SessionLocal()
    try:
        total = db.query(Book).count()
        print(f"OK: Seeded {added} new books. Total books in DB: {total}")
    finally:
        db.close()


if __name__ == "__main__":
    seed()
