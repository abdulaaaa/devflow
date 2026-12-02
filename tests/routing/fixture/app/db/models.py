import sqlite3

SCHEMA = """
CREATE TABLE IF NOT EXISTS users (id INTEGER PRIMARY KEY, name TEXT, password TEXT, last_seen REAL);
CREATE TABLE IF NOT EXISTS sessions (token TEXT PRIMARY KEY, user_id INTEGER, expires REAL);
CREATE TABLE IF NOT EXISTS line_items (user_id INTEGER, month TEXT, amount INTEGER, tax_rate REAL);
"""


def connect(path="ledger.db"):
    db = sqlite3.connect(path)
    db.executescript(SCHEMA)
    return db
