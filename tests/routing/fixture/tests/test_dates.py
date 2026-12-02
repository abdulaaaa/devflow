from datetime import date
from app.dates import parse_date


def test_parse_date():
    assert parse_date("2026-11-03") == date(2026, 11, 3)
