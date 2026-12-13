from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.orm import Session
from app.core.database import SessionLocal
from app.models.book import Book, BookImage
from app.models.user import User
from app.models.favorite import Favorite
from app.schemas.book import BookCreate, BookResponse, BookUpdate
from app.api.auth import get_current_user
from typing import Optional, List
from fastapi.security import HTTPBearer, HTTPAuthorizationCredentials
from jose import jwt
from app.core.security import SECRET_KEY, ALGORITHM, get_jwt_secret
from app.api.auth import REVOKED_TOKENS
from app.services.recommendation_engine import (
    _collect_student_context,
    expand_category_aliases,
    is_academic_book,
    is_academic_category_name,
    is_general_customer_book,
    score_book_for_student,
)

router = APIRouter()
security = HTTPBearer(auto_error=False)

# DB connection
def get_db():
    db = SessionLocal()
    try:
        yield db
    finally:
        db.close()

# Helper to resolve user optionally for public routes
def get_optional_user(credentials: Optional[HTTPAuthorizationCredentials] = Depends(security), db: Session = Depends(get_db)):
    if not credentials:
        return None
    try:
        token = credentials.credentials
        if token in REVOKED_TOKENS:
            return None
        payload = jwt.decode(token, get_jwt_secret(), algorithms=[ALGORITHM])
        if payload.get("type") in ["refresh", "verification"]:
            return None
        email = payload.get("sub")
        if email:
            return db.query(User).filter(User.email == email).first()
    except Exception:
        pass
    return None

def serialize_book(book: Book, user_id: Optional[int] = None, db: Optional[Session] = None) -> dict:
    is_fav = False
    if user_id and db:
        fav = db.query(Favorite).filter(Favorite.user_id == user_id, Favorite.book_id == book.id).first()
        is_fav = fav is not None

    # Dynamically calculate rating
    avg_rating = book.rating or 0.0
    total_reviews = 0
    if book.reviews:
        total_reviews = len(book.reviews)
        avg_rating = sum(r.rating for r in book.reviews) / total_reviews

    # Build image gallery list (starting with primary cover)
    gallery_images = []
    if book.image_url:
        gallery_images.append(book.image_url)
    if book.images:
        for img in book.images:
            if img.image_url and img.image_url not in gallery_images:
                gallery_images.append(img.image_url)

    listing_type = "forSale"
    if (book.price or 0.0) == 0.0:
        listing_type = "donate"
    elif (book.price or 0.0) < 5.0 or (book.description and "rent" in book.description.lower()) or (book.edition and "academic" in book.edition.lower()):
        listing_type = "forRent"

    orig_price = None
    discount_pct = None
    if listing_type == "forRent" and book.price and book.price > 0:
        orig_price = round(book.price * 1.2, 2)
        discount_pct = 20.0
    elif listing_type == "forSale" and book.price and book.price > 10.0:
        orig_price = round(book.price * 1.25, 2)
        discount_pct = 20.0

    is_staff = (book.rating or 0.0) >= 4.9 or book.title in [
        "The Architect of Forgotten Dreams",
        "Whispers of the Ancient Vellum",
        "The Shadow of the Wind"
    ]

    cats = [book.category] if book.category else ["All Books"]
    if "All Books" not in cats:
        cats.append("All Books")

    # Safe Provider & Seller Serialization (Never invent ratings, locations, or badges)
    provider_info = None
    if book.owner:
        campus = None
        if hasattr(book.owner, "student_profile") and book.owner.student_profile:
            campus = getattr(book.owner.student_profile, "college", None) or getattr(book.owner.student_profile, "institution", None)
        
        provider_listings_count = len(book.owner.books) if book.owner.books else 1
        
        provider_info = {
            "id": book.owner.id,
            "name": book.owner.name or "Community Provider",
            "avatar_url": book.owner.avatar_url,
            "is_verified": bool(book.owner.is_verified or book.owner.provider_status == "active"),
            "role": book.owner.role or "customer",
            "level": book.owner.level or "Standard Reader",
            "campus": campus,
            "rating": None,  # Kept strictly null unless backed by real provider reviews
            "listings_count": provider_listings_count,
        }

    # Dynamic Availability & Action Modalities
    stock_count = book.stock if book.stock is not None else 1
    is_in_stock = stock_count > 0
    is_approved = (book.approval_status or "approved") == "approved"
    is_available = is_in_stock and is_approved

    comm_listing_type = getattr(book, "listing_type", None) or "sell"
    if comm_listing_type == "sell":
        can_buy = is_available and (book.price or 0.0) > 0.0
        can_rent = False
        can_borrow = False
    elif comm_listing_type == "rent":
        can_buy = False
        can_rent = is_available
        can_borrow = False
    elif comm_listing_type in ["lend", "borrow", "donate"]:
        can_buy = False
        can_rent = False
        can_borrow = is_available
    elif comm_listing_type == "all":
        can_buy = is_available and (book.price or 0.0) > 0.0
        can_rent = is_available
        can_borrow = is_available
    else:
        can_buy = is_available and (book.price or 0.0) > 0.0 and listing_type in ["forSale", "forRent"]
        can_rent = is_available and listing_type in ["forRent", "forSale"]
        can_borrow = is_available and (listing_type in ["donate", "borrow"] or (book.description and "borrow" in book.description.lower()))

    base_price = book.price or 0.0
    rental_options = {
        "daily_rate": round(max(base_price * 0.015, 2.0), 2) if base_price > 0 else 5.0,
        "fee_7d": round(max(base_price * 0.10, 15.0), 2) if base_price > 0 else 25.0,
        "fee_14d": round(max(base_price * 0.15, 25.0), 2) if base_price > 0 else 40.0,
        "fee_30d": round(max(base_price * 0.25, 45.0), 2) if base_price > 0 else 75.0,
        "deposit": round(base_price * 0.50, 2) if base_price > 0 else 50.0,
    }

    return {
        "id": book.id,
        "title": book.title,
        "author": book.author,
        "description": book.description or "",
        "price": book.price or 0.0,
        "rating": avg_rating,
        "totalReviews": total_reviews,
        "category": book.category or "Uncategorized",
        "categories": cats,
        "listingType": listing_type,
        "originalPrice": orig_price,
        "discountPercentage": discount_pct,
        "isStaffPick": is_staff,
        "publisher": book.publisher or "",
        "language": book.language or "",
        "isbn": book.isbn or "",
        "edition": book.edition or "",
        "pages": book.pages or "",
        "condition": book.condition or "Good",
        "stock": stock_count,
        "coverUrl": book.image_url,
        "cover_url": book.cover_url,
        "image_url": book.image_url,
        "isFavorite": is_fav,
        "owner_id": book.owner_id,
        "approval_status": book.approval_status or "approved",
        "condition_verification": book.condition_verification or "verified",
        "verification_notes": book.verification_notes or "",
        "images": gallery_images,
        "provider": provider_info,
        "provider_name": provider_info["name"] if provider_info else None,
        "provider_campus": provider_info["campus"] if provider_info else None,
        "provider_verified": provider_info["is_verified"] if provider_info else False,
        "provider_rating": provider_info["rating"] if provider_info else None,
        "is_available": is_available,
        "availability_status": "in_stock" if is_available else ("out_of_stock" if not is_in_stock else "pending_review"),
        "can_buy": can_buy,
        "can_rent": can_rent,
        "can_borrow": can_borrow,
        "rental_options": rental_options,
        "listing_type": comm_listing_type,
        "video_url": getattr(book, "video_url", None),
        "rental_price": getattr(book, "rental_price", 0.0) or (book.price if listing_type == "forRent" else 0.0),
        "rental_duration": getattr(book, "rental_duration", "weekly") or "weekly",
        "min_rental_days": getattr(book, "min_rental_days", 7) or 7,
        "max_rental_days": getattr(book, "max_rental_days", 30) or 30,
        "security_deposit": getattr(book, "security_deposit", 0.0) or rental_options["deposit"],
        "rental_terms": getattr(book, "rental_terms", None),
        "lending_duration_days": getattr(book, "lending_duration_days", 14) or 14,
        "lending_terms": getattr(book, "lending_terms", None),
        "is_price_negotiable": bool(getattr(book, "is_price_negotiable", False)),
        "shipping_preference": getattr(book, "shipping_preference", "both") or "both",
        "defects_description": getattr(book, "defects_description", None),
        "binding_type": getattr(book, "binding_type", None),
        "created_at": book.created_at.isoformat() if getattr(book, "created_at", None) else None,
    }

# 🔒 Add Book (Protected)
@router.post("/books", response_model=BookResponse)
def add_book(
    book: BookCreate,
    db: Session = Depends(get_db),
    user: User = Depends(get_current_user)
):
    # Enforce Provider mode or capability
    if not (user.is_admin or user.role == "provider" or getattr(user, "provider_enabled", False)):
        # Auto-activate provider capability if user is customer listing a book
        user.provider_enabled = True
        user.provider_status = "active"
        db.commit()

    # Listings submitted by providers enter pending_approval for review, unless admin
    status = "approved" if user.is_admin else "pending_approval"
    verification = "verified" if user.is_admin else "pending"

    # Resolve intention / listing type
    l_type = (book.listing_type or book.listingType or "sell").lower()
    if l_type in ["sell", "forsale"]:
        l_type = "sell"
    elif l_type in ["rent", "forrent"]:
        l_type = "rent"
    elif l_type in ["lend", "borrow", "donate"]:
        l_type = "lend"

    new_book = Book(
        title=book.title,
        author=book.author,
        description=book.description,
        price=book.price or 0.0,
        category=book.category.strip().title() if book.category else None,
        cover_url=book.resolved_cover_url,
        stock=book.stock if book.stock is not None else 1,
        publisher=book.publisher,
        language=book.language,
        isbn=book.isbn,
        edition=book.edition,
        pages=book.pages,
        condition=book.condition,
        owner_id=user.id,
        approval_status=status,
        condition_verification=verification,
        video_url=book.video_url,
        listing_type=l_type,
        rental_price=book.rental_price or 0.0,
        rental_duration=book.rental_duration or "weekly",
        min_rental_days=book.min_rental_days or 7,
        max_rental_days=book.max_rental_days or 30,
        security_deposit=book.security_deposit or 0.0,
        rental_terms=book.rental_terms,
        lending_duration_days=book.lending_duration_days or 14,
        lending_terms=book.lending_terms,
        is_price_negotiable=bool(book.is_price_negotiable),
        shipping_preference=book.shipping_preference or "both",
        defects_description=book.defects_description,
        binding_type=book.binding_type,
    )
    db.add(new_book)
    db.commit()
    db.refresh(new_book)

    # Insert additional gallery photos
    if book.images:
        for img_url in book.images:
            if img_url:
                db.add(BookImage(book_id=new_book.id, image_url=img_url))
        db.commit()
        db.refresh(new_book)

    return serialize_book(new_book, user.id, db)

# 🔓 Get Featured Books (Public)
@router.get("/books/featured")
def get_featured_books(
    persona: Optional[str] = None,
    explore_all: bool = False,
    db: Session = Depends(get_db),
    user: Optional[User] = Depends(get_optional_user),
):
    from sqlalchemy import case
    clean_persona = (persona or "").strip().lower()
    priority_titles = [
        'The Architect of Forgotten Dreams',
        'Whispers of the Ancient Vellum',
        'Window into Dawn',
        'Synthesis: The AI Era',
        'The Sea of Stars',
        'Crimson Leaves',
        'Calculus & Craft',
        'The Shadow of the Wind',
    ]
    order_case = case({title: idx for idx, title in enumerate(priority_titles)}, value=Book.title, else_=999)
    all_approved = (
        db.query(Book)
        .filter(Book.approval_status == "approved")
        .order_by(order_case, Book.rating.desc(), Book.id.desc())
        .all()
    )

    if clean_persona == "student" and not explore_all:
        ctx = _collect_student_context(user, db)
        scored = []
        for b in all_approved:
            include, score, _ = score_book_for_student(b, ctx)
            if include:
                scored.append((score, b))
        scored.sort(key=lambda x: (x[0], float(x[1].rating or 0.0), x[1].id), reverse=True)
        books = [b for _, b in scored[:8]]
    elif clean_persona in ("customer", "reader") and not explore_all:
        general = [b for b in all_approved if is_general_customer_book(b)]
        other = [b for b in all_approved if not is_general_customer_book(b)]
        books = (general + other)[:8]
    else:
        books = all_approved[:8]

    return {
        "data": [
            serialize_book(book, user.id if (user and hasattr(user, 'id')) else None, db)
            for book in books
        ]
    }

# 🔒 Toggle Favorite Book
@router.post("/books/{book_id}/favorite")
def toggle_favorite(
    book_id: int,
    db: Session = Depends(get_db),
    user: User = Depends(get_current_user)
):
    book = db.query(Book).filter(Book.id == book_id).first()
    if not book:
        raise HTTPException(status_code=404, detail="Book not found")
        
    fav = db.query(Favorite).filter(Favorite.user_id == user.id, Favorite.book_id == book_id).first()
    is_favorite = False
    
    if fav:
        db.delete(fav)
        db.commit()
    else:
        new_fav = Favorite(user_id=user.id, book_id=book_id)
        db.add(new_fav)
        db.commit()
        is_favorite = True
        
    return {"isFavorite": is_favorite}

@router.get("/books/categories")
def get_categories(
    persona: Optional[str] = None,
    explore_all: bool = False,
    db: Session = Depends(get_db),
):
    categories = db.query(Book.category).filter(Book.approval_status == "approved").distinct().all()
    raw_cats = [c[0].strip() for c in categories if c[0] and c[0].strip()]
    clean_persona = (persona or "").strip().lower()

    if not raw_cats:
        if clean_persona == "student" and not explore_all:
            return ["All Books", "Academic & Textbooks", "Computer Science", "Engineering", "Mathematics", "Science"]
        return ["All Books", "Fiction", "Romance", "Classic Literature", "Computer Science", "Non-Fiction", "Science"]

    # Deduplicate case-insensitively while preserving display casing
    seen = set()
    unique_cats = []
    for c in raw_cats:
        key = c.lower()
        if key not in seen:
            seen.add(key)
            unique_cats.append(c)

    if clean_persona == "student" and not explore_all:
        academic_cats = [c for c in unique_cats if is_academic_category_name(c)]
        priority_order = ("academic", "textbook", "computer science", "engineering", "math", "science", "tech")
        academic_cats.sort(
            key=lambda c: (
                next((idx for idx, tok in enumerate(priority_order) if tok in c.lower()), 99),
                c.lower(),
            )
        )
        return ["All Books"] + academic_cats

    if clean_persona in ("customer", "reader") and not explore_all:
        customer_priority = (
            "fiction", "romance", "classic", "literature", "computer science",
            "tech", "non-fiction", "nonfiction", "philosophy", "poetry", "history", "psychology", "rare",
        )
        unique_cats.sort(
            key=lambda c: (
                next((idx for idx, tok in enumerate(customer_priority) if tok in c.lower()), 99),
                c.lower(),
            )
        )

    return ["All Books"] + unique_cats

def _build_book_query(
    db: Session,
    q: Optional[str] = None,
    category: Optional[str] = None,
    min_price: Optional[float] = None,
    max_price: Optional[float] = None,
    listing_type: Optional[str] = None,
    condition: Optional[str] = None,
    available_only: Optional[bool] = None,
    sort_by: Optional[str] = "relevance"
):
    from sqlalchemy import func, or_, case

    if min_price is not None and min_price < 0:
        raise HTTPException(status_code=422, detail="min_price must be >= 0")
    if max_price is not None and max_price < 0:
        raise HTTPException(status_code=422, detail="max_price must be >= 0")
    if min_price is not None and max_price is not None and min_price > max_price:
        raise HTTPException(status_code=422, detail="min_price cannot be greater than max_price")

    query = db.query(Book).filter(Book.approval_status == "approved")

    if q and q.strip():
        term = f"%{q.strip()}%"
        clean_isbn = f"%{q.replace('-', '').strip()}%"
        query = query.filter(
            or_(
                Book.title.ilike(term),
                Book.author.ilike(term),
                func.replace(Book.isbn, '-', '').ilike(clean_isbn),
                Book.description.ilike(term),
                Book.publisher.ilike(term),
                Book.category.ilike(term)
            )
        )

    if category and category.strip() and category.strip().lower() not in ["all", "all books", "all academic"]:
        aliases = expand_category_aliases(category)
        query = query.filter(func.lower(Book.category).in_(aliases))

    if min_price is not None:
        query = query.filter(Book.price >= min_price)

    if max_price is not None:
        query = query.filter(Book.price <= max_price)

    if condition and condition.strip() and condition.strip().lower() != "all":
        query = query.filter(func.lower(Book.condition) == condition.strip().lower())

    if available_only is True:
        query = query.filter(func.coalesce(Book.stock, 1) > 0)

    if listing_type and listing_type.strip() and listing_type.strip().lower() != "all":
        lt = listing_type.strip().lower()
        if lt in ["forsale", "sale", "buy"]:
            query = query.filter(
                or_(
                    Book.listing_type.in_(["sell", "forSale", "all"]),
                    Book.price >= 5.0
                )
            )
        elif lt in ["forrent", "rent", "rental"]:
            query = query.filter(
                or_(
                    Book.listing_type.in_(["rent", "forRent", "all"]),
                    (Book.price > 0) & (Book.price < 5.0),
                    func.lower(func.coalesce(Book.description, '')).contains('rent'),
                    func.lower(func.coalesce(Book.edition, '')).contains('academic')
                )
            )
        elif lt in ["donate", "borrow", "lend", "lending"]:
            query = query.filter(
                or_(
                    Book.listing_type.in_(["lend", "borrow", "donate", "all"]),
                    Book.price == 0.0,
                    Book.price == None,
                    func.lower(func.coalesce(Book.description, '')).contains('borrow'),
                    func.lower(func.coalesce(Book.description, '')).contains('lend'),
                    func.lower(func.coalesce(Book.description, '')).contains('donate')
                )
            )

    # Sorting
    sb = (sort_by or "relevance").strip().lower()
    if sb in ["price_asc", "price_low", "lowest price"]:
        query = query.order_by(Book.price.asc(), Book.id.desc())
    elif sb in ["price_desc", "price_high", "highest price"]:
        query = query.order_by(Book.price.desc(), Book.id.desc())
    elif sb in ["newest", "recent"]:
        query = query.order_by(Book.created_at.desc(), Book.id.desc())
    elif sb in ["rating", "popularity", "popular", "most popular"]:
        query = query.order_by(Book.rating.desc(), Book.id.desc())
    else:
        priority_titles = [
            'Window into Dawn',
            'Synthesis: The AI Era',
            'The Sea of Stars',
            'Crimson Leaves',
            'Calculus & Craft',
            'The Architect of Forgotten Dreams',
            'Whispers of the Ancient Vellum',
            'The Shadow of the Wind',
        ]
        order_case = case({title: idx for idx, title in enumerate(priority_titles)}, value=Book.title, else_=999)
        query = query.order_by(order_case, Book.rating.desc(), Book.id.desc())

    return query

def _apply_persona_discovery_if_needed(
    books: List[Book],
    *,
    persona: Optional[str],
    explore_all: bool,
    q: Optional[str],
    category: Optional[str],
    sort_by: str,
    user: Optional[User],
    db: Session,
) -> List[Book]:
    """
    Applies non-destructive persona-aware ordering/filtering ONLY for default discovery
    (when not searching, not explicitly filtering a category, and explore_all is False).
    Never invents metadata and never permanently hides books across search/category/Explore All.
    """
    clean_persona = (persona or "").strip().lower()
    has_query = bool(q and q.strip())
    has_explicit_category = bool(
        category and category.strip() and category.strip().lower() not in ("all", "all books", "all academic")
    )
    if not clean_persona or explore_all or has_query or has_explicit_category:
        return books

    if clean_persona == "student":
        ctx = _collect_student_context(user, db)
        student_items = []
        for b in books:
            include, score, _ = score_book_for_student(b, ctx)
            if include:
                student_items.append((score, b))
        if sort_by in ("relevance", ""):
            student_items.sort(key=lambda x: (x[0], float(x[1].rating or 0.0), x[1].id), reverse=True)
        return [b for _, b in student_items]

    if clean_persona in ("customer", "reader") and sort_by in ("relevance", ""):
        general = [b for b in books if is_general_customer_book(b)]
        other = [b for b in books if not is_general_customer_book(b)]
        return general + other

    return books


def _execute_catalog_query(
    *,
    db: Session,
    user: Optional[User],
    q: Optional[str],
    category: Optional[str],
    min_price: Optional[float],
    max_price: Optional[float],
    listing_type: Optional[str],
    condition: Optional[str],
    available_only: Optional[bool],
    sort_by: str,
    persona: Optional[str],
    explore_all: bool,
    page: int,
    limit: int,
) -> dict:
    if page < 1:
        raise HTTPException(status_code=422, detail="page must be >= 1")
    if limit < 1:
        raise HTTPException(status_code=422, detail="limit must be >= 1")

    query = _build_book_query(
        db=db,
        q=q,
        category=category,
        min_price=min_price,
        max_price=max_price,
        listing_type=listing_type,
        condition=condition,
        available_only=available_only,
        sort_by=sort_by,
    )
    clean_persona = (persona or "").strip().lower()
    has_explicit_cat = bool(
        category and category.strip() and category.strip().lower() not in ("all", "all books", "all academic")
    )
    if clean_persona and not explore_all and not (q and q.strip()) and not has_explicit_cat:
        all_matching = _apply_persona_discovery_if_needed(
            query.all(),
            persona=clean_persona,
            explore_all=explore_all,
            q=q,
            category=category,
            sort_by=(sort_by or "relevance").strip().lower(),
            user=user,
            db=db,
        )
        total_count = len(all_matching)
        offset = (page - 1) * limit
        books = all_matching[offset: offset + limit]
    else:
        total_count = query.count()
        offset = (page - 1) * limit
        books = query.offset(offset).limit(limit).all()

    has_more = (page * limit) < total_count
    return {
        "data": [
            serialize_book(book, user.id if user else None, db)
            for book in books
        ],
        "total": total_count,
        "page": page,
        "limit": limit,
        "has_more": has_more,
    }


# 🔓 Search Books (Public) with Filters, Sorting and Pagination
@router.get("/books/search")
def search_books(
    q: Optional[str] = None,
    category: Optional[str] = None,
    min_price: Optional[float] = None,
    max_price: Optional[float] = None,
    listing_type: Optional[str] = None,
    condition: Optional[str] = None,
    available_only: Optional[bool] = None,
    sort_by: Optional[str] = "relevance",
    persona: Optional[str] = None,
    explore_all: bool = False,
    page: int = 1,
    limit: int = 20,
    db: Session = Depends(get_db),
    user: Optional[User] = Depends(get_optional_user),
):
    return _execute_catalog_query(
        db=db,
        user=user,
        q=q,
        category=category,
        min_price=min_price,
        max_price=max_price,
        listing_type=listing_type,
        condition=condition,
        available_only=available_only,
        sort_by=sort_by or "relevance",
        persona=persona,
        explore_all=explore_all,
        page=page,
        limit=limit,
    )


# 🔓 Get Books (Public) with Pagination, Search, Filtering and Sorting
@router.get("/books")
def get_catalog(
    page: int = 1,
    limit: int = 20,
    q: Optional[str] = None,
    category: Optional[str] = None,
    min_price: Optional[float] = None,
    max_price: Optional[float] = None,
    listing_type: Optional[str] = None,
    condition: Optional[str] = None,
    available_only: Optional[bool] = None,
    sort_by: Optional[str] = "relevance",
    sortBy: Optional[str] = None,
    persona: Optional[str] = None,
    explore_all: bool = False,
    db: Session = Depends(get_db),
    user: Optional[User] = Depends(get_optional_user),
):
    return _execute_catalog_query(
        db=db,
        user=user,
        q=q,
        category=category,
        min_price=min_price,
        max_price=max_price,
        listing_type=listing_type,
        condition=condition,
        available_only=available_only,
        sort_by=sortBy or sort_by or "relevance",
        persona=persona,
        explore_all=explore_all,
        page=page,
        limit=limit,
    )

# 🔓 Get Related Books (Public)
@router.get("/books/{book_id}/related")
def get_related_books(
    book_id: int,
    db: Session = Depends(get_db),
    user: Optional[User] = Depends(get_optional_user)
):
    book = db.query(Book).filter(Book.id == book_id).first()
    if not book:
        raise HTTPException(status_code=404, detail="Book not found")

    # Fetch books in same category (or other categories if few exist)
    related = db.query(Book).filter(
        Book.id != book_id,
        Book.category == book.category,
        Book.approval_status == "approved"
    ).order_by(Book.rating.desc()).limit(5).all()

    if len(related) < 3:
        more_books = db.query(Book).filter(
            Book.id != book_id,
            Book.id.notin_([b.id for b in related]),
            Book.approval_status == "approved"
        ).order_by(Book.rating.desc()).limit(5 - len(related)).all()
        related.extend(more_books)

    return {
        "data": [
            serialize_book(b, user.id if user else None, db)
            for b in related
        ]
    }

# 🔓 Get Book Details (Public)
@router.get("/books/{book_id}")
def get_book_details(book_id: int, db: Session = Depends(get_db), user: Optional[User] = Depends(get_optional_user)):
    book = db.query(Book).filter(Book.id == book_id).first()
    if not book:
        raise HTTPException(status_code=404, detail="Book not found")
        
    # Enforce listing ownership & availability:
    # If a listing is pending approval, rejected, or paused, non-owners/non-admins cannot access it
    if book.approval_status and book.approval_status not in ["approved", "active"]:
        user_id = user.id if (user and hasattr(user, "id")) else None
        is_admin = bool(user and hasattr(user, "is_admin") and user.is_admin)
        if not (user_id and (user_id == book.owner_id or is_admin)):
            raise HTTPException(status_code=404, detail="Listing not available or under review")

    user_id = user.id if (user and hasattr(user, "id")) else None
    return serialize_book(book, user_id, db)

# 🔒 Favorites Logic (Legacy/Alternative backend routes)
@router.post("/favorites/{book_id}")
def add_favorite(
    book_id: int,
    db: Session = Depends(get_db),
    user: User = Depends(get_current_user)
):
    book = db.query(Book).filter(Book.id == book_id).first()
    if not book:
        raise HTTPException(status_code=404, detail="Book not found")
        
    favorite = db.query(Favorite).filter(Favorite.user_id == user.id, Favorite.book_id == book_id).first()
    if favorite:
        return {"message": "Already favorited", "isFavorite": True}
    else:
        new_fav = Favorite(user_id=user.id, book_id=book_id)
        db.add(new_fav)
        db.commit()
        return {"message": "Added", "isFavorite": True}

@router.delete("/favorites/{book_id}")
def remove_favorite(
    book_id: int,
    db: Session = Depends(get_db),
    user: User = Depends(get_current_user)
):
    favorite = db.query(Favorite).filter(Favorite.user_id == user.id, Favorite.book_id == book_id).first()
    if favorite:
        db.delete(favorite)
        db.commit()
    return {"message": "Favorite removed"}

@router.get("/favorites")
def get_favorites(
    db: Session = Depends(get_db),
    user: User = Depends(get_current_user)
):
    favorites = db.query(Favorite).filter(Favorite.user_id == user.id).all()
    if not favorites:
        return []

    book_ids = [fav.book_id for fav in favorites]
    books = db.query(Book).filter(Book.id.in_(book_ids)).all()

    return [
        serialize_book(book, user.id, db)
        for book in books
    ]