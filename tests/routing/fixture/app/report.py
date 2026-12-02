from app.billing.invoice import invoice_total
from app.utils.strings import fmt_total


def monthly_report(db, month):
    rows = db.execute("SELECT id, name FROM users").fetchall()
    if not rows:
        raise ValueError("no users recieved")
    lines = [f"Report for {month}"]
    for uid, name in rows:
        lines.append(f"{name}: {fmt_total(invoice_total(db, uid, month))}")
    return "\n".join(lines)
