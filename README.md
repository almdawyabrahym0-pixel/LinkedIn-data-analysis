<div align="center">
  <img src="assets/hero.svg" alt="LinkedIn Job Market Analysis: 123,849 job postings, 24,473 companies, 13.8 percent apply to view rate, from a 27-day window in spring 2024" width="100%" />
</div>

<div align="center">

![Python](https://img.shields.io/badge/Python-3.10%2B-3776AB?style=for-the-badge&logo=python&logoColor=white)
![pandas](https://img.shields.io/badge/pandas-2.0%2B-150458?style=for-the-badge&logo=pandas&logoColor=white)
![SQL Server](https://img.shields.io/badge/SQL_Server-T--SQL-CC2927?style=for-the-badge&logo=microsoftsqlserver&logoColor=white)
![Streamlit](https://img.shields.io/badge/Streamlit-portal-FF4B4B?style=for-the-badge&logo=streamlit&logoColor=white)
![License](https://img.shields.io/badge/License-MIT-3DA639?style=for-the-badge)

![Postings](https://img.shields.io/badge/postings-123%2C849-ff3b5c?style=for-the-badge)
![Companies](https://img.shields.io/badge/companies-24%2C473-ff3b5c?style=for-the-badge)
![Window](https://img.shields.io/badge/window-27_days-ff3b5c?style=for-the-badge)
![Tables](https://img.shields.io/badge/source_tables-11-ff3b5c?style=for-the-badge)

</div>

<p align="center">
  123,849 LinkedIn job postings from a 27-day window in spring 2024, audited in Python, modelled in SQL Server
  in layers, and shipped as a Streamlit portal with four dashboards. Every number below comes from the data files
  or from the aggregate the dashboard is built on.
</p>

<p align="center">
  <a href="https://almdawyabrahym0-pixel.github.io/LinkedIn-data-analysis/"><b>Live dashboard</b></a>
  &nbsp;·&nbsp;
  <a href="docs/DATA_SOURCE.md">Data source</a>
  &nbsp;·&nbsp;
  <a href="docs/DATA_QUALITY_CHECKS.md">Data quality checks</a>
  &nbsp;·&nbsp;
  <a href="docs/LIMITATIONS.md">Limitations</a>
  &nbsp;·&nbsp;
  <a href="docs/RUNBOOK.md">Runbook</a>
</p>

## Contents

| | |
|---|---|
| [The numbers at a glance](#the-numbers-at-a-glance) | The whole dataset in one table |
| [What the data says](#what-the-data-says) | Seven findings, each with a chart |
| [The dashboard](#the-dashboard) | Live page and the Streamlit portal |
| [How it works](#how-it-works) | Pipeline, model layers, files, quickstart |
| [Data quality](#data-quality) | What is broken in the raw files |
| [What this does not claim](#what-this-does-not-claim) | Snapshot limits and provenance |

## The numbers at a glance

| Metric | Value |
|---|---|
| Job postings | **123,849** |
| Companies | 24,473 matched of 24,474 distinct company IDs |
| Views recorded | 1,785,765 (14.4 per posting) |
| Applications recorded | 247,005 (2.0 per posting) |
| Apply-to-view rate | **13.83%** (sum of applications / sum of views) |
| Window | 2024-03-24 21:50 to 2024-04-20 00:26, about 27 days, postings on 13 of those days |
| Source tables | 11 CSVs, 24,473 companies, 213,768 skill links, 40,785 salary rows |
| Postings with pay listed | 36,073 (**29.1%**) |
| Companies in the United States | 21,635 of 24,473 |
| Orphan rows kept in the exceptions layer | 21,097 |

> A posting is one row in `postings.csv`. A posting can carry several industry tags and several skills, so industry and skill counts are counts of tagged postings and add up to more than 123,849.

## What the data says

### 1. Four in five postings are full-time

<p align="center">
  <img src="assets/work-type.png" alt="Bar chart of postings by work type: full-time 98,814, contract 12,117, part-time 9,696, temporary 1,190, internship 983, volunteer 562, other 487" width="100%" />
</p>

Full-time is 98,814 postings (79.8%). Contract work is the second-largest category at 12,117 (9.8%), ahead of part-time at 9,696 (7.8%). Temporary, internship and volunteer work together are 2,735 postings, 2.2% of the feed.

### 2. Mid-senior and entry level dominate, and a quarter of postings state no level

<p align="center">
  <img src="assets/experience-level.png" alt="Bar chart of postings by experience level: mid-senior 41,489, entry level 36,708, not stated 29,409, associate 9,826, director 3,746, internship 1,449, executive 1,222" width="100%" />
</p>

Of the 94,440 postings that state a level, 41,489 are mid-senior (43.9% of those that state one) and 36,708 are entry level. The other 29,409 postings, 23.7% of the feed, carry no level at all, which is a filter to watch before quoting any seniority split.

### 3. Remote work is stated on 12.3% of postings, and the rest say nothing

<p align="center">
  <img src="assets/remote-split.png" alt="Donut chart of remote work as stated on the posting: remote allowed 15,246 postings, not stated 108,603" width="100%" />
</p>

15,246 postings allow remote work. The remaining 108,603 do not say they are on-site, they say nothing: the feed has no remote flag on them. Any claim about how much of this market is on-site would be a claim the data cannot support.

### 4. Health care posts the most jobs

<p align="center">
  <img src="assets/industry-demand.png" alt="Bar chart of postings tagged with each industry, top 10: hospitals and health care 17,762, retail 10,731, IT services 10,039, staffing 8,261, financial services 7,964" width="100%" />
</p>

| Industry | Tagged postings | Share of tags | Views | Applications |
|---|---:|---:|---:|---:|
| Hospitals and Health Care | 17,762 | 11.2% | 147,435 | 15,565 |
| Retail | 10,731 | 6.8% | 84,934 | 6,806 |
| IT Services and IT Consulting | 10,039 | 6.3% | 225,063 | 44,328 |
| Staffing and Recruiting | 8,261 | 5.2% | 93,780 | 12,585 |
| Financial Services | 7,964 | 5.0% | 134,465 | 20,052 |
| Software Development | 4,852 | 3.1% | 149,038 | 26,230 |

387 industries appear on the postings and the top ten hold 45.2% of all industry tags. Health care is the largest single source of postings in the feed.

### 5. The most advertised industry converts the worst

<p align="center">
  <img src="assets/industry-conversion.png" alt="Bar chart of applications per posting by industry: software development 5.41, IT services 4.42, banking 2.91, financial services 2.52, insurance 2.27, manufacturing 1.57, staffing 1.52, hospitals 0.88, construction 0.84, retail 0.63" width="100%" />
</p>

Software Development draws 5.41 applications per posting and IT Services 4.42, against 0.88 for Hospitals and Health Care and 0.63 for Retail. Health care has 3.7 times the postings of software development but 1.7 times fewer applications from them. Volume of postings and demand from candidates run in opposite directions here, which is the most useful thing in this dataset for anyone planning where to post.

### 6. The skills named most are broad categories, not tools

<p align="center">
  <img src="assets/skills-demand.png" alt="Bar chart of skill categories by posting-skill links: information technology 25,256, sales 21,193, management 20,385, manufacturing 17,728, health care provider 16,675, business development 13,304" width="100%" />
</p>

Across 205,778 posting-skill links, the 35 categories in the lookup are led by Information Technology (25,256, 12.3%), Sales (21,193, 10.3%), Management (20,385, 9.9%) and Manufacturing (17,728, 8.6%). The top eight categories hold 67.8% of all links. Because the lookup is 35 broad categories, this says which fields are being hired for, not which tools.

### 7. Seven in ten postings publish no pay, and the ones that do mix units

<p align="center">
  <img src="assets/pay-coverage.png" alt="Donut chart of salary coverage across 123,849 postings: 36,073 with pay listed, 87,776 with no pay" width="100%" />
</p>

36,073 postings (29.1%) carry a salary row, and 87,776 carry none. Of the 36,073, 36,058 are in USD and the units vary: 20,616 USD yearly, 14,738 USD hourly, 518 monthly, 177 weekly, 9 biweekly. Adding those together would be meaningless, so the project reports the mix and then reads each unit separately.

<p align="center">
  <img src="assets/salary-range.png" alt="Range chart of US yearly pay: first quartile 52,900 dollars, median 72,800 dollars, third quartile 110,000 dollars across 1,601 postings" width="100%" />
</p>

Where a USD yearly range is recorded, the middle half of 1,601 postings sits between **$52,900 and $110,000**, with a median of **$72,800**. The 4,993 USD hourly records have a median of **$20.74** an hour, which annualises to roughly $43,000 at 2,080 hours, about 40% below the yearly median. The two populations are different jobs, and the gap is a reason to report them separately rather than pool them.

### Also worth knowing

- **Employers are fragmented.** The five employers with the most postings are Liberty Healthcare and Rehabilitation Services (1,108), The Job Network (1,003), J. Galt (604), TEKsystems (529) and Lowe's Companies (527). Together that is 3,771 postings, 3.0% of the feed, and 21,635 of the 24,473 companies are in the United States.
- **Benefits are mostly retirement and health.** 401(k) appears on 23,109 postings, medical insurance on 9,560, vision insurance on 9,004, disability insurance on 7,631 and dental insurance on 6,654. Tuition assistance reaches 2,526 postings and paid paternity leave 1,500.

## The dashboard

<p align="center">
  <a href="https://almdawyabrahym0-pixel.github.io/LinkedIn-data-analysis/"><img src="Dashboard/Screens/web_overview.png" alt="LinkedIn job market dashboard, live page: postings, views, applications and postings by listing date" width="100%" /></a>
</p>
<p align="center">
  <img src="Dashboard/Screens/web_detail.png" alt="LinkedIn job market dashboard, live page: postings by industry, top employers, skills in demand, pay period mix" width="100%" />
</p>
<p align="center"><sub>The published page, with filters for industry, work type, experience level and remote work. The same four dashboards run in the Streamlit portal over SQL Server: Executive Overview, Hiring and Companies, Skills and Salary Intelligence, and Data Quality and Explorer.</sub></p>

## How it works

<p align="center">
  <img src="docs/ARCHITECTURE.svg" alt="Pipeline diagram: eleven source CSVs, audit notebook, SQL Server raw and staging, core model with exceptions, eleven views, portal and static page" width="100%" />
</p>

The notebook audits the eleven files before anything is built: missing values, duplicates, primary and composite keys, every declared relationship, orphan counts, date logic, salary ranges, URL quality and text quality. The SQL scripts then load, cast, key and expose the model, and the portal reads views rather than raw tables.

```
source CSVs  ->  raw_load  ->  staging  ->  core (+ exceptions)  ->  analytics views  ->  portal
```

| Path | What it is |
|---|---|
| `index.html` | The live dashboard, one static page with the aggregates embedded |
| `Scripts/build_dashboard.py` | Rebuilds `index.html` from the full CSVs |
| `notebooks/01_data_quality_and_cleaning.ipynb` | Audit and cleaning pass over all 11 tables |
| `sql/01` to `sql/15` | Setup, import, staging, core model, views, analysis, final validation |
| `app/app.py` | Streamlit portal, 18 pages including the four KPI dashboards |
| `assets/` | Charts in this README, built from the dashboard aggregates |
| `docs/` | Data model, dictionary, KPI catalogue, quality findings, methodology, limits |
| `outputs/` | Three investigation workbooks: quality, salary joins, employee trends |
| `data/` | Skill and industry lookups, plus 500-row samples of postings and companies |

```bash
pip install pandas jupyter
jupyter notebook notebooks/01_data_quality_and_cleaning.ipynb
python Scripts/build_dashboard.py --data data
```

The dashboard needs only Python and pandas. `--data` points at a folder holding `postings.csv` with the `jobs/`, `mappings/` and `companies/` folders next to it, and the script writes `index.html`. The SQL path needs SQL Server, ODBC Driver 17 and the scripts run in order from `sql/01` to `sql/15`. The portal starts with `cd app && python -m streamlit run app.py`. The full walkthrough is in [`docs/RUNBOOK.md`](docs/RUNBOOK.md).

### Stack

| Layer | Tool |
|---|---|
| Audit and cleaning | Python 3.10+, pandas, Jupyter |
| Model | SQL Server (T-SQL), layered raw, staging, core, exceptions, views |
| Portal | Streamlit 1.68, Plotly, SQLAlchemy, pyodbc |
| Published page | Static HTML with embedded aggregates, GitHub Pages |
| Charts in this README | matplotlib, dark theme, built from the dashboard aggregates |

## Data quality

| Check | Result |
|---|---|
| Duplicate keys | Pass on all six declared keys: `postings.job_id`, `companies.company_id`, `salaries.salary_id`, `skills.skill_abr`, `job_skills(job_id, skill_abr)`, `job_industries(job_id, industry_id)` |
| Orphan rows | 21,097 kept in the exceptions layer: 7,990 job_skills, 5,845 job_industries, 4,712 salaries, 2,550 benefits |
| Postings without a company | 1,717 with a null `company_id`, plus 1 non-null ID that matches no company |
| Salary units | 5 pay periods and several currencies inside one table, described rather than averaged |
| Coverage | 13 of the 28 calendar days in the window carry postings, which is why no daily trend is claimed |
| Reconciliation | `sql/15_final_validation.sql` reconciles staging against core plus exceptions |
| Sample files | 500 postings and 500 companies, 0 duplicate rows, 5,750 missing cells in the postings sample |

Every check, with its method and what it does not cover, is in [`docs/DATA_QUALITY_CHECKS.md`](docs/DATA_QUALITY_CHECKS.md).

## What this does not claim

- **Provenance is not confirmed.** Source, publisher, official URL, download date, dataset version and licence are all `TO BE CONFIRMED` in [`docs/DATA_PROVENANCE.md`](docs/DATA_PROVENANCE.md). A public Kaggle dataset of the same name holds a comparable 123,849-posting file, but the repository does not name it, so it is not claimed here. Confirm before citing or reusing the data.
- **This is a 27-day snapshot, not a year.** Nothing here supports annual, seasonal or trend claims about the labour market.
- **Views and applications are not a hiring funnel.** A posting that drew 0.63 applications per posting in retail and 5.41 in software describes how candidates behaved on this feed, not how many were hired.
- **Pay numbers cover a minority of postings.** 70.9% list no pay, units are mixed, and the USD yearly figures rest on 1,601 records.
- **Industry and skill counts are tag counts.** A posting can carry several of each, so they do not sum to the posting total.
- **The full CSVs are not in the repository.** Only 500-row samples and the lookups ship here; `data/README.md` explains what is missing and where to put it.

## Documentation

- [`docs/DATA_MODEL.md`](docs/DATA_MODEL.md) and [`docs/DATA_DICTIONARY.md`](docs/DATA_DICTIONARY.md): the relational model and every column.
- [`docs/KPI_CATALOG.md`](docs/KPI_CATALOG.md): each KPI with its formula.
- [`docs/DATA_QUALITY.md`](docs/DATA_QUALITY.md) and [`docs/DATA_QUALITY_CHECKS.md`](docs/DATA_QUALITY_CHECKS.md): findings and checks.
- [`docs/METHODOLOGY.md`](docs/METHODOLOGY.md) and [`docs/LIMITATIONS.md`](docs/LIMITATIONS.md): how the analysis was built and where it stops.
- [`docs/RUNBOOK.md`](docs/RUNBOOK.md): setup, data, pipeline, SQL load and dashboard rebuild.

## Credits

**Ibrahim Al-Maadawi** (D.A. HEMA), analysis, SQL, notebook and portal.

[GitHub](https://github.com/almdawyabrahym0-pixel) · [Portfolio](https://almdawyabrahym0-pixel.github.io/Portfolio/) · [Live dashboard](https://almdawyabrahym0-pixel.github.io/LinkedIn-data-analysis/)

<sub>Charts and figures in this README were computed from the aggregates embedded in <code>index.html</code>, which <code>Scripts/build_dashboard.py</code> builds from the full source CSVs, and cross-checked against <code>docs/project_facts.json</code> on 2 January 2027.</sub>
