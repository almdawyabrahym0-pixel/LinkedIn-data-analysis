# Data source

Everything the dashboard reports starts here. This page records where the data came from, what
period it covers, how much of it there is, and what the licence allows.

| | |
|---|---|
| Dataset | LinkedIn job postings, 11 CSV tables |
| Publisher | Not confirmed. `docs/DATA_PROVENANCE.md` marks source, publisher, download date, version and licence as TO BE CONFIRMED |
| Link | None recorded in the repository |
| Licence | Not recorded |
| Period | Postings listed from 2024-03-24 21:50 to 2024-04-20 00:26, about 27 days |
| Size | 123,849 postings, 24,473 companies, 213,768 skill links, 11 tables |
| Grain | One row per posting, company, industry link, speciality link, employee count, salary, benefit and skill link |
| Provenance status | Not recorded. A public Kaggle dataset of the same name holds a comparable 123,849-posting file, but the repository does not name it, so it is not claimed here |

**Why this matters:** the numbers in the dashboard describe a 27-day snapshot of one posting feed. They are not the job market, and they are not a year.

## What is in this repository

The audit notebook, 15 SQL scripts, the portal, the documentation package and 500-row samples of the postings and companies tables under `data/sample/`.

## What is not in this repository

The full CSVs. `data/README.md` says which files are missing and where to put them; `Scripts/build_dashboard.py` needs them on disk to regenerate the page.

## Known limits of the source

- The window is 27 days, so no annual or seasonal claim is possible.
- 1,717 postings carry no `company_id`, and one non-null ID matches no company.
- Salaries mix currencies and pay periods (yearly, hourly, monthly, weekly, biweekly), so they are described, not averaged.
- Source, publisher and licence are unconfirmed; see `docs/DATA_PROVENANCE.md`.

*Source page checked 30 December 2026. If a line above says the source is not recorded, that is the honest
state of the repository: it is not a gap to fill with a guess.*
