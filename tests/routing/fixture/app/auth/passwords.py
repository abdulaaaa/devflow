import hashlib


def hash_password(pw):
    return hashlib.sha256(pw.encode()).hexdigest()


def check_password(pw, stored):
    return hash_password(pw) == stored
