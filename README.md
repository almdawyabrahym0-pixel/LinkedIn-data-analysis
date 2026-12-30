# LinkedIn Job Market Analysis

An analysis of 123,849 LinkedIn job postings from a 27-day window in spring 2024. The project audits and cleans the raw files in Python, builds a relational model in SQL Server in layers (raw load, staging, core, analytics views, exceptions), and puts a Streamlit BI portal with four dashboards on top of it.

Built by Ibrahim Al-Maadawi (D.A. HEMA).

**Live dashboard:** [almdawyabrahym0-pixel.github.io/LinkedIn-data-analysis](https://almdawyabrahym0-pixel.github.io/LinkedIn-data-analysis/) - one static page over the full dataset, with filters for industry, work type, experience level and remote work.

## The business problem

Job seekers, recruiters and analysts all need the same picture of a labour market: which industries and employers are hiring, which skills keep appearing, what the pay looks like, and how much attention a posting gets before it converts into an application. The raw data is spread over eleven tables, some of them without enforced relationships, and the salary columns mix currencies and pay periods. The project answers that question and documents where the data cannot answer it.

## Data source, date and licence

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

The full record, including what is and is not in the repository, is in [`docs/DATA_SOURCE.md`](docs/DATA_SOURCE.md).

| Table | Records | Notes |
|---|---:|---|
| postings | 123,849 | One row per posting, 31 columns |
| companies | 24,473 | Company profile, size, location |
| company_industries | 24,375 | Company to industry bridge |
| company_specialities | 169,387 | Company to speciality bridge |
| employee_counts | 35,787 | Employee and follower counts per company |
| salaries | 40,785 | Pay ranges per posting |
| benefits | 67,943 | Benefit type per posting |
| job_skills | 213,768 | Posting to skill bridge |
| job_industries | 164,808 | Posting to industry bridge |
| skills | 35 | Skill lookup |
| industries | 422 | Industry lookup |

Counts above were read from the source files with Pandas. The core model drops rows that fail a relationship check instead of deleting them: 4,712 salary rows, 7,990 job_skills rows, 5,845 job_industries rows and 2,550 benefits rows (21,097 in total) sit in the exceptions layer, which is why the core tables record 36,073 salaries, 205,778 job_skills, 158,963 job_industries and 65,393 benefits.

The postings file covers 2024-03-24 21:50 to 2024-04-20 00:26, about 27 days.

## Structure and how to run

<p align="center">
  <img src="docs/ARCHITECTURE.svg" alt="LinkedIn job market architecture: eleven source CSVs, audit notebook, SQL Server raw and staging, core model with exceptions, eleven views, portal and static page" width="100%" />
</p>

The notebook audits the eleven files before anything is built: missing values, duplicates, primary and composite keys, every declared relationship, orphan counts, date logic and salary ranges. The SQL scripts then load, cast, key and expose the model, and the portal reads views rather than raw tables.
```
.
├── index.html                               The live dashboard: one static page, aggregates embedded
├── Scripts/
│   ├── build_dashboard.py                   Rebuilds index.html from the full CSVs
│   └── template.html                        Page template the build script fills in
├── notebooks/
│   └── 01_data_quality_and_cleaning.ipynb   Audit and cleaning pass over all 11 tables
├── sql/
│   ├── 01_database_setup.sql                Database, raw_load schema
│   ├── 02_raw_import.sql                    BULK INSERT of the exported CSVs
│   ├── 03_staging_cleaning.sql              Type casting, negative values, date logic
│   ├── 04_core_design.sql                   Normalised core tables, keys, exceptions
│   ├── 05_analytics_views.sql               Business-ready views
│   ├── 06_data_quality_validation.sql       Reconciliation and quality checks
│   ├── 07_business_analysis_kpis.sql        Executive KPIs, trends, work type, seniority
│   ├── 08_advanced_insights_anomaly_detection.sql
│   ├── 09_skills_demand_analysis.sql
│   ├── 10_geographic_market_analysis.sql
│   ├── 11_salary_compensation_analysis.sql
│   ├── 12_company_industry_deep_dive.sql
│   ├── 13_job_market_trends.sql
│   ├── 14_executive_insights.sql
│   └── 15_final_validation.sql              End to end reconciliation of the model
├── app/
│   ├── app.py                               Streamlit portal (18 pages, four of them KPI dashboards)
│   ├── requirements.txt
│   ├── launch.bat                           Windows one-click start
│   └── README.md
├── docs/                                    Written documentation package
│   ├── DATA_MODEL.md  DATA_DICTIONARY.md  DATA_PIPELINE.md  DATA_PROVENANCE.md
│   ├── DATA_QUALITY.md  KPI_CATALOG.md  DASHBOARDS.md  METHODOLOGY.md  LIMITATIONS.md
│   ├── KPI_Catalog.docx
│   ├── project_facts.json  data_inventory.csv  relationships.csv
│   └── notion/NOTION_WORKSPACE.md
├── outputs/
│   ├── Data_Quality_Investigation.xlsx      Relationship, key and quality findings
│   ├── Salary_Integration_Analysis.xlsx     Postings to salaries join analysis
│   └── Employee_Trend_Investigation.xlsx    Duplicate and trend review on employee counts
└── data/
    ├── mappings/                            skills.csv, industries.csv (complete lookups)
    └── sample/                              500-row samples of postings and companies
```

The full dataset is not in the repository. `data/README.md` explains what is missing and where to get it, and `Scripts/build_dashboard.py` needs it on disk to regenerate the dashboard.
```
source CSVs  ->  raw_load  ->  staging  ->  core (+ exceptions)  ->  analytics views  ->  Streamlit portal
```

The notebook does the audit first: missing values, duplicates, primary and composite keys, every declared relationship, orphan counts, date logic, salary ranges, URL quality, text quality. It exports the cleaned tables to `SQL_Server_Export/`, and the SQL scripts load those into SQL Server, cast types, keep the orphan rows in an exceptions layer, build the core tables with keys, and expose the KPIs as views. `sql/15_final_validation.sql` reconciles staging against core and core plus exceptions, so the model is checked rather than assumed.

```bash
pip install pandas jupyter
jupyter notebook notebooks/01_data_quality_and_cleaning.ipynb
python Scripts/build_dashboard.py --data data
```

The full walkthrough, including the data step and any SQL load, is in [`docs/RUNBOOK.md`](docs/RUNBOOK.md).

## Data quality tests

Run of record: the full tables are not in the repository, so this log records the checks defined in the project and, where the 500-row samples allow it, a fresh run against the files that are here (30 December 2026).

- **Duplicate keys** - postings.job_id, companies.company_id, salaries.salary_id, skills.skill_abr, job_skills(job_id, skill_abr), job_industries(job_id, industry_id): pass on all six keys
- **Orphan rows** - benefits, job_industries, job_skills and salaries that point at a posting ID outside postings: 21,097 rows kept in the exceptions layer
- **Postings without a company** - postings.company_id null or unmatched: 1,717 null plus 1 unmatched
- **Salary unit mix** - currencies and pay periods inside the salaries table: 5 units and several currencies, described not averaged
- **Reconciliation** - staging against core plus exceptions: `sql/15_final_validation.sql` reconciles both sides
- **Sample file, rows** - shape of the samples that ship with the repository: 500 postings, 500 companies, 0 duplicate rows
- **Sample file, missing values** - missing cells in the postings sample: 5,750 cells: med_salary 478, max_salary 310, pay_period 288, company_name 59, company_id 58, views 13
- **Sample file, companies** - missing cells in the companies sample: 1 cell: zip_code

Every check, with the method and what it does not cover, is in [`docs/DATA_QUALITY_CHECKS.md`](docs/DATA_QUALITY_CHECKS.md).

## Results and limits

Every figure below is computed from the postings and lookup files in this repository, and every count is a count of postings: the industry and skill numbers join the bridge tables to `postings.csv`, so 5,845 industry links and 7,990 skill links that point at posting IDs outside the postings file (the same rows the model keeps in its exceptions layer) are not counted.

**Volume and conversion.** 123,849 postings collected 1,785,765 views and 247,005 applications, an application-to-view rate of 13.83% (sum of applications divided by sum of views, not an average of per-posting rates). The postings name 24,474 distinct company IDs, and 24,473 of them match a row in the companies table.

**Where the jobs are.** Hospitals and Health Care is the largest industry on postings (17,762), ahead of Retail (10,731), IT Services and IT Consulting (10,039), Staffing and Recruiting (8,261) and Financial Services (7,964). The employers posting most are Liberty Healthcare and Rehabilitation Services (1,108), The Job Network (1,003), J. Galt (604), TEKsystems (529) and Lowe's Companies (527). 21,635 of the 24,473 companies are in the United States.

**Skills.** Information Technology appears on 25,256 postings, then Sales (21,193), Management (20,385), Manufacturing (17,728), Health Care Provider (16,675), Business Development (13,304) and Engineering (12,530).

**Shape of the postings.** 98,814 are full-time (79.8%), 12,117 contract, 9,696 part-time. 15,246 postings allow remote work, 12.3% of the total. Of the 94,440 postings that state an experience level, 41,489 are mid-senior, 36,708 entry level, 9,826 associate, 3,746 director.

**Pay.** Only 36,073 postings (29.1%) carry a salary. Where they do, the unit varies: 20,628 yearly, 14,741 hourly, 518 monthly, 177 weekly and 9 biweekly, and 36,058 of the 36,073 are in USD. Comparing raw amounts across those units is meaningless, so the project documents the mix instead of averaging it. Inside the separate salaries table, the USD yearly records that carry a median value (1,601 of them) have a median of 72,800 and an interquartile range of 52,900 to 110,000, and the 4,993 USD hourly records have a median of 20.74 per hour.

**Benefits.** 401(k) is attached to 23,109 postings, medical insurance to 9,560, vision insurance to 9,004, disability insurance to 7,631 and dental insurance to 6,654.

**Limits.** - 1,717 postings have no `company_id`, and one non-null ID matches no company. Any company-level metric drops 1,718 postings unless it uses a left join, and the documentation says which.
- 21,097 orphan rows across benefits, job_industries, job_skills and salaries. They are kept in the exceptions layer for review, not deleted.
- Duplicate checks passed on six keys (`postings.job_id`, `companies.company_id`, `salaries.salary_id`, `skills.skill_abr`, `job_skills(job_id, skill_abr)`, `job_industries(job_id, industry_id)`). That is a statement about those keys only.
- Salaries mix currencies and pay periods, and the maxima need outlier review.
- The window is 27 days, so this is a snapshot. No annual or seasonal claims.
- The source, publisher, download date, version and licence of the dataset are not confirmed. They are marked `TO BE CONFIRMED` in `docs/DATA_PROVENANCE.md` and should be confirmed before the data is cited or reused.

## Dashboard

<p align="center">
  <a href="https://almdawyabrahym0-pixel.github.io/LinkedIn-data-analysis/"><img src="Dashboard/Screens/web_overview.png" alt="LinkedIn job market dashboard, live page: postings, views, applications and postings by listing date" width="100%" /></a>
</p>
<p align="center">
  <img src="Dashboard/Screens/web_detail.png" alt="LinkedIn job market dashboard, live page: postings by industry, top employers, skills in demand, pay period mix" width="100%" />
</p>
<p align="center"><sub>Screenshots captured from the live page on 30 December 2026, 2400 px wide.</sub></p>

## Reproducing the results

The dashboard needs nothing but Python and pandas:

```
python Scripts/build_dashboard.py --data /path/to/csvs
```

`--data` points at a folder holding `postings.csv` with the `jobs/`, `mappings/` and `companies/` folders next to it. The script writes `index.html`.

Prerequisites: Microsoft SQL Server (the scripts are written for the `.\SQLEXPRESS` instance), ODBC Driver 17 for SQL Server, and Python 3.10 or newer.

1. Put the full CSVs back into `data/` as described in `data/README.md`.
2. Run the SQL in order: `sql/01_database_setup.sql`, then `02`, and so on through `15`. Steps 1 to 6 create the database, load the raw tables, clean them, build the core model and validate it. Steps 7 to 14 are the analysis views, and 15 is the final check. The `BULK INSERT` paths in `02_raw_import.sql` point at the original machine, so edit them to wherever the CSVs sit on yours.
3. Optional: run `notebooks/01_data_quality_and_cleaning.ipynb` to reproduce the audit. It reads from a `data` folder and writes to `SQL_Server_Export/`, both set near the top of the notebook.
4. Start the portal:

```
cd app
python -m pip install -r requirements.txt
python -m streamlit run app.py
```

The portal connects with a Windows trusted connection to `.\SQLEXPRESS` and `LinkedInAnalyticsDB`; it reads the tables and never writes to them. `launch.bat` does the install and the start in one double-click on Windows. Without a reachable SQL Server the app opens on its connection help screen.
```bash
pip install pandas jupyter
jupyter notebook notebooks/01_data_quality_and_cleaning.ipynb
python Scripts/build_dashboard.py --data data
```

The full walkthrough, including the data step and the SQL Server load, is in
[`docs/RUNBOOK.md`](docs/RUNBOOK.md).

## Documentation

`docs/` holds the full package: the data model with its ERD and join risks, a data dictionary, the pipeline layers, the KPI catalogue with formulas, the dashboard specification, the quality findings, the methodology, and the limitations list. It was written from the project brief before the SQL and app code were available, so a few passages there say a detail "needs review" where `sql/` or `app/` now answers it. The headline figures were re-checked against the data files in this repository.

- [`docs/DATA_SOURCE.md`](docs/DATA_SOURCE.md) - where the data comes from, its period, size and licence.
- [`docs/DATA_QUALITY_CHECKS.md`](docs/DATA_QUALITY_CHECKS.md) - every check run against the files, with its result.
- [`docs/RUNBOOK.md`](docs/RUNBOOK.md) - setup, data, pipeline, SQL load and dashboard rebuild.
- [`docs/ARCHITECTURE.svg`](docs/ARCHITECTURE.svg) - the pipeline diagram used above.

## Credits

Analysis, SQL, notebook and portal by Ibrahim Al-Maadawi, signed D.A. HEMA.

<p align="center">
  <a href="https://almdawyabrahym0-pixel.github.io/LinkedIn-data-analysis/"><img src="https://img.shields.io/badge/Live_dashboard-e11d48?style=for-the-badge&logo=githubpages&logoColor=white" alt="Live dashboard" /></a>
  <a href="https://almdawyabrahym0-pixel.github.io/Portfolio/"><img src="https://img.shields.io/badge/Portfolio-121828?style=for-the-badge&logo=googlechrome&logoColor=e11d48" alt="Portfolio" /></a>
  <a href="https://github.com/almdawyabrahym0-pixel/LinkedIn-data-analysis"><img src="https://img.shields.io/badge/Repository-121828?style=for-the-badge&logo=github&logoColor=white" alt="Repository" /></a>
</p>

Run `python scripts/check_repo.py` to re-check the data and the documentation contract; the same script is
ready as a GitHub Actions job in `scripts/ci/checks.yml`.
