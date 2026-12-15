# Dashboards

The application has four Streamlit dashboards (Streamlit 1.68.0), using the Dark Navy and Crimson/Red visual identity signed **D.A. HEMA**.

> **Scope note:** only the dashboard names, the recorded KPIs and the data context are confirmed. The app code was not available, so specific charts and filter widgets are **not listed**. Each section marks them as "Needs review of the app code" rather than inventing them.

## 1. Executive Overview

| Aspect | Detail |
|---|---|
| Purpose | High-level view of the job market sample. |
| Business Questions | How large is the dataset? How many views and applications, and what is the conversion? |
| KPIs | Total Job Postings, Total Views, Total Applications, Application-to-View Rate (see [KPI_CATALOG.md](KPI_CATALOG.md)) |
| Data Sources | `core.postings`; analytics views (names need review) |
| Visualizations | Needs review of the app code |
| Filters | Needs review of the app code |
| Business Insights | Recorded values only: 123,849 postings; 1,785,765 views; 247,005 applications; 13.83% rate. |
| Interpretation Guidelines | The rate is a ratio of totals. |
| Data Limitations | About 27 days of data; no trend or seasonality claims. |

## 2. Hiring & Companies

| Aspect | Detail |
|---|---|
| Purpose | Understand employers and hiring activity. |
| Business Questions | Which companies post? How is company information matched? |
| KPIs | Distinct Company IDs on Postings, Matched Companies |
| Data Sources | `core.postings`, `core.companies`, `core.employee_counts`, company industries/specialities (to be confirmed) |
| Visualizations | Needs review of the app code |
| Filters | Needs review of the app code |
| Business Insights | 24,474 distinct company IDs; 24,473 matched; 1,717 postings lack a `company_id`. |
| Interpretation Guidelines | State clearly whether unmatched postings are excluded. |
| Data Limitations | Employee counts have 35,787 rows vs 24,473 companies; grain needs confirmation. |

## 3. Skills & Salary Intelligence

| Aspect | Detail |
|---|---|
| Purpose | Explore demanded skills and salary levels. |
| Business Questions | Which skills appear most often? How do salaries compare once normalized? |
| KPIs | No dedicated KPI recorded; needs review. |
| Data Sources | `core.skills`, `core.job_skills`, `core.salaries`, `core.postings` |
| Visualizations | Needs review of the app code |
| Filters | Needs review of the app code |
| Business Insights | Recorded context only: 35 skills; 205,778 job-skill rows; 36,073 salary rows. |
| Interpretation Guidelines | Normalize currency and pay period before comparing salaries; avoid fan-out joins. |
| Data Limitations | Mixed currencies/periods; outliers need review; 7,990 orphan job_skills and 4,712 orphan salaries rows. |

## 4. Data Quality & Explorer

| Aspect | Detail |
|---|---|
| Purpose | Expose audit results and let users explore the data. |
| Business Questions | How complete and consistent is the data? |
| KPIs | Audit metrics (matching, orphans) from [DATA_QUALITY.md](DATA_QUALITY.md) |
| Data Sources | Core tables and exception objects (names need review) |
| Visualizations | Needs review of the app code |
| Filters | Needs review of the app code |
| Business Insights | 21,097 orphan rows across four tables; 1,717 postings without company. |
| Interpretation Guidelines | Orphans need review, not automatic deletion. |
| Data Limitations | Duplicate checks cover only the listed keys. |
