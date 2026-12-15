# Data Dictionary

> Only table names, recorded row counts and column names confirmed in the project brief are listed. A full column-level dictionary (data types, nullability, descriptions) **needs to be generated from the original DDL / `INFORMATION_SCHEMA.COLUMNS`** — no schema files were available while writing this package.

## 1. Tables

| Table | Recorded Rows | Description | Grain |
|---|---:|---|---|
| `core.postings` | 123,849 | Job postings | One row per `job_id` |
| `core.companies` | 24,473 | Companies | One row per `company_id` |
| `core.salaries` | 36,073 | Salary records for postings | One row per `salary_id` |
| `core.skills` | 35 | Skills lookup | One row per `skill_abr` |
| `core.job_skills` | 205,778 | Posting-to-skill bridge | `(job_id, skill_abr)` |
| `core.industries` | 422 | Industries lookup | One row per industry |
| `core.job_industries` | 158,963 | Posting-to-industry bridge | `(job_id, industry_id)` |
| `core.benefits` | 65,393 | Benefits attached to postings | Needs review |
| `core.employee_counts` | 35,787 | Employee counts per company | Needs review |
| `core.company_industries` | not recorded | Company-to-industry bridge | Needs review |
| `core.company_specialities` | not recorded | Company specialities | Needs review |

## 2. Confirmed Columns

| Table | Column | Role | Source of confirmation |
|---|---|---|---|
| `core.postings` | `job_id` | Key (tested unique) | Duplicate check |
| `core.postings` | `company_id` | Reference to company (not a declared FK); 1,717 NULL | Matching audit |
| `core.postings` | `views` | Used in KPI formula | KPI formula |
| `core.postings` | `applications` | Used in KPI formula | KPI formula |
| `core.companies` | `company_id` | Key (tested unique) | Duplicate check |
| `core.salaries` | `salary_id` | Key (tested unique) | Duplicate check |
| `core.salaries` | `job_id` | Reference to posting | Relationships |
| `core.skills` | `skill_abr` | Key (tested unique) | Duplicate check |
| `core.job_skills` | `job_id`, `skill_abr` | Composite key (tested unique) | Duplicate check |
| `core.industries` | `industry_id` | Referenced by `job_industries` | Relationships |
| `core.job_industries` | `job_id`, `industry_id` | Composite key (tested unique) | Duplicate check |
| `core.benefits` | `job_id` | Reference to posting | Relationships |
| `core.employee_counts` | `company_id` | Reference to company | Relationships |
| `core.company_industries` | `company_id` | Reference to company | Relationships |
| `core.company_specialities` | `company_id` | Reference to company | Relationships |

> **Needs verification:** the table that holds `views` and `applications` is assumed to be `core.postings` (the KPI source). Confirm against the original view or query.

## 3. Salary Concepts (values recorded, column names to be confirmed)

The salary audit refers to a currency and a pay period (e.g. `USD YEARLY`) and to min / median / max values. Exact column names in `core.salaries` need review of the original DDL.
