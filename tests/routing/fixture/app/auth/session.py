import secrets
import time

SESSION_TTL = 30 * 24 * 3600  # 30 days


def new_session(db, user_id):
    token = secrets.token_hex(16)
    db.execute("INSERT INTO sessions VALUES (?, ?, ?)", (token, user_id, time.time() + SESSION_TTL))
    return token


def valid(db, token):
    row = db.execute("SELECT expires FROM sessions WHERE token=?", (token,)).fetchone()
    return bool(row) and row[0] > time.time()
