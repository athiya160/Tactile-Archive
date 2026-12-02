from fastapi import APIRouter, Depends, UploadFile, File, HTTPException
from sqlalchemy.orm import Session
from app.core.database import SessionLocal
from app.models.user import User
from app.api.auth import get_current_user
from app.services.shelf_scanner import ShelfScannerService
from app.core.upload_security import read_bounded_file, validate_image_bytes, MAX_FILE_SIZE

router = APIRouter()

def get_db():
    db = SessionLocal()
    try:
        yield db
    finally:
        db.close()

@router.post("/shelf-scan/upload")
async def scan_bookshelf_image(
    file: UploadFile = File(...),
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db)
):
    """Processes uploaded bookshelf photo, performs OCR text extraction, matches books, and generates digital shelf insights."""
    image_bytes = await read_bounded_file(file, max_size=MAX_FILE_SIZE)
    validate_image_bytes(
        image_bytes,
        client_filename=file.filename,
        client_mime_type=file.content_type
    )

    results = ShelfScannerService.process_shelf_image_and_match_catalog(image_bytes, db)
    detected_books = results.get("detected_books", [])

    genre_counts = {}
    for b in detected_books:
        g = b.get("category") or "General"
        genre_counts[g] = genre_counts.get(g, 0) + 1

    total = len(detected_books)
    genres = [
        {
            "name": name,
            "percentage": round((count / total) * 100) if total > 0 else 0,
            "count": count,
        }
        for name, count in genre_counts.items()
    ]

    return {
        "user_id": user.id,
        "filename": file.filename,
        "ocr_available": results.get("ocr_available", False),
        "extracted_lines_count": results.get("extracted_lines_count", 0),
        "detected_count": total,
        "detected_books": detected_books,
        "shelf_insights": {
            "genres": genres,
            "reading_status": {
                "read": 0,
                "reading": 0,
                "unread": total,
                "total": total,
            },
            "shelf_health": {
                "good": total,
                "fair": 0,
                "damaged": 0,
            },
            "ai_insight": (
                f"Matched {total} catalog title(s) from your uploaded shelf image."
                if total > 0
                else "No catalog titles were detected in this image. Try a sharper front-facing spine photo or upload manually."
            ),
            "recommended_from_shelf": [],
        },
    }
