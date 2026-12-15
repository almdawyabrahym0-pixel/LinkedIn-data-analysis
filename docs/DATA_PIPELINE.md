# Data Pipeline

## 1. Pipeline Overview

```
Original Files
      ↓
   raw_load
      ↓
   staging
      ↓
    core
      ↓
analytics Views / exceptions
      ↓
Streamlit Dashboards
```

## 2. Layer Responsibilities

| Layer | Purpose (الوظيفة) | Implementation Status |
|---|---|---|
| **Original Files** | Source files as obtained. Provenance is `TO BE CONFIRMED`. | Source details unconfirmed |
| **Raw Load** (`raw_load`) | Loads source files as-is into SQL Server, with no business transformation. | Conceptual design; exact load scripts need review |
| **Staging** (`staging`) | Intermediate cleaning and type-casting before the relational model. | Conceptual design; exact transformations need review |
| **Core** (`core`) | Final relational model. Tables and row counts are recorded. | **Confirmed to exist** (tables and counts recorded) |
| **Analytics** | SQL Views that expose KPIs and aggregates to the dashboards. | Layer named in the design; individual view definitions need review |
| **Exceptions** | Records that fail integrity checks (e.g. orphan rows) kept for review, not deleted. | Concept recorded; exact objects need review |
| **Presentation Layer** | Four Streamlit dashboards (v1.68.0) connected via ODBC Driver 17. | Dashboards named; see [DASHBOARDS.md](DASHBOARDS.md) |

## 3. Confirmed vs Conceptual

| Item | Confirmed | Needs review of original SQL/code |
|---|---|---|
| `core` tables and recorded row counts | Yes | |
| Known relationships between core tables | Yes | |
| Audit results (matching, orphans, duplicates, salary, dates) | Yes (recorded) | |
| Exact raw_load and staging scripts and column casts | | Yes |
| Analytics view names and SQL | | Yes |
| Exceptions object names | | Yes |

> No SQL scripts or project files were available while writing this package, so no transformation logic is described beyond what is recorded.

## 4. Connection Settings

| Setting | Value |
|---|---|
| SQL Server instance | `.\SQLEXPRESS` |
| Database | `LinkedInAnalyticsDB` |
| ODBC driver | ODBC Driver 17 for SQL Server |
| Streamlit | 1.68.0 |
