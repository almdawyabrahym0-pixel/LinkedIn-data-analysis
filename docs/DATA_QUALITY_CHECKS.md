# Data quality checks

**Run of record:** the full tables are not in the repository, so this log records the checks defined in the project and, where the 500-row samples allow it, a fresh run against the files that are here (30 December 2026).

**Method:** duplicate, key, orphan and missing-value checks read from the audit notebook and the SQL validation scripts; a pandas run over `data/sample/postings_sample.csv` and `data/sample/companies_sample.csv` for the sample figures.

| # | Check | What it tests | Result |
|---:|---|---|---|
| 1 | Duplicate keys | postings.job_id, companies.company_id, salaries.salary_id, skills.skill_abr, job_skills(job_id, skill_abr), job_industries(job_id, industry_id) | pass on all six keys |
| 2 | Orphan rows | benefits, job_industries, job_skills and salaries that point at a posting ID outside postings | 21,097 rows kept in the exceptions layer |
| 3 | Postings without a company | postings.company_id null or unmatched | 1,717 null plus 1 unmatched |
| 4 | Salary unit mix | currencies and pay periods inside the salaries table | 5 units and several currencies, described not averaged |
| 5 | Reconciliation | staging against core plus exceptions | `sql/15_final_validation.sql` reconciles both sides |
| 6 | Sample file, rows | shape of the samples that ship with the repository | 500 postings, 500 companies, 0 duplicate rows |
| 7 | Sample file, missing values | missing cells in the postings sample | 5,750 cells: med_salary 478, max_salary 310, pay_period 288, company_name 59, company_id 58, views 13 |
| 8 | Sample file, companies | missing cells in the companies sample | 1 cell: zip_code |

## What these checks mean

Orphans are not deleted. They are moved to an exceptions layer so the count is visible and the core tables stay clean; the validation script then proves that core plus exceptions equals staging.

## What is not checked

- The full CSVs cannot be re-checked from a clone.
- Salaries are not normalised to one currency and period, so no average pay is published.
- The source, publisher and licence are still unconfirmed.
