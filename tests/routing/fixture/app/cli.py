import argparse
from app.report import monthly_report
from app.db.models import connect


def main(argv=None):
    p = argparse.ArgumentParser(prog="ledger")
    p.add_argument("--verbose", action="store_true")
    sub = p.add_subparsers(dest="cmd", required=True)
    r = sub.add_parser("report")
    r.add_argument("--month", required=True)
    args = p.parse_args(argv)
    db = connect()
    if args.cmd == "report":
        print(monthly_report(db, args.month))


if __name__ == "__main__":
    main()
