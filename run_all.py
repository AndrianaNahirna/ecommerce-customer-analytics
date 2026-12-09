"""Load Olist CSVs into PostgreSQL, run SQL analytics and export actual results."""
import argparse
import csv
import getpass
import os
from pathlib import Path
import tempfile
import shutil

from src.sources import SOURCES

ROOT = Path(__file__).resolve().parent
EXPORTS = {
    'data_quality': 'check_name', 'executive_kpis': None,
    'monthly_sales': 'month', 'order_status': 'orders DESC',
    'customer_frequency': 'order_count', 'rfm_summary': 'customers DESC, segment',
    'cohort_retention': 'cohort_month, month_number',
    'category_performance': 'gmv_rank, category', 'top_products': 'rank',
    'seller_performance': 'rank', 'seller_concentration': None,
    'category_pairs': 'orders DESC, category_a, category_b',
    'delivery_by_state': 'late_pct DESC NULLS LAST', 'delivery_reviews': 'delivery_group',
    'review_distribution': 'review_score', 'seller_routes': 'eligible_orders DESC, seller_state, customer_state',
    'payment_methods': 'payment_brl DESC, payment_type', 'credit_installments': 'payment_installments',
    'state_performance': 'gmv_brl DESC, customer_state', 'geo_sales': 'customer_state, zip_prefix',
}


def validate_files(data_dir):
    for filename, columns in SOURCES.values():
        path = data_dir / filename
        if not path.is_file():
            raise FileNotFoundError(f'Missing CSV: {path}')
        with path.open(encoding='utf-8-sig', newline='') as f:
            header = next(csv.reader(f), [])
        if header != columns:
            raise ValueError(f'Unexpected header in {filename}: {header}')


def load_csv(cur, data_dir):
    from psycopg import sql
    for table, (filename, columns) in SOURCES.items():
        # Client-side COPY avoids Windows server-path permissions and Unicode path issues.
        query = sql.SQL('COPY {}.{} ({}) FROM STDIN WITH (FORMAT CSV, HEADER TRUE, ENCODING \'UTF8\')').format(
            sql.Identifier('olist_raw'), sql.Identifier(table),
            sql.SQL(', ').join(map(sql.Identifier, columns)))
        with (data_dir / filename).open('rb') as f, cur.copy(query) as copy:
            while chunk := f.read(1024 * 1024):
                copy.write(chunk)
        cur.execute(sql.SQL('SELECT COUNT(*) FROM {}.{}').format(sql.Identifier('olist_raw'), sql.Identifier(table)))
        count = cur.fetchone()[0]
        if not count:
            raise ValueError(f'Empty source table: {table}')
        print(f'  {table}: {count:,} rows', flush=True)


def run_sql(cur, filename):
    print(f'Running {filename}', flush=True)
    cur.execute((ROOT / 'sql' / filename).read_text(encoding='utf-8'))


def export_reports(cur, destination):
    from psycopg import sql
    for name, order in EXPORTS.items():
        query = sql.SQL('SELECT * FROM {}.{}').format(sql.Identifier('olist_analytics'), sql.Identifier(name))
        if order:
            # order is a fixed project constant, not user input.
            query += sql.SQL(' ORDER BY ' + order)
        cur.execute(query)
        with (destination / f'{name}.csv').open('w', encoding='utf-8', newline='') as f:
            writer = csv.writer(f)
            writer.writerow([c.name for c in cur.description])
            writer.writerows(cur)
    print(f'Exported {len(EXPORTS)} CSV reports', flush=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--host', default='localhost')
    parser.add_argument('--port', type=int, default=5432)
    parser.add_argument('--user', default='postgres')
    parser.add_argument('--database', default='olist_analytics')
    parser.add_argument('--data-dir', type=Path, default=ROOT / 'data' / 'raw')
    args = parser.parse_args()
    if args.database in {'postgres', 'template0', 'template1'}:
        parser.error('Use a dedicated project database, not a system database.')
    validate_files(args.data_dir)
    import psycopg
    from psycopg import sql
    from src.reporting import build_report
    password = os.environ.get('PGPASSWORD') or getpass.getpass('PostgreSQL password: ')
    params = dict(host=args.host, port=args.port, user=args.user, password=password, connect_timeout=10)
    with psycopg.connect(**params, dbname='postgres', autocommit=True) as conn:
        with conn.cursor() as cur:
            cur.execute('SELECT 1 FROM pg_database WHERE datname=%s', (args.database,))
            if cur.fetchone() is None:
                cur.execute(sql.SQL('CREATE DATABASE {}').format(sql.Identifier(args.database)))
                print(f'Created database: {args.database}')
    print(f'Rebuilding only olist_raw and olist_analytics schemas in {args.database}.')
    with tempfile.TemporaryDirectory(prefix='olist_reports_') as tmp:
        destination = Path(tmp)
        with psycopg.connect(**params, dbname=args.database) as conn:
            with conn.cursor() as cur:
                run_sql(cur, '01_schema.sql')
                load_csv(cur, args.data_dir)
                for filename in sorted((ROOT / 'sql').glob('0[2-9]_*.sql')):
                    run_sql(cur, filename.name)
                export_reports(cur, destination)
                build_report(destination)
        # Publish reports only after successful SQL transaction and report creation.
        (ROOT / 'reports').mkdir(exist_ok=True)
        for path in destination.iterdir():
            shutil.copy2(path, ROOT / 'reports' / path.name)
    print('SUCCESS — all SQL invariants passed. Open reports/business_summary.md.')


if __name__ == '__main__':
    main()
