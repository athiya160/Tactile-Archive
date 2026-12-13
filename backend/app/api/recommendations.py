from fastapi import APIRouter, Depends, Query
from sqlalchemy.orm import Session
from typing import Optional
from app.core.database import SessionLocal
from app.models.user import User
from app.api.auth import get_current_user
from app.api.books import get_optional_user
from app.services.recommendation_engine import (
    RecommendationEngine,
    resolve_effective_persona,
)

router = APIRouter()


def get_db():
    db = SessionLocal()
    try:
        yield db
    finally:
        db.close()


@router.get("/recommendations/me")
def get_user_recommendations(
    limit: int = Query(default=10, ge=1, le=50),
    persona: Optional[str] = Query(default=None),
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    """Returns ranked candidate recommendations tailored to user's persona profile."""
    # Prevent non-students from overriding persona to student; normalize legacy reader -> customer
    safe_override = "customer" if (persona and persona.strip().lower() in ("customer", "reader")) else None
    effective_persona = resolve_effective_persona(user, safe_override)
    if effective_persona == "student":
        recommendations = RecommendationEngine.recommend_for_student(user, db, limit=limit)
    else:
        recommendations = RecommendationEngine.recommend_for_reader(user, db, limit=limit)

    return {
        "user_type": effective_persona or user.normalized_user_type,
        "count": len(recommendations),
        "recommendations": recommendations,
    }


@router.get("/recommendations")
def get_public_recommendations(
    limit: int = Query(default=10, ge=1, le=50),
    persona: Optional[str] = Query(default=None),
    user: Optional[User] = Depends(get_optional_user),
    db: Session = Depends(get_db),
):
    """Returns approved recommendations tailored to user persona, with safe fallback for guests."""
    effective_persona = resolve_effective_persona(user, persona)
    if effective_persona == "student":
        recommendations = RecommendationEngine.recommend_for_student(user, db, limit=limit)
        user_type = "student"
    elif user is not None:
        recommendations = RecommendationEngine.recommend_for_reader(user, db, limit=limit)
        user_type = effective_persona or user.normalized_user_type
    else:
        recommendations = RecommendationEngine.recommend_for_reader(None, db, limit=limit)
        user_type = effective_persona or "guest"

    return {
        "user_type": user_type,
        "count": len(recommendations),
        "recommendations": recommendations,
    }
