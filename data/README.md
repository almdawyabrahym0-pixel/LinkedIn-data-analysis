# Data

The repository carries enough of the dataset to show its shape, not the whole thing. The postings file alone is 517 MB, over GitHub's 100 MB per-file limit, so the full set lives on Google Drive.

## What is here

| Path | Contents |
|---|---|
| `mappings/skills.csv` | All 35 skills, `skill_abr` to `skill_name` |
| `mappings/industries.csv` | All 422 industries, `industry_id` to `industry_name` |
| `sample/postings_sample.csv` | The first 500 postings, all 31 columns |
| `sample/companies_sample.csv` | The first 500 companies, all 10 columns |

The samples are the first rows of the real files, unedited, so they keep the same columns and the same quirks (blank salaries, null `company_id`, mixed pay periods).

## What is not here

| File | Records | Size |
|---|---:|---:|
| `postings.csv` | 123,849 | 517 MB |
| `companies.csv` | 24,473 | 23 MB |
| `company_specialities.csv` | 169,387 | 4.4 MB |
| `job_skills.csv` | 213,768 | 3.5 MB |
| `job_industries.csv` | 164,808 | 2.5 MB |
| `salaries.csv` | 40,785 | 2.3 MB |
| `benefits.csv` | 67,943 | 1.9 MB |
| `employee_counts.csv` | 35,787 | 1.0 MB |
| `company_industries.csv` | 24,375 | 0.8 MB |

The complete archive (641 MB compressed) is on Google Drive:

https://drive.google.com/file/d/1znDtfipHYG3gnl-QQD_3Z-PFbibECUbD/view

## Restoring the full layout

Unzip the archive and copy the files into this folder so the paths match what the notebook and the SQL expect:

```
data/
├── postings.csv
├── companies/
│   ├── companies.csv
│   ├── company_industries.csv
│   ├── company_specialities.csv
│   └── employee_counts.csv
├── jobs/
│   ├── salaries.csv
│   ├── benefits.csv
│   ├── job_skills.csv
│   └── job_industries.csv
└── mappings/
    ├── skills.csv
    └── industries.csv
```

The notebook reads every CSV and XLSX under `data/` recursively and matches tables by file name, so the folder names inside `data/` do not matter as long as the file names stay as they are.
