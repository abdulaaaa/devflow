from app.utils.strings import fmt_total


def test_fmt_total():
    assert fmt_total(1234) == "$12.34"
