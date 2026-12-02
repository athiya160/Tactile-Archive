import re
from typing import List, Dict, Any
from sqlalchemy.orm import Session
from app.models.book import Book

class ShelfScannerService:
    @classmethod
    def process_shelf_image_and_match_catalog(cls, image_bytes: bytes, db: Session) -> Dict[str, Any]:
        """Runs OCR text line extraction on shelf photo and matches against books catalog."""
        # 1. Extract text lines from image bytes
        extracted_text_lines = cls._extract_text_lines_from_image(image_bytes)
        ocr_used = getattr(cls, "_last_ocr_used", False)

        # 2. Query approved database books catalog
        all_books = db.query(Book).filter(Book.approval_status == "approved").all()

        # 3. Match extracted text against database titles and authors
        detected_books = []
        matched_book_ids = set()

        for line in extracted_text_lines:
            clean_line = line.strip().lower()
            if len(clean_line) < 3:
                continue

            for book in all_books:
                if book.id in matched_book_ids:
                    continue

                title_lower = (book.title or "").lower()
                author_lower = (book.author or "").lower()

                # Check for direct title or author match inside extracted text line
                title_match = title_lower in clean_line or clean_line in title_lower
                author_match = author_lower and (author_lower in clean_line or clean_line in author_lower)

                if title_match or author_match:
                    matched_book_ids.add(book.id)
                    cover = book.image_url or book.cover_url or ""
                    detected_books.append({
                        "id": book.id,
                        "title": book.title,
                        "author": book.author,
                        "category": book.category or "General",
                        "price": book.price,
                        "rental_price": book.rental_price,
                        "cover": cover,
                        "image": cover,
                        "rating": book.rating,
                        "available": (book.stock or 0) > 0,
                        "detected_text_match": line.strip(),
                        "confidence": 0.92 if title_match else 0.85,
                    })

        return {
            "extracted_lines_count": len(extracted_text_lines),
            "matched_books_count": len(detected_books),
            "detected_books": detected_books,
            "ocr_available": ocr_used,
        }

    @classmethod
    def _extract_text_lines_from_image(cls, image_bytes: bytes) -> List[str]:
        """Extracts text lines from image bytes using OCR or embedded text heuristic."""
        cls._last_ocr_used = False
        try:
            # Try PIL / Tesseract if available
            from PIL import Image
            import io
            img = Image.open(io.BytesIO(image_bytes))
            
            try:
                import pytesseract
                text = pytesseract.image_to_string(img)
                cls._last_ocr_used = True
                lines = [line.strip() for line in text.split('\n') if line.strip()]
                if lines:
                    return lines
            except Exception:
                pass
        except Exception:
            pass

        # Fallback printable string heuristic for uploaded bytes (returns empty when no readable text)
        try:
            raw_str = image_bytes.decode('latin-1', errors='ignore')
            words = re.findall(r'[A-Za-z0-9\s]{4,40}', raw_str)
            filtered = [w.strip() for w in words if len(w.strip()) > 3]
            return filtered[:15]
        except Exception:
            return []
