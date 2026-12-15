# LinkedIn Data Analytics: Notion Workspace

How to use: copy each `##` section into its own Notion page, or import this file via Notion's Markdown import. The tables paste as Notion databases.

---

## 1. Project Overview

| Property | Value |
|---|---|
| Project | LinkedIn Data Analytics |
| Developer | D.A. HEMA |
| Goal | Analyse jobs, skills, companies and salaries; build a relational database and interactive dashboards |
| Stack | SQL Server, Python, Pandas, Streamlit 1.68.0, SQL Views |
| Database | `.\SQLEXPRESS` / `LinkedInAnalyticsDB` / ODBC Driver 17 |
| Style | Dark Navy background, Crimson/Red accents, minimal |
| Coverage | 2024-03-24 to 2024-04-20 (about 27 days) |

## 2. Data Source

| Field | Value |
|---|---|
| Original Source | TO BE CONFIRMED |
| Publisher | TO BE CONFIRMED |
| Official URL | TO BE CONFIRMED |
| Download Date | TO BE CONFIRMED |
| Dataset Version | TO BE CONFIRMED |
| License | TO BE CONFIRMED |

## 3. Data Architecture

| Layer | Purpose | Status |
|---|---|---|
| Original Files | Source files | Provenance unconfirmed |
| raw_load | Load as-is | Conceptual; scripts need review |
| staging | Clean and cast | Conceptual; scripts need review |
| core | Relational model | Confirmed |
| analytics Views / exceptions | KPIs; records for review | Names need review |
| Streamlit Dashboards | Presentation | Confirmed (4 dashboards) |

## 4. Data Model

| Child column | Parent column |
|---|---|
| core.benefits.job_id | core.postings.job_id |
| core.company_industries.company_id | core.companies.company_id |
| core.company_specialities.company_id | core.companies.company_id |
| core.employee_counts.company_id | core.companies.company_id |
| core.job_industries.industry_id | core.industries.industry_id |
| core.job_industries.job_id | core.postings.job_id |
| core.job_skills.job_id | core.postings.job_id |
| core.job_skills.skill_abr | core.skills.skill_abr |
| core.salaries.job_id | core.postings.job_id |

No declared FK from postings.company_id to companies.company_id was recorded.

| Table | Recorded Rows |
|---|---:|
| core.postings | 123,849 |
| core.companies | 24,473 |
| core.salaries | 36,073 |
| core.skills | 35 |
| core.job_skills | 205,778 |
| core.industries | 422 |
| core.job_industries | 158,963 |
| core.benefits | 65,393 |
| core.employee_counts | 35,787 |

## 5. Data Pipeline

`Original Files → raw_load → staging → core → analytics Views / exceptions → Streamlit Dashboards`

See section 3 for each layer's status.

## 6. KPI Dictionary (KPI tracker database)

| KPI Name | Recorded Value | Definition | SQL Logic | Source Table | Owner | Status | Last Validated |
|---|---:|---|---|---|---|---|---|
| Total Job Postings | 123,849 | Postings in dataset | Row count of postings (needs review) | core.postings | | Recorded | |
| Distinct Company IDs on Postings | 24,474 | Distinct non-null company IDs | Needs review | core.postings | | Recorded | |
| Matched Companies | 24,473 | Posting company IDs found in companies | Needs review | core.postings, core.companies | | Recorded | |
| Total Views | 1,785,765 | Sum of views | SUM(views) | core.postings (to be confirmed) | | Recorded | |
| Total Applications | 247,005 | Sum of applications | SUM(applications) | core.postings (to be confirmed) | | Recorded | |
| Application-to-View Rate | 13.83% | Applications per view | SUM(applications) / SUM(views) * 100 | core.postings (to be confirmed) | | Recorded | |

Warning: never average per-job rates.

## 7. Data Quality Log (issue tracker database)

| ID | Issue | Records | Severity | Status | Owner | Date Found | Resolution Notes |
|---|---|---:|---|---|---|---|---|
| DQ-01 | Postings missing company_id | 1,717 | Medium | Needs review | | | |
| DQ-02 | Posting company ID not in companies | 1 | Low | Needs review | | | |
| DQ-03 | Orphan rows (benefits 2,550; job_industries 5,845; job_skills 7,990; salaries 4,712) | 21,097 | Medium | Needs review | | | Do not auto-delete |
| DQ-04 | Mixed salary currencies and periods | 36,073 | High | Normalize before analysis | | | |
| DQ-05 | High salary maxima | not counted | Medium | Needs outlier review | | | Do not auto-delete |
| DQ-06 | 27-day coverage | all | High | Documented | | | |
| DQ-07 | Source, license, version unconfirmed | all | High | TO BE CONFIRMED | | | |

Severity values are documentation suggestions. Duplicate checks found none on the six tested keys; this is not a claim for all columns.

## 8. Dashboard Documentation

| Dashboard | Purpose | KPIs / Data | Charts and Filters |
|---|---|---|---|
| Executive Overview | Market snapshot | Postings, views, applications, rate | Needs review of the app code |
| Hiring & Companies | Employers and hiring | Company IDs, matched companies, employee counts | Needs review of the app code |
| Skills & Salary Intelligence | Skills demand and pay | Skills, job_skills, salaries | Needs review of the app code |
| Data Quality & Explorer | Audit and exploration | Matching, orphans, core tables | Needs review of the app code |

## 9. Methodology

- Rates are ratios of sums.
- Aggregate at the correct grain; avoid fan-out joins.
- Normalize salary currency and pay period before comparing.
- Flag orphans and outliers; do not delete them automatically.
- No annual or seasonal conclusions from 27 days.
- Confirm provenance before publishing.

## 10. Project Change Log (updates database)

| Date | Version | Change | Author | Notes |
|---|---|---|---|---|
| 2026-12-16 | 1.0 | Documentation package created | D.A. HEMA | Based on recorded project facts; original SQL and app code not reviewed |
| | | | | |
