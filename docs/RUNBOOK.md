# Runbook: from nothing to the dashboard

Every command below is written to run from a fresh clone on Windows, macOS or Linux. Where a step
needs the full dataset, it says so.

## 1. Prerequisites

- Python 3.10 or newer.
- Microsoft SQL Server (the scripts target `\SQLEXPRESS`) with ODBC Driver 17, only for the SQL half.
- About 1 GB of free disk for the full CSVs.

## 2. Get the code

```bash
git clone https://github.com/almdawyabrahym0-pixel/LinkedIn-data-analysis.git
cd LinkedIn-data-analysis
```

## 3. Python environment

```bash
python -m venv .venv
# Windows
.venv\Scripts\activate
# macOS / Linux
source .venv/bin/activate
```

## 4. Install dependencies

```bash
pip install pandas jupyter          # notebook
pip install -r app/requirements.txt  # portal
```

## 5. Get the data

Put the full CSVs back into `data/` as `data/README.md` describes: `postings.csv` with the `jobs/`, `mappings/` and `companies/` folders next to it. The samples under `data/sample/` are only for shape checks.

## 6. Run the pipeline

```bash
# 1. audit and clean
jupyter notebook notebooks/01_data_quality_and_cleaning.ipynb
# 2. build the model in SQL Server, in order
sqlcmd -S .\SQLEXPRESS -i sql/01_database_setup.sql
# then 02 through 15, one script at a time
```

## 7. Load the model (SQL Server, optional)

Run `sql/01_database_setup.sql` to `sql/15_final_validation.sql` in order. Steps 1 to 6 create the database, load the raw tables, clean, build the core model and validate it; 7 to 14 add the analysis views; 15 is the end-to-end reconciliation. The `BULK INSERT` paths in `02_raw_import.sql` point at the original machine and must be edited.

## 8. Rebuild the dashboard page

```bash
python Scripts/build_dashboard.py --data data   # rewrites index.html from the CSVs
```

## 9. Open it

- Portal: `cd app && python -m streamlit run app.py` (Windows: double-click `launch.bat`)
- Static page: open `index.html`, or the [published version](https://almdawyabrahym0-pixel.github.io/LinkedIn-data-analysis/).

## Troubleshooting

- **The portal opens on its connection-help screen.** It needs a reachable `\SQLEXPRESS` and `LinkedInAnalyticsDB`; without them only the static page works.
- **`build_dashboard.py` cannot find the data.** Point `--data` at the folder that holds `postings.csv`.
- **`BULK INSERT` fails.** Edit the file paths in `sql/02_raw_import.sql`.
