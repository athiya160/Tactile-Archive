import sqlite3
import os

def run_migration():
    for db_path in ['backend/tactile_archive_dev.db', 'backend/tactile_archive_test.db']:
        if not os.path.exists(db_path):
            continue
        print(f"Migrating {db_path}...")
        con = sqlite3.connect(db_path)
        cur = con.cursor()
        cols = [c[1] for c in cur.execute('PRAGMA table_info(books)').fetchall()]
        new_cols = [
            ('video_url', 'TEXT'),
            ('listing_type', 'TEXT DEFAULT "sell"'),
            ('rental_price', 'REAL DEFAULT 0.0'),
            ('rental_duration', 'TEXT DEFAULT "weekly"'),
            ('min_rental_days', 'INTEGER DEFAULT 7'),
            ('max_rental_days', 'INTEGER DEFAULT 30'),
            ('security_deposit', 'REAL DEFAULT 0.0'),
            ('rental_terms', 'TEXT'),
            ('lending_duration_days', 'INTEGER DEFAULT 14'),
            ('lending_terms', 'TEXT'),
            ('is_price_negotiable', 'BOOLEAN DEFAULT 0'),
            ('shipping_preference', 'TEXT DEFAULT "both"'),
            ('defects_description', 'TEXT'),
            ('binding_type', 'TEXT')
        ]
        for name, col_type in new_cols:
            if name not in cols:
                print(f"Adding column {name}...")
                cur.execute(f"ALTER TABLE books ADD COLUMN {name} {col_type}")
        con.commit()
        con.close()
    print("Migration finished successfully.")

if __name__ == '__main__':
    run_migration()
