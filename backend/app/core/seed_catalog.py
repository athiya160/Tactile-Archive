"""
Idempotent catalog seeder providing 20 curated sample books when the database
catalog is empty. Safe across both local SQLite and production PostgreSQL.
"""
import logging
from app.core.database import SessionLocal
from app.models.book import Book
from app.models.user import User

logger = logging.getLogger("uvicorn.error")

CURATED_CATALOG_BOOKS = [
    (
        "Window into Dawn",
        "Sarah Penrose",
        "A luminous collection of essays and reflections capturing quiet morning observations, meditative encounters with the natural world, and introspective musings.",
        "Non-fiction",
        0.0,
        "Meridian Publishing",
        "English",
        "9781982137274",
        "/images/window_into_dawn.jpg",
        4.9,
        "1st Edition",
        "228",
        "Good",
    ),
    (
        "Synthesis: The AI Era",
        "D. Sterling",
        "A rigorous examination of synthetic intelligence, algorithmic culture, and the cognitive evolution of mankind in the modern technological epoch.",
        "Technology",
        18.50,
        "Cyberne Press",
        "English",
        "9780262033848",
        "/images/synthesis_ai_era.jpg",
        4.8,
        "Revised Hardcover",
        "412",
        "Like New",
    ),
    (
        "The Sea of Stars",
        "Elena Vance",
        "A poetic maritime journey through cosmic cartography and forgotten stellar navigations across the edge of the known universe.",
        "Fiction",
        1.50,
        "Archipelago House",
        "English",
        "9780143127741",
        "/images/sea_of_stars.jpg",
        4.8,
        "1st Edition",
        "312",
        "Very Good",
    ),
    (
        "Crimson Leaves",
        "Marcus Gray",
        "An evocative anthology chronicling memory, autumnal nostalgia, and human longing woven through lyrical prose.",
        "Fiction",
        12.00,
        "Oak & Ash Press",
        "English",
        "9780062316097",
        "/images/crimson_leaves.jpg",
        4.7,
        "Clothbound Collector",
        "264",
        "Fine",
    ),
    (
        "Calculus & Craft",
        "Prof. Leo Aris",
        "Bridging pure mathematical analysis with classical engineering, typography, and functional craftsmanship for serious scholars.",
        "Textbooks",
        3.00,
        "Cambridge Academic Texts",
        "English",
        "9780521876543",
        "/images/calculus_and_craft.jpg",
        4.9,
        "Academic 3rd Edition",
        "580",
        "Good",
    ),
    (
        "The Architect of Forgotten Dreams",
        "Julian Thorne",
        "A sweeping narrative that bridges the gap between historical fact and ethereal fantasy. Perfect for quiet afternoons.",
        "Fiction",
        2.00,
        "The Bodleian Archival Press",
        "English",
        "9780374275631",
        "/images/hero_architect.jpg",
        4.95,
        "Collector's First Issue",
        "448",
        "Fine",
    ),
    (
        "Whispers of the Ancient Vellum",
        "Elias Thorne",
        "A profound exploration into the tactile history of forgotten binding techniques, antique manuscript preservation, and early literary craftsmanship.",
        "Rare Finds",
        2.50,
        "The Oxford Guild",
        "English (Old Variant)",
        "9780198813456",
        "/images/whispers_ancient_vellum.jpg",
        4.9,
        "1st / 1924",
        "342 Heavy Stock",
        "Collector",
    ),
    (
        "The Shadow of the Wind",
        "Carlos Ruiz Zafon",
        "Set in post-war Barcelona's Cemetery of Forgotten Books, this gothic mystery echoes with romance, rare manuscripts, and haunting intrigue.",
        "Fiction",
        4.50,
        "Penguin Books",
        "English",
        "9780143034902",
        "/images/shadow_of_wind.jpg",
        4.8,
        "Special Illustrated Edition",
        "487",
        "Very Good",
    ),
    (
        "The Great Gatsby",
        "F. Scott Fitzgerald",
        "A portrait of the Jazz Age in all its decadence and excess, Gatsby explores the disillusionment of the American Dream.",
        "Fiction",
        9.99,
        "Scribner",
        "English",
        "9780743273565",
        "/images/the_great_gatsby.jpg",
        4.8,
        "Scribner Classic",
        "180",
        "Good",
    ),
    (
        "Stoner",
        "John Williams",
        "A quiet, unheralded life rendered with utter perfection. The story of an unassuming Midwestern academic and his devotion to literature.",
        "Fiction",
        2.20,
        "New York Review Books",
        "English",
        "9781590171998",
        "/images/stoner.jpg",
        4.7,
        "NYRB Classics",
        "288",
        "Very Good",
    ),
    (
        "Circe",
        "Madeline Miller",
        "In the house of Helios, god of the sun and mightiest of the Titans, a daughter is born who finds herself possessing the craft of witchcraft.",
        "Fiction",
        14.50,
        "Little, Brown and Company",
        "English",
        "9780316556347",
        "/images/circe.jpg",
        4.9,
        "1st Edition",
        "393",
        "Like New",
    ),
    (
        "Kafka on the Shore",
        "Haruki Murakami",
        "A tour de force of metaphysical reality comprising two remarkable characters: a teenage runaway and an aging simpleton who can talk to cats.",
        "Fiction",
        3.50,
        "Vintage",
        "English",
        "9781400079278",
        "/images/kafka_on_the_shore.jpg",
        4.8,
        "Vintage International",
        "467",
        "Good",
    ),
    (
        "The Goldfinch",
        "Donna Tartt",
        "Theo Decker, a thirteen-year-old New Yorker, miraculously survives an accident that kills his mother, leading him into the shadowy world of antique art.",
        "Fiction",
        16.00,
        "Little, Brown",
        "English",
        "9780316055437",
        "/images/the_goldfinch.jpg",
        4.7,
        "Hardcover 1st Edition",
        "771",
        "Very Good",
    ),
    (
        "The Alchemist",
        "Paulo Coelho",
        "The mystical story of Santiago, an Andalusian shepherd boy who yearns to travel in search of a worldly treasure.",
        "Fiction",
        1.80,
        "HarperOne",
        "English",
        "9780062315007",
        "/images/the_alchemist.jpg",
        4.8,
        "25th Anniversary Edition",
        "197",
        "Good",
    ),
    (
        "A Moveable Feast",
        "Ernest Hemingway",
        "Hemingway's classic memoir of Paris in the 1920s, capturing the golden age of American expatriate writers with tenderness and vigor.",
        "Non-fiction",
        2.00,
        "Scribner",
        "English",
        "9781439182710",
        "/images/a_moveable_feast.jpg",
        4.6,
        "Restored Edition",
        "240",
        "Good",
    ),
    (
        "Notes from Underground",
        "Fyodor Dostoevsky",
        "A devastating self-portrait of an alienated, bitter former civil servant living in St. Petersburg, pioneering existential literature.",
        "Fiction",
        10.50,
        "Vintage",
        "English",
        "9780679734529",
        "/images/notes_from_underground.jpg",
        4.7,
        "Vintage Classics",
        "160",
        "Good",
    ),
    (
        "The Waste Land",
        "T.S. Eliot",
        "One of the most important 20th-century poems, expressing the disillusionment and psychic fracture of the post-WWI generation.",
        "Poetry",
        0.0,
        "Faber & Faber",
        "English",
        "9780571057061",
        "/images/book1.jpg",
        4.9,
        "Faber 1st Edition",
        "64",
        "Fine",
    ),
    (
        "The Philosophy of Silence",
        "Archival Curators",
        "A rare treatise meditating on stillness, contemplation, monastic traditions, and the lost craft of quiet concentration.",
        "Philosophy",
        42.00,
        "The Tactile Archive",
        "English",
        "9780198819999",
        "/images/philosophy_of_silence.jpg",
        4.8,
        "Archive Folio",
        "310",
        "Collector",
    ),
    (
        "Ephemeral Architecture",
        "Studio Nocturne",
        "A photographic and analytical study of temporary pavilions, nomadic structures, and transient spatial installations.",
        "Textbooks",
        8.50,
        "Form & Space",
        "English",
        "9783775744881",
        "/images/ephemeral_architecture.jpg",
        4.5,
        "Monograph Series",
        "280",
        "Like New",
    ),
    (
        "Meditations",
        "Marcus Aurelius",
        "Personal reflections by the Roman Emperor Marcus Aurelius offering timeless Stoic wisdom on duty, resilience, and inner tranquility.",
        "Philosophy",
        24.00,
        "Modern Library",
        "English",
        "9780812968255",
        "/images/meditations.jpg",
        4.9,
        "Modern Library Edition",
        "254",
        "Fine",
    ),
]


def _get_or_create_catalog_curator(db) -> User:
    curator = db.query(User).filter(User.email == "catalog@thetactilearchive.com").first()
    if curator:
        return curator

    from app.api.auth import hash_password
    import secrets

    curator = User(
        email="catalog@thetactilearchive.com",
        password=hash_password(secrets.token_urlsafe(24)),
        name="The Tactile Archive Curators",
        role="provider",
        user_type="customer",
        active_experience="customer",
        provider_enabled=True,
        provider_status="active",
        is_verified=True,
        onboarding_completed=True,
    )
    db.add(curator)
    db.commit()
    db.refresh(curator)
    return curator


def ensure_catalog_seeded(force_upsert: bool = False) -> int:
    """
    Populates the books table with curated sample listings if empty (or when
    force_upsert is True). Returns the count of newly inserted books.
    """
    db = SessionLocal()
    try:
        if not force_upsert and db.query(Book).count() > 0:
            return 0

        owner = _get_or_create_catalog_curator(db)
        added = 0
        for (
            title,
            author,
            desc,
            cat,
            price,
            pub,
            lang,
            isbn,
            cover,
            rating,
            edition,
            pages,
            condition,
        ) in CURATED_CATALOG_BOOKS:
            existing = db.query(Book).filter(Book.title == title).first()
            listing_type = "lend" if price == 0.0 else ("rent" if price < 5.0 else "sell")
            rental_price = price if listing_type == "rent" else 0.0

            if not existing:
                db.add(
                    Book(
                        title=title,
                        author=author,
                        description=desc,
                        category=cat,
                        price=price,
                        rental_price=rental_price,
                        listing_type=listing_type,
                        publisher=pub,
                        language=lang,
                        isbn=isbn,
                        cover_url=cover,
                        rating=rating,
                        edition=edition,
                        pages=pages,
                        condition=condition,
                        stock=3,
                        approval_status="approved",
                        condition_verification="verified",
                        owner_id=owner.id,
                    )
                )
                added += 1
            elif force_upsert:
                existing.author = author
                existing.description = desc
                existing.category = cat
                existing.price = price
                existing.rental_price = rental_price
                existing.listing_type = listing_type
                existing.publisher = pub
                existing.language = lang
                existing.isbn = isbn
                existing.cover_url = cover
                existing.rating = rating
                existing.edition = edition
                existing.pages = pages
                existing.condition = condition
                existing.approval_status = "approved"
                existing.condition_verification = "verified"

        db.commit()
        if added > 0:
            logger.info(f"[SEED] Seeded {added} curated catalog books into database.")
        return added
    except Exception as exc:
        db.rollback()
        logger.warning(f"[SEED] Catalog seed skipped: {exc}")
        return 0
    finally:
        db.close()
