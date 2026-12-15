# Data Model & Relationships

## 1. Entity Relationship Diagram (ERD)

```mermaid
erDiagram
    COMPANIES ||--o{ COMPANY_INDUSTRIES : has
    COMPANIES ||--o{ COMPANY_SPECIALITIES : has
    COMPANIES ||--o{ EMPLOYEE_COUNTS : has
    POSTINGS  ||--o{ BENEFITS : has
    POSTINGS  ||--o{ SALARIES : has
    POSTINGS  ||--o{ JOB_SKILLS : has
    POSTINGS  ||--o{ JOB_INDUSTRIES : has
    SKILLS    ||--o{ JOB_SKILLS : classifies
    INDUSTRIES ||--o{ JOB_INDUSTRIES : classifies
    COMPANIES ||--o{ POSTINGS : "posts (no declared FK)"
```

Only keys confirmed in the brief are shown. Other columns are not listed to avoid unconfirmed schema.

## 2. Known Relationships

| Child column | Parent column |
|---|---|
| `core.benefits.job_id` | `core.postings.job_id` |
| `core.company_industries.company_id` | `core.companies.company_id` |
| `core.company_specialities.company_id` | `core.companies.company_id` |
| `core.employee_counts.company_id` | `core.companies.company_id` |
| `core.job_industries.industry_id` | `core.industries.industry_id` |
| `core.job_industries.job_id` | `core.postings.job_id` |
| `core.job_skills.job_id` | `core.postings.job_id` |
| `core.job_skills.skill_abr` | `core.skills.skill_abr` |
| `core.salaries.job_id` | `core.postings.job_id` |

**Note:** no declared Foreign Key from `postings.company_id` to `companies.company_id` was recorded. The match was audited separately (see [DATA_QUALITY.md](DATA_QUALITY.md)).

## 3. Primary and Foreign Keys Reference

| Table | Key tested for uniqueness | Foreign keys (known relationships) |
|---|---|---|
| `core.postings` | `job_id` | (`company_id` is not a declared FK) |
| `core.companies` | `company_id` | none |
| `core.salaries` | `salary_id` | `job_id` → postings |
| `core.skills` | `skill_abr` | none |
| `core.job_skills` | `(job_id, skill_abr)` | `job_id` → postings; `skill_abr` → skills |
| `core.industries` | `industry_id` (uniqueness test not recorded) | none |
| `core.job_industries` | `(job_id, industry_id)` | `job_id` → postings; `industry_id` → industries |
| `core.benefits` | primary key not recorded | `job_id` → postings |
| `core.employee_counts` | primary key not recorded | `company_id` → companies |

Declared primary key constraints in SQL Server need review of the original DDL. Keys listed above are those used in the duplicate checks.

## 4. Cardinality

| Relationship | Cardinality | Explanation |
|---|---|---|
| companies → postings | 1 : N | A company can have many postings. |
| postings ↔ skills | M : N via `job_skills` | A posting requires many skills; a skill appears in many postings. |
| postings ↔ industries | M : N via `job_industries` | Same pattern. |
| postings → salaries | 1 : N (potentially) | Cardinality is not confirmed; check before joining. |
| postings → benefits | 1 : N (potentially) | Not confirmed; check before joining. |
| companies → employee_counts | 1 : N (potentially) | 35,787 rows vs 24,473 companies suggests multiple rows per company; needs confirmation. |

## 5. Data Grain

| Table | Grain |
|---|---|
| `core.postings` | One row per job posting (`job_id`) |
| `core.companies` | One row per company (`company_id`) |
| `core.salaries` | One row per salary record (`salary_id`) |
| `core.job_skills` | One row per (`job_id`, `skill_abr`) |
| `core.job_industries` | One row per (`job_id`, `industry_id`) |
| `core.skills` | One row per skill (`skill_abr`) |

## 6. Join Risks

| Risk | Why it matters | Mitigation |
|---|---|---|
| **Fan-out** when joining postings to bridge tables | Row counts and SUMs (views, applications) are multiplied. | Aggregate at the bridge level or deduplicate by `job_id` first. |
| **Orphan rows** (21,097) | INNER JOIN silently drops them; they are not in postings. | Review them; use LEFT JOIN when auditing. |
| **Postings without company** (1,717 NULL + 1 unmatched ID) | INNER JOIN to companies removes 1,718 postings. | Use LEFT JOIN for company-level metrics and state the exclusion. |
| **Salary period/currency** | Raw amounts are not comparable. | Normalize first (see [METHODOLOGY.md](METHODOLOGY.md)). |
