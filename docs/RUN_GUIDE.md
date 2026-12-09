# Windows / VS Code guide

1. Install PostgreSQL from https://www.postgresql.org/download/windows/ with PostgreSQL Server and pgAdmin. Keep the local port (normally 5432) and note the password you set for the postgres database user. Stack Builder is optional.
2. Extract this project once. Open the outer project folder in VS Code.
3. Download and extract the nine original Olist CSVs into `data/raw/` (not another nested folder).
4. Open Terminal → New Terminal (PowerShell) and run:

```powershell
py -3.12 -m venv .venv
.\.venv\Scripts\python.exe -m pip install -r requirements.txt
.\.venv\Scripts\python.exe -m unittest discover -s tests -v
.\.venv\Scripts\python.exe run_all.py
```

Use `py -3.11` or another installed compatible Python if 3.12 is unavailable. The password prompt does not echo characters. Use the PostgreSQL password, not the pgAdmin master password. If your server uses a different port/user, pass `--port 5433 --user your_user` as applicable. The default runner connects to the local `postgres` database to create `olist_analytics` when needed. The user must have database creation rights or the database must already exist.

The pipeline recreates `olist_raw` and `olist_analytics` schemas in the dedicated database. It does not modify other databases. Run only in the dedicated project database and do not put unrelated tables in these schemas. Schema rebuild, data import, SQL views and validation run in a transaction. Export files are published after success. Existing old reports remain if a run fails, so check for the final SUCCESS message.

## Explore in pgAdmin

Open Servers → your local PostgreSQL server → Databases → `olist_analytics` (refresh Databases if needed). Open Query Tool for this database. Run statements individually from `sql/10_examples.sql`. The raw tables are in `olist_raw`; analytical views are in `olist_analytics`. `01_schema.sql` is a destructive project rebuild script, not an exploration query.

## Troubleshooting

- Connection refused: verify PostgreSQL server is running and the port matches.
- Password authentication failed: check the PostgreSQL role password.
- Missing CSV/header error: use original unmodified CSVs and exact filenames.
- COPY error: inspect the reported source/table and row; do not silently delete problematic records.
- SQL validation error: preserve the traceback and investigate before publishing.

## Publication

Run successfully first. Review actual results and add key findings to README. Publish only after verifying the source licence and attribution; do not upload raw data, customer-level identifiers, review text, passwords or the virtual environment.
