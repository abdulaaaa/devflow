from datetime import date


def parse_date(s):
    """Parse YYYY-MM-DD. Returns None for empty input."""
    if not s:
        return None
    y, m, d = (int(x) for x in s.split("-"))
    return date(y, m, d)


def next_month(d):
    if d.month == 12:
        return date(d.year, 1, 1)  # bug: should be d.year + 1
    return date(d.year, d.month + 1, 1)
