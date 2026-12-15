# Data Provenance

> **Status:** Provenance details are **not confirmed**. Every unconfirmed field is marked `TO BE CONFIRMED`. No platform (e.g. Kaggle) is assumed as the source.

## 1. Dataset Overview

| Item | Value |
|---|---|
| Dataset subject | LinkedIn job postings, companies, skills, industries, salaries, benefits and employee counts |
| Loaded into | Microsoft SQL Server, database `LinkedInAnalyticsDB`, schema `core` |
| Main table | `core.postings` (123,849 recorded rows) |
| Related tables | companies, salaries, skills, job_skills, industries, job_industries, benefits, employee_counts (see [DATA_MODEL.md](DATA_MODEL.md)) |

## 2. Provenance Register

| Field | Value | Status |
|---|---|---|
| Original Data Source | TO BE CONFIRMED | Unconfirmed |
| Publisher | TO BE CONFIRMED | Unconfirmed |
| Official URL | TO BE CONFIRMED | Unconfirmed |
| Download Date | TO BE CONFIRMED | Unconfirmed |
| Dataset Version | TO BE CONFIRMED | Unconfirmed |
| License | TO BE CONFIRMED | Unconfirmed |

**Action required (الإجراء المطلوب):** before publishing the repository, confirm the publisher, official link, download date, version and license, and update this file, `Reference/project_facts.json`, and the Notion/GitBook copies.

## 3. Data Scope

- **Recorded posting date coverage:** 2024-03-24 21:50:14 to 2024-04-20 00:26:56 (about 27 days).
- **Entities covered:** postings, companies, salaries, skills, industries, benefits, employee counts.
- **Geography, job categories and sampling method:** TO BE CONFIRMED.

## 4. Known Limitations

- Short time window (about 27 days): no annual or seasonal conclusions.
- Source, license and version are unconfirmed.
- Salary data mixes currencies and pay periods.
- 21,097 orphan rows across four tables need review (see [DATA_QUALITY.md](DATA_QUALITY.md)).

Full list: [LIMITATIONS.md](LIMITATIONS.md).
