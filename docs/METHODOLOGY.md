# Methodology

## 1. Approach

1. Load source files into SQL Server (`raw_load`), clean in `staging`, and model in `core`.
2. Audit the model: company matching, orphan records, duplicates, salary quality, date coverage.
3. Expose KPIs and aggregates through SQL Views (analytics layer) and Streamlit dashboards.

Exact scripts were not available; the transformation details need review of the original code (see [DATA_PIPELINE.md](DATA_PIPELINE.md)).

## 2. KPI Principles

- Rates are calculated from **sums**, not averages of per-row rates.
- Aggregate at the grain of the question; deduplicate or pre-aggregate before joining bridge tables.
- State the join type used; INNER JOINs drop orphans and unmatched postings.

## 3. Salary Principles

- Normalize currency and pay period before comparing.
- Keep outliers in the data, flag them, and review manually.
- Mixed currency/period distribution is in [DATA_QUALITY.md](DATA_QUALITY.md). Conversion rates and annualization factors are **not defined** in the brief and must be agreed before use.

## 4. Data Quality Principles

- Orphans and unmatched records are flagged for review, never auto-deleted.
- A passed duplicate check applies only to the keys tested.

## 5. Interpretation Principles

- Coverage is about 27 days (2024-03-24 to 2024-04-20): no annual or seasonal conclusions.
- Source, license and version are TO BE CONFIRMED; do not cite the dataset externally until confirmed.

## 6. Verification Checklist

| Check | Expected (recorded) |
|---|---|
| Row counts per core table | See [DATA_DICTIONARY.md](DATA_DICTIONARY.md) |
| Application-to-View Rate | 13.83% |
| Matched postings | 122,131 |
| Orphan total | 21,097 |
