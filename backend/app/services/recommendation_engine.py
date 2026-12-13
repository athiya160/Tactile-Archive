import json
import re
from typing import Any, Dict, List, Optional, Tuple
from sqlalchemy.orm import Session
from app.models.book import Book
from app.models.reader_profile import ReaderProfile
from app.models.student_data import StudentSubject
from app.models.student_profile import StudentProfile
from app.models.user import User

# Canonical category synonym groups across UI filters and seeded/provider DB values
CATEGORY_ALIASES: Dict[str, Tuple[str, ...]] = {
    "academic": ("academic", "academic & textbooks", "academic textbooks", "textbooks", "academic & college", "study"),
    "academic textbooks": ("academic textbooks", "academic & textbooks", "textbooks", "academic", "academic & college"),
    "academic & textbooks": ("academic & textbooks", "academic textbooks", "textbooks", "academic", "academic & college"),
    "academic & college": ("academic & college", "academic & textbooks", "textbooks", "academic"),
    "textbooks": ("textbooks", "academic & textbooks", "academic", "academic & college"),
    "computer science": ("computer science", "tech & programming", "technology"),
    "tech & programming": ("tech & programming", "technology", "computer science"),
    "technology": ("technology", "tech & programming", "computer science"),
    "science": ("science", "science & nature"),
    "science & nature": ("science & nature", "science"),
    "science & tech": ("science & tech", "science", "science & nature", "technology", "tech & programming", "computer science"),
    "engineering": ("engineering",),
    "mathematics": ("mathematics", "math"),
    "fiction": ("fiction",),
    "fiction & literature": ("fiction", "classic literature", "literature & classics", "literature"),
    "classics": ("classic literature", "literature & classics", "classics", "literature"),
    "classic literature": ("classic literature", "literature & classics", "classics", "literature"),
    "literature": ("literature", "literature & classics", "classic literature", "fiction"),
    "literature & classics": ("literature & classics", "classic literature", "literature", "classics"),
    "romance": ("romance", "romance & drama"),
    "romance & drama": ("romance & drama", "romance"),
    "history & biography": ("history & biography", "history & maps", "history"),
    "history & maps": ("history & maps", "history & biography", "history"),
    "history & philosophy": ("history & philosophy", "history & maps", "history & biography", "philosophy"),
    "non-fiction": ("non-fiction", "nonfiction"),
    "nonfiction": ("non-fiction", "nonfiction"),
    "self development": ("self development", "self-improvement", "psychology"),
    "self-improvement": ("self-improvement", "self development", "psychology"),
    "rare finds": ("rare finds", "rare finds & collectibles"),
    "rare finds & collectibles": ("rare finds & collectibles", "rare finds"),
}

ACADEMIC_CATEGORY_EXACT = {
    "academic",
    "academic & textbooks",
    "academic & college",
    "textbooks",
    "computer science",
    "engineering",
    "mathematics",
    "math",
    "science",
    "science & nature",
    "science & tech",
    "technology",
    "tech & programming",
    "competitive exams",
    "economics",
    "medical",
}

ACADEMIC_TEXTBOOK_EXACT = {
    "academic",
    "academic & textbooks",
    "academic & college",
    "textbooks",
}

NON_ACADEMIC_CATEGORY_EXACT = {
    "fiction",
    "fiction & literature",
    "romance",
    "romance & drama",
    "science fiction",
    "sci-fi",
    "fantasy",
    "mystery",
    "mystery & thriller",
    "thriller",
    "poetry",
    "poetry & arts",
    "children",
    "children & comics",
    "children & young adult",
    "classic literature",
    "literature & classics",
    "classics",
    "literature",
}

GENERAL_CUSTOMER_PRIORITY_EXACT = {
    "fiction",
    "fiction & literature",
    "romance",
    "romance & drama",
    "classic literature",
    "literature & classics",
    "classics",
    "literature",
    "computer science",
    "technology",
    "tech & programming",
    "non-fiction",
    "philosophy",
    "poetry",
    "poetry & arts",
    "history & maps",
    "history & biography",
    "psychology",
    "science fiction",
    "business & finance",
    "self development",
    "self-improvement",
    "rare finds",
    "rare finds & collectibles",
    "mystery & thriller",
}

_STOP_WORDS = {
    "with", "from", "that", "this", "into", "your", "study", "course",
    "semester", "notes", "book", "books", "and", "the", "for", "part",
}


def expand_category_aliases(category: str) -> List[str]:
    clean = (category or "").strip().lower()
    if not clean:
        return []
    aliases = CATEGORY_ALIASES.get(clean, (clean,))
    return list(dict.fromkeys(aliases))


def resolve_effective_persona(user: Optional[User], explicit_persona: Optional[str] = None) -> Optional[str]:
    if explicit_persona and explicit_persona.strip():
        p = explicit_persona.strip().lower()
        if p == "reader":
            return "customer"
        if p in ("student", "customer"):
            # Do not allow non-student authenticated accounts to escalate into student discovery
            if p == "student" and user is not None:
                raw_type = (getattr(user, "user_type", None) or "").strip().lower()
                is_admin = bool(getattr(user, "is_admin", False))
                if raw_type != "student" and not is_admin:
                    return "customer"
            return p
    if user is None:
        return None
    raw_type = (getattr(user, "user_type", None) or "").strip().lower()
    active_exp = (getattr(user, "active_experience", None) or "").strip().lower()
    if raw_type == "student":
        return "customer" if active_exp in ("customer", "reader") else "student"
    return "customer"


def is_non_academic_book(book: Book) -> bool:
    cat = (book.category or "").strip().lower()
    if not cat:
        return False
    # Explicitly check science fiction before any substring "science" match
    if "science fiction" in cat or "sci-fi" in cat:
        return True
    return cat in NON_ACADEMIC_CATEGORY_EXACT


def is_academic_book(book: Book) -> bool:
    cat = (book.category or "").strip().lower()
    edition = (book.edition or "").strip().lower()
    title = (book.title or "").strip().lower()

    if is_non_academic_book(book):
        return False

    if cat in ACADEMIC_CATEGORY_EXACT:
        return True
    if any(tok in cat for tok in ("textbook", "academic", "computer science", "engineering", "mathematic", "programming", "competitive exam")):
        return True
    if "academic" in edition or "textbook" in edition:
        return True
    if not cat and any(tok in title for tok in ("textbook", "calculus", "algorithms", "engineering", "computer science", "physics", "chemistry")):
        return True
    return False


def is_academic_category_name(category_name: str) -> bool:
    cat = (category_name or "").strip().lower()
    if not cat or cat in ("all", "all books", "all academic"):
        return True
    if "science fiction" in cat or "sci-fi" in cat or cat in NON_ACADEMIC_CATEGORY_EXACT:
        return False
    if cat in ACADEMIC_CATEGORY_EXACT:
        return True
    return any(tok in cat for tok in ("textbook", "academic", "computer science", "engineering", "mathematic", "programming", "competitive exam", "science", "tech"))


def is_general_customer_book(book: Book) -> bool:
    cat = (book.category or "").strip().lower()
    return cat in GENERAL_CUSTOMER_PRIORITY_EXACT or is_non_academic_book(book)


def _extract_tokens(text: Optional[str]) -> List[str]:
    if not text:
        return []
    raw_tokens = re.findall(r"[a-zA-Z0-9]{3,}", text.lower())
    return [t for t in raw_tokens if t not in _STOP_WORDS]


def _book_action_flags(book: Book) -> Dict[str, Any]:
    stock_count = book.stock if book.stock is not None else 1
    is_in_stock = stock_count > 0
    is_approved = (book.approval_status or "approved") == "approved"
    is_available = is_in_stock and is_approved

    price = float(book.price or 0.0)
    legacy_type = "forSale"
    if price == 0.0:
        legacy_type = "donate"
    elif price < 5.0 or (book.description and "rent" in book.description.lower()) or (book.edition and "academic" in book.edition.lower()):
        legacy_type = "forRent"

    comm_type = (getattr(book, "listing_type", None) or "sell").lower()
    if comm_type == "sell":
        can_buy = is_available and price > 0.0
        can_rent = False
        can_borrow = False
    elif comm_type == "rent":
        can_buy = False
        can_rent = is_available
        can_borrow = False
    elif comm_type in ("lend", "borrow", "donate"):
        can_buy = False
        can_rent = False
        can_borrow = is_available
    elif comm_type == "all":
        can_buy = is_available and price > 0.0
        can_rent = is_available
        can_borrow = is_available
    else:
        can_buy = is_available and price > 0.0 and legacy_type in ("forSale", "forRent")
        can_rent = is_available and legacy_type in ("forRent", "forSale")
        can_borrow = is_available and (legacy_type in ("donate", "borrow") or (book.description and "borrow" in book.description.lower()))

    stored_rental = getattr(book, "rental_price", None)
    if stored_rental and stored_rental > 0:
        rental_val = float(stored_rental)
    elif price > 0:
        rental_val = round(price * 0.25, 2)
    else:
        rental_val = 0.0

    return {
        "listing_type": comm_type,
        "listingType": legacy_type,
        "can_buy": can_buy,
        "can_rent": can_rent,
        "can_borrow": can_borrow,
        "is_available": is_available,
        "available": is_available,
        "stock": stock_count,
        "rental_price": rental_val,
    }


def _collect_student_context(user: Optional[User], db: Session) -> Dict[str, Any]:
    if not user:
        return {
            "subjects": [],
            "course": "",
            "raw_course": "",
            "education_level": "",
            "raw_education_level": "",
            "semester": "",
            "raw_semester": "",
            "exam_goal": "",
            "syllabus_tokens": [],
            "linked_book_ids": {},
        }

    sp = getattr(user, "student_profile", None)
    if sp is None:
        sp = db.query(StudentProfile).filter(StudentProfile.user_id == user.id).first()

    subjects = RecommendationEngine._parse_json_list(sp.subjects) if sp else []
    academic_interests = RecommendationEngine._parse_json_list(sp.academic_interests) if sp else []
    for item in academic_interests:
        cleaned = item
        if ":" in item:
            # Skip metadata labels like "College: MIT" / "Semester: 5" for subject list
            prefix = item.split(":", 1)[0].strip()
            if prefix in ("college", "semester", "academic year"):
                continue
            cleaned = item.split(":", 1)[1].strip()
        if cleaned and cleaned not in subjects:
            subjects.append(cleaned)

    syllabus_tokens: List[str] = []
    if sp and sp.syllabus_details:
        syllabus_tokens.extend(_extract_tokens(sp.syllabus_details))

    linked_book_ids: Dict[int, str] = {}
    enrolled_subjects = db.query(StudentSubject).filter(StudentSubject.user_id == user.id).all()
    for subj in enrolled_subjects:
        if subj.name and subj.name.strip().lower() not in subjects:
            subjects.append(subj.name.strip().lower())
        if subj.code and subj.code.strip().lower() not in subjects:
            subjects.append(subj.code.strip().lower())
        if subj.syllabus:
            syllabus_tokens.extend(_extract_tokens(subj.syllabus))
        if subj.textbook_ids:
            try:
                ids = json.loads(subj.textbook_ids)
                if isinstance(ids, list):
                    for raw_bid in ids:
                        try:
                            linked_book_ids[int(raw_bid)] = subj.name or subj.code or "Enrolled Subject"
                        except (TypeError, ValueError):
                            continue
            except Exception:
                pass

    return {
        "subjects": subjects,
        "course": (sp.course or "").strip().lower() if sp else "",
        "raw_course": (sp.course or "").strip() if sp else "",
        "education_level": (sp.education_level or "").strip().lower() if sp else "",
        "raw_education_level": (sp.education_level or "").strip() if sp else "",
        "semester": (sp.semester or "").strip().lower() if sp else "",
        "raw_semester": (sp.semester or "").strip() if sp else "",
        "exam_goal": (sp.exam_goal or "").strip().lower() if sp else "",
        "syllabus_tokens": list(dict.fromkeys(syllabus_tokens)),
        "linked_book_ids": linked_book_ids,
    }


def score_book_for_student(book: Book, ctx: Dict[str, Any]) -> Tuple[bool, float, List[str]]:
    """
    Scores a candidate approved book for a Student.
    Returns (include_in_default_student_feed, score, match_reasons).
    """
    score = 0.0
    matched_reasons: List[str] = []
    direct_student_match = False

    title_lower = (book.title or "").lower()
    desc_lower = (book.description or "").lower()
    cat_lower = (book.category or "").strip().lower()
    edition_lower = (book.edition or "").lower()
    combined_text = f"{title_lower} {desc_lower} {cat_lower} {edition_lower}"

    # 1. Explicit linked textbook ID from StudentSubject
    linked_map = ctx.get("linked_book_ids", {})
    if book.id in linked_map:
        score += 6.0
        direct_student_match = True
        matched_reasons.append(f"Linked Textbook: {linked_map[book.id]}")

    # 2. Subject / Course-code matching
    for subj in ctx.get("subjects", []):
        if subj and subj in combined_text:
            score += 3.0
            direct_student_match = True
            reason = f"Subject: {subj.title()}"
            if reason not in matched_reasons:
                matched_reasons.append(reason)

    # 3. Syllabus topic matching (from StudentProfile.syllabus_details & StudentSubject.syllabus)
    syllabus_hits = 0
    for tok in ctx.get("syllabus_tokens", []):
        if tok in combined_text:
            syllabus_hits += 1
    if syllabus_hits > 0:
        score += min(syllabus_hits * 1.5, 4.5)
        direct_student_match = True
        matched_reasons.append("Syllabus Match")

    # 4. Course relevance
    course = ctx.get("course", "")
    if course:
        course_tokens = [t for t in _extract_tokens(course) if len(t) >= 4]
        if course in combined_text or (course_tokens and all(t in combined_text for t in course_tokens[:2])):
            score += 3.0
            direct_student_match = True
            matched_reasons.append(f"Course: {ctx['raw_course']}")
        elif any(t in combined_text for t in course_tokens):
            score += 1.5
            direct_student_match = True
            matched_reasons.append(f"Course: {ctx['raw_course']}")

    # 5. Semester relevance (only when reliable semester text/number matches actual book metadata)
    semester = ctx.get("semester", "")
    if semester:
        sem_nums = re.findall(r"\d+", semester)
        sem_matched = semester in combined_text
        if not sem_matched and sem_nums:
            num = sem_nums[0]
            if re.search(rf"\b(semester|sem)\s*{re.escape(num)}\b", combined_text):
                sem_matched = True
        if sem_matched:
            score += 2.5
            direct_student_match = True
            matched_reasons.append(f"Semester: {ctx['raw_semester']}")

    # 6. Education level & Exam goal
    edu_level = ctx.get("education_level", "")
    if edu_level and edu_level in combined_text:
        score += 1.5
        direct_student_match = True
        matched_reasons.append(f"Level: {ctx['raw_education_level']}")

    exam_goal = ctx.get("exam_goal", "")
    if exam_goal and exam_goal in combined_text:
        score += 2.0
        direct_student_match = True
        matched_reasons.append("Exam Goal Match")

    # Do NOT fill the default Student feed with unrelated fiction or romance
    if is_non_academic_book(book) and not direct_student_match:
        return False, 0.0, []

    # 7. Academic Textbooks & Academic Categories priority
    if cat_lower in ACADEMIC_TEXTBOOK_EXACT or "textbook" in edition_lower or "academic" in edition_lower:
        score += 4.0
        matched_reasons.append("Academic Textbook")
    elif is_academic_book(book):
        score += 2.5
        if book.category:
            matched_reasons.append(f"Academic: {book.category}")
    elif not direct_student_match:
        # Exclude uncategorized or non-academic general books unless directly matched
        return False, 0.0, []

    # Tie-breaker using actual rating/stock (without inventing ratings)
    if book.rating and book.rating > 0:
        score += float(book.rating) * 0.25
    if (book.stock if book.stock is not None else 1) > 0:
        score += 0.5

    if not matched_reasons:
        matched_reasons.append("Academic Resource")

    return True, score, matched_reasons


class RecommendationEngine:
    @staticmethod
    def _parse_json_list(val) -> List[str]:
        if not val:
            return []
        try:
            res = json.loads(val)
            if isinstance(res, list):
                return [str(item).strip().lower() for item in res if item]
            return []
        except Exception:
            return []

    @classmethod
    def _serialize_recommendation(cls, b: Book, score: float, match_reasons: List[str]) -> Dict[str, Any]:
        price_val = float(b.price or 0.0)
        cover = getattr(b, "image_url", b.cover_url or "")
        flags = _book_action_flags(b)
        return {
            "id": b.id,
            "title": b.title,
            "author": b.author,
            "description": b.description or "",
            "category": b.category or "Uncategorized",
            "price": price_val,
            "rental_price": flags["rental_price"],
            "image": cover,
            "image_url": cover,
            "cover_url": cover,
            "coverUrl": cover,
            "rating": float(b.rating or 0.0),
            "condition": b.condition or "Good",
            "edition": b.edition or "",
            "stock": flags["stock"],
            "available": flags["available"],
            "is_available": flags["is_available"],
            "can_buy": flags["can_buy"],
            "can_rent": flags["can_rent"],
            "can_borrow": flags["can_borrow"],
            "listing_type": flags["listing_type"],
            "listingType": flags["listingType"],
            "approval_status": b.approval_status or "approved",
            "match_score": round(score, 2),
            "match_reasons": match_reasons,
        }

    @classmethod
    def get_recommendations_for_user(cls, user: User, db: Session, limit: int = 10) -> List[Dict[str, Any]]:
        """Determines persona type and returns ranked approved recommendations."""
        persona = resolve_effective_persona(user)
        if persona == "student":
            return cls.recommend_for_student(user, db, limit)
        return cls.recommend_for_reader(user, db, limit)

    @classmethod
    def recommend_for_student(cls, user: Optional[User], db: Session, limit: int = 10) -> List[Dict[str, Any]]:
        """Candidate generation and weighted scoring for Student persona (approved books only)."""
        ctx = _collect_student_context(user, db)

        # Strictly enforce approval_status == "approved" on all candidate recommendations
        approved_books = db.query(Book).filter(Book.approval_status == "approved").all()
        scored_books = []

        for book in approved_books:
            include, score, matched_reasons = score_book_for_student(book, ctx)
            if not include:
                continue
            scored_books.append({
                "book": book,
                "score": score,
                "match_reasons": matched_reasons,
            })

        scored_books.sort(key=lambda x: (x["score"], x["book"].id), reverse=True)
        top_candidates = scored_books[:limit]
        return [
            cls._serialize_recommendation(item["book"], item["score"], item["match_reasons"])
            for item in top_candidates
        ]

    @classmethod
    def recommend_for_reader(cls, user: Optional[User], db: Session, limit: int = 10) -> List[Dict[str, Any]]:
        """Candidate generation and weighted scoring for Customer / Reader persona (approved books only)."""
        rp = getattr(user, "reader_profile", None) if user else None
        if user and rp is None:
            rp = db.query(ReaderProfile).filter(ReaderProfile.user_id == user.id).first()

        genres = cls._parse_json_list(rp.genres) if rp else []
        favorite_authors = cls._parse_json_list(rp.favorite_authors) if rp else []

        # Strictly enforce approval_status == "approved"
        approved_books = db.query(Book).filter(Book.approval_status == "approved").all()
        scored_books = []

        for book in approved_books:
            score = 0.0
            matched_reasons = []

            title_lower = (book.title or "").lower()
            desc_lower = (book.description or "").lower()
            cat_lower = (book.category or "").lower()
            author_lower = (book.author or "").lower()

            # 1. Favorite Author matching (+4.0 points)
            for author in favorite_authors:
                if author and (author in author_lower or author_lower in author):
                    score += 4.0
                    matched_reasons.append(f"Author: {book.author}")

            # 2. Favorite Genre matching (+2.5 points per matching genre)
            for genre in genres:
                if genre and (genre in cat_lower or genre in title_lower or genre in desc_lower):
                    score += 2.5
                    if f"Genre: {genre.title()}" not in matched_reasons:
                        matched_reasons.append(f"Genre: {genre.title()}")

            # 3. General-reading category boost for Customer / Reader discovery
            if is_general_customer_book(book):
                score += 1.5
                if not matched_reasons and book.category:
                    matched_reasons.append(f"Category: {book.category}")

            # 4. Actual rating boost when present
            if book.rating and book.rating > 0:
                score += float(book.rating) * 0.5

            if (book.stock if book.stock is not None else 1) > 0:
                score += 0.25

            if not matched_reasons:
                matched_reasons.append(book.category or "Community Catalog")

            scored_books.append({
                "book": book,
                "score": score,
                "match_reasons": matched_reasons,
            })

        scored_books.sort(key=lambda x: (x["score"], x["book"].id), reverse=True)
        top_candidates = scored_books[:limit]
        return [
            cls._serialize_recommendation(item["book"], item["score"], item["match_reasons"])
            for item in top_candidates
        ]
