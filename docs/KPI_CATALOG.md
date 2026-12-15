# KPI Catalog

> Recorded values come from the project brief and were not re-computed. SQL is shown **only** where the brief gives the exact logic. Otherwise the entry says **"Needs review of the original query"**; no formulas or column names are invented.

## 1. KPI Summary

| KPI | Recorded Value |
|---|---:|
| Total Job Postings | 123,849 |
| Distinct Company IDs on Postings | 24,474 |
| Matched Companies | 24,473 |
| Total Views | 1,785,765 |
| Total Applications | 247,005 |
| Application-to-View Rate | 13.83% |

## 2. KPI Dictionary

### 2.1 Total Job Postings

| Field | Detail |
|---|---|
| Business Definition | Number of job postings in the dataset. |
| SQL Calculation Logic | Row count of `core.postings`. Exact query needs review (e.g. `COUNT(*)` vs `COUNT(DISTINCT job_id)`; `job_id` is tested unique, so both should agree). |
| Source Table | `core.postings` |
| Aggregation Level | Whole dataset (filters may apply in dashboards). |
| Business Interpretation | Size of the analysed market sample over about 27 days. |
| Common Mistakes | Counting after joining to bridge tables (fan-out). |
| Validation Method | Compare with row count of `core.postings` (123,849). |

### 2.2 Distinct Company IDs on Postings

| Field | Detail |
|---|---|
| Business Definition | Distinct non-null `company_id` values appearing in postings. |
| SQL Calculation Logic | Distinct count of non-null `core.postings.company_id`. Exact query needs review. |
| Source Table | `core.postings` |
| Aggregation Level | Whole dataset. |
| Business Interpretation | Number of employers that posted at least once. |
| Common Mistakes | Counting NULLs as a company; mixing with matched companies. |
| Validation Method | Recorded value 24,474; differs from matched companies by 1 (one unmatched ID). |

### 2.3 Matched Companies

| Field | Detail |
|---|---|
| Business Definition | Distinct posting company IDs that exist in `core.companies`. |
| SQL Calculation Logic | Needs review of the original query (join logic between postings and companies). |
| Source Table | `core.postings`, `core.companies` |
| Aggregation Level | Whole dataset. |
| Business Interpretation | Employers with usable company details. |
| Common Mistakes | Treating `companies` rows (24,473) as proof of full matching; the recorded matched count equals it, but verify. |
| Validation Method | Recorded 24,473 = 24,474 distinct IDs − 1 unmatched. |

### 2.4 Total Views

| Field | Detail |
|---|---|
| Business Definition | Total number of views on postings. |
| SQL Calculation Logic | `SUM(views)`. Source table assumed `core.postings`; confirm in the original query. |
| Source Table | `core.postings` (to be confirmed) |
| Aggregation Level | Posting level summed to dataset level. |
| Business Interpretation | Candidate attention volume. |
| Common Mistakes | Summing after joins to bridge tables (inflates totals); NULL handling not reviewed. |
| Validation Method | Compare with recorded 1,785,765. |

### 2.5 Total Applications

| Field | Detail |
|---|---|
| Business Definition | Total number of applications submitted. |
| SQL Calculation Logic | `SUM(applications)`. Source table assumed `core.postings`; confirm. |
| Source Table | `core.postings` (to be confirmed) |
| Aggregation Level | Posting level summed to dataset level. |
| Business Interpretation | Candidate action volume. |
| Common Mistakes | Same fan-out risk as views. |
| Validation Method | Compare with recorded 247,005. |

### 2.6 Application-to-View Rate

| Field | Detail |
|---|---|
| Business Definition | Share of views that resulted in an application. |
| SQL Calculation Logic | `SUM(applications) / SUM(views) * 100` (exact formula from the brief). Guard against integer division and zero denominators in the original query: needs review. |
| Source Table | `core.postings` (to be confirmed) |
| Aggregation Level | Computed on **totals**, at whichever grouping is shown. |
| Business Interpretation | Overall conversion of attention into applications; recorded 13.83%. |
| Common Mistakes | **Averaging per-posting rates** (wrong). Always divide the sum of applications by the sum of views. |
| Validation Method | 247,005 / 1,785,765 × 100 = 13.83% (recorded). |

## 3. Interpretation Warning

For any group (company, skill, industry), compute `SUM(applications) / SUM(views) * 100` within the group; never average posting-level rates.

الخلاصة: المؤشر يُحسب من مجموع التقديمات ÷ مجموع المشاهدات، وليس متوسط النسب.
