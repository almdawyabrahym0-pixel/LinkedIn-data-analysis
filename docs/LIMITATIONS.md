# Limitations

| # | Limitation | Impact | Recommendation |
|---|---|---|---|
| 1 | Coverage of about 27 days (2024-03-24 to 2024-04-20) | No annual or seasonal conclusions | Present results as a snapshot |
| 2 | Source, publisher, download date, version and license are TO BE CONFIRMED | Cannot publish with attribution or license claims | Confirm before public release |
| 3 | Salaries mix currencies and pay periods | Raw amounts not comparable | Normalize first |
| 4 | High salary maxima need outlier review | Distorted averages | Flag, do not auto-delete |
| 5 | 21,097 orphan rows in benefits, job_industries, job_skills, salaries | Lost on INNER JOIN | Review with data owner |
| 6 | 1,717 postings lack `company_id`; 1 ID unmatched | Company-level metrics exclude 1,718 postings | Use LEFT JOIN and disclose |
| 7 | No declared FK from `postings.company_id` to `companies.company_id` recorded | Referential integrity not enforced there | Audit regularly |
| 8 | Duplicate checks cover only six listed keys | Other columns unverified | Extend tests if needed |
| 9 | Original SQL and app code were not reviewed for this package | Pipeline, view and chart details are not documented | Update after code review |
| 10 | Figures are recorded values, not re-computed here | Possible drift from the live database | Re-validate against `LinkedInAnalyticsDB` |
