# Data Quality Report

All figures below are the audit values recorded in the project brief. They do not replace inspection of the original files and queries.

## 1. Company Matching Audit

| Metric | Value |
|---|---:|
| Total Postings | 123,849 |
| Missing `company_id` | 1,717 |
| Non-null unmatched company IDs | 1 |
| Matched Postings | 122,131 |
| Distinct non-null company IDs | 24,474 |
| Distinct Matched Companies | 24,473 |

No declared FK from `postings.company_id` to `companies.company_id` was recorded; the match was audited separately.

## 2. Orphan Records

| Table | Orphan Rows |
|---|---:|
| benefits | 2,550 |
| job_industries | 5,845 |
| job_skills | 7,990 |
| salaries | 4,712 |
| **Total** | **21,097** |

These records **need review** and **must not be deleted automatically**. They may reflect incomplete source extracts rather than errors. The decision to keep, repair or exclude them belongs to the data owner. Dashboards that INNER JOIN to postings will silently omit them.

## 3. Duplicate Checks

No duplicate groups were found on the keys tested:

- `postings.job_id`
- `companies.company_id`
- `salaries.salary_id`
- `skills.skill_abr`
- `job_skills(job_id, skill_abr)`
- `job_industries(job_id, industry_id)`

This does **not** mean every table and column is free of duplicates; other tables and columns were not tested.

## 4. Salary Quality

Recorded salary rows: **36,073**.

| Currency / Period | Rows |
|---|---:|
| USD YEARLY | 20,616 |
| USD HOURLY | 14,738 |
| USD MONTHLY | 518 |
| USD WEEKLY | 177 |
| USD BIWEEKLY | 9 |
| EUR YEARLY | 6 |
| AUD YEARLY | 2 |
| GBP HOURLY | 2 |
| BBD YEARLY | 2 |
| CAD YEARLY | 2 |
| CAD HOURLY | 1 |

Notes:

- Do not compare salaries before normalizing currency and pay period.
- High maximum values exist and need outlier review. Do **not** remove outliers automatically.
- No negative values were found in the recorded audit.
- No violations of the min ≤ median ≤ max order were found in the recorded audit.

## 5. Date Coverage

| From | To |
|---|---|
| 2024-03-24 21:50:14 | 2024-04-20 00:26:56 |

The span is about **27 days**. Annual or seasonal conclusions are not valid.

## 6. Issue Summary

| ID | Issue | Records | Severity | Status |
|---|---|---:|---|---|
| DQ-01 | Postings missing `company_id` | 1,717 | Medium | Needs review |
| DQ-02 | Posting company ID not in companies | 1 | Low | Needs review |
| DQ-03 | Orphan rows across four tables | 21,097 | Medium | Needs review |
| DQ-04 | Mixed salary currencies and periods | 36,073 salary rows | High (for comparison) | Normalize before analysis |
| DQ-05 | High salary maxima | not counted | Medium | Needs outlier review |
| DQ-06 | 27-day coverage | all | High (for trends) | Documented limitation |
| DQ-07 | Source, license and version unconfirmed | all | High (for publishing) | TO BE CONFIRMED |

Severity ratings are documentation suggestions, not audit results.
