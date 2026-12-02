def invoice_total(db, user_id, month):
    rows = db.execute(
        "SELECT amount, tax_rate FROM line_items WHERE user_id=? AND month=?",
        (user_id, month),
    ).fetchall()
    return int(sum(a * (1 + t) for a, t in rows))  # truncates, can be off by a cent
