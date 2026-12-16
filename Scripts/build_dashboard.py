"""Build index.html for the LinkedIn Job Market dashboard.

Reads the full posting CSVs, aggregates them into small pre-computed cubes and
injects the result into Scripts/template.html. Only aggregates are embedded,
never the posting rows, so the page stays a single static file.

The full dataset is not committed to this repository. Point --data at a folder
that holds the source files in the original layout:

    postings.csv
    jobs/job_skills.csv  jobs/job_industries.csv  jobs/benefits.csv  jobs/salaries.csv
    mappings/industries.csv  mappings/skills.csv
    companies/companies.csv

    python Scripts/build_dashboard.py --data /path/to/data

Two sets of cubes are built for every card:

  base  posting-level, no industry dimension: correct totals for "all industries"
  ind   posting joined to each industry it lists (a posting can list up to three),
        so a filtered industry shows exactly the postings in that industry

Summing the industry cubes would double count postings that list more than one
industry, so the page reads from `base` unless an industry is selected.
"""
from __future__ import annotations

import argparse
import json
import pathlib

import numpy as np
import pandas as pd

ROOT = pathlib.Path(__file__).resolve().parents[1]
OUT = ROOT / "index.html"
TEMPLATE = ROOT / "Scripts" / "template.html"

POSTING_COLS = [
    "job_id", "company_name", "company_id", "formatted_work_type",
    "formatted_experience_level", "remote_allowed", "views", "applies",
    "listed_time", "pay_period", "currency",
]

REMOTE = ["Remote allowed", "Not stated"]
METRICS = dict(n=("job_id", "size"), v=("views", "sum"), a=("applies", "sum"),
               s=("has_pay", "sum"))


def load(data: pathlib.Path):
    p = pd.read_csv(data / "postings.csv", usecols=POSTING_COLS)
    p["views"] = p["views"].fillna(0).astype("int64")
    p["applies"] = p["applies"].fillna(0).astype("int64")
    p["day"] = pd.to_datetime(p["listed_time"], unit="ms", utc=True).dt.strftime("%Y-%m-%d")
    p["wt"] = p["formatted_work_type"].fillna("Not stated")
    p["exp"] = p["formatted_experience_level"].fillna("Not stated")
    p["rem"] = np.where(p["remote_allowed"].fillna(0) == 1, REMOTE[0], REMOTE[1])
    p["has_pay"] = p["pay_period"].notna().astype("int64")
    p["pay"] = np.where(p["pay_period"].isna(), "No pay listed",
                        p["currency"].fillna("?") + " " + p["pay_period"])

    industries = pd.read_csv(data / "mappings" / "industries.csv")
    ji = pd.read_csv(data / "jobs" / "job_industries.csv").merge(
        industries, on="industry_id", how="left")
    ji = ji[["job_id", "industry_name"]].dropna().drop_duplicates()
    return p, ji


def cube(df: pd.DataFrame, dims: list[str], metrics: dict) -> list[list[int]]:
    g = df.groupby(dims, observed=True, sort=False).agg(**metrics).reset_index()
    return [[int(x) for x in row] for row in g.itertuples(index=False)]


def with_ind(rows: list[list[int]]) -> list[list[int]]:
    """Give posting-level rows the same layout as the industry cubes.

    Rows come out of groupby as [x, work type, experience, remote, ...metrics];
    the page expects [x, industry, work type, experience, remote, ...metrics],
    where -1 means "this cube carries no industry dimension".
    """
    return [[r[0], -1] + r[1:] for r in rows]


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--data", default=str(ROOT / "data"),
                    help="folder holding postings.csv and the lookup folders")
    ap.add_argument("--out", default=str(OUT))
    args = ap.parse_args()
    data = pathlib.Path(args.data)

    p, ji = load(data)
    days = sorted(p["day"].unique())
    wt_order = list(p["wt"].value_counts().index)
    exp_pref = ["Entry level", "Associate", "Mid-Senior level", "Director",
                "Executive", "Internship", "Not stated"]
    exp_order = [e for e in exp_pref if e in set(p["exp"])]
    exp_order += [e for e in p["exp"].unique() if e not in exp_order]
    ind_order = list(ji["industry_name"].value_counts().index)
    pay_order = [x for x in p["pay"].value_counts().index if x != "No pay listed"] + \
                ["No pay listed"]

    def code(values, order):
        pos = {v: i for i, v in enumerate(order)}
        return values.map(pos).astype("int64")

    p["d"] = code(p["day"], days)
    p["w"] = code(p["wt"], wt_order)
    p["e"] = code(p["exp"], exp_order)
    p["r"] = code(p["rem"], REMOTE)
    p["p"] = code(p["pay"], pay_order)

    # one row per posting per industry it lists
    pi = ji.merge(p, on="job_id", how="inner")
    pi["i"] = code(pi["industry_name"], ind_order)

    base, ind = {}, {}
    base["master"] = with_ind(cube(p, ["d", "w", "e", "r"], METRICS))
    ind["master"] = cube(pi, ["d", "i", "w", "e", "r"], METRICS)

    # employers: the 100 companies with most postings
    company_order = sorted(p["company_name"].value_counts().head(100).index)
    top = set(company_order)
    pe, pei = p[p["company_name"].isin(top)], pi[pi["company_name"].isin(top)]
    pe = pe.assign(c=code(pe["company_name"], company_order))
    pei = pei.assign(c=code(pei["company_name"], company_order))
    base["emp"] = with_ind(cube(pe, ["c", "w", "e", "r"], METRICS))
    ind["emp"] = cube(pei, ["c", "i", "w", "e", "r"], METRICS)

    skills = pd.read_csv(data / "mappings" / "skills.csv")
    js = pd.read_csv(data / "jobs" / "job_skills.csv").merge(skills, on="skill_abr", how="left")
    js = js[["job_id", "skill_name"]].dropna().drop_duplicates()
    skill_order = list(js["skill_name"].value_counts().index)
    pj = js.merge(p[["job_id", "w", "e", "r"]], on="job_id", how="inner")
    pji = js.merge(pi[["job_id", "i", "w", "e", "r"]], on="job_id", how="inner")
    pj["k"], pji["k"] = code(pj["skill_name"], skill_order), code(pji["skill_name"], skill_order)
    one = dict(n=("job_id", "size"))
    base["skill"] = with_ind(cube(pj, ["k", "w", "e", "r"], one))
    ind["skill"] = cube(pji, ["k", "i", "w", "e", "r"], one)

    b = pd.read_csv(data / "jobs" / "benefits.csv")[["job_id", "type"]].dropna().drop_duplicates()
    ben_order = list(b["type"].value_counts().index)
    pb = b.merge(p[["job_id", "w", "e", "r"]], on="job_id", how="inner")
    pbi = b.merge(pi[["job_id", "i", "w", "e", "r"]], on="job_id", how="inner")
    pb["b"], pbi["b"] = code(pb["type"], ben_order), code(pbi["type"], ben_order)
    base["ben"] = with_ind(cube(pb, ["b", "w", "e", "r"], one))
    ind["ben"] = cube(pbi, ["b", "i", "w", "e", "r"], one)

    base["pay"] = with_ind(cube(p, ["p", "w", "e", "r"], one))
    ind["pay"] = cube(pi, ["p", "i", "w", "e", "r"], one)

    sal = pd.read_csv(data / "jobs" / "salaries.csv")
    usd_y = sal[(sal["currency"] == "USD") & (sal["pay_period"] == "YEARLY") & sal["med_salary"].notna()]
    usd_h = sal[(sal["currency"] == "USD") & (sal["pay_period"] == "HOURLY") & sal["med_salary"].notna()]
    companies = pd.read_csv(data / "companies" / "companies.csv", usecols=["company_id", "country"])

    meta = {
        "postings": int(len(p)),
        "views": int(p["views"].sum()),
        "apps": int(p["applies"].sum()),
        "companies_distinct": int(p["company_id"].nunique()),
        "companies_matched": int(len(companies)),
        "industries_on_postings": int(len(ind_order)),
        "skills": int(len(skill_order)),
        "days_with_postings": int(len(days)),
        "day_first": days[0],
        "day_last": days[-1],
        "us_yearly_median": int(usd_y["med_salary"].median()),
        "us_yearly_q1": int(usd_y["med_salary"].quantile(.25)),
        "us_yearly_q3": int(usd_y["med_salary"].quantile(.75)),
        "us_yearly_n": int(len(usd_y)),
        "us_hourly_median": round(float(usd_h["med_salary"].median()), 2),
        "us_hourly_n": int(len(usd_h)),
        "us_companies": int((companies["country"] == "US").sum()),
        "industry_links_orphan": int(len(ji) - len(pi)),
    }

    payload = {
        "meta": meta,
        "dims": {"days": days, "wt": wt_order, "exp": exp_order, "rem": REMOTE,
                 "ind": ind_order, "skill": skill_order, "company": company_order,
                 "ben": ben_order, "pay": pay_order},
        "base": base, "ind": ind,
    }

    blob = json.dumps(payload, separators=(",", ":"), ensure_ascii=False)
    html = TEMPLATE.read_text(encoding="utf-8").replace("__DATA__", blob)
    out = pathlib.Path(args.out)
    out.write_text(html, encoding="utf-8")
    rows = sum(len(v) for v in list(base.values()) + list(ind.values()))
    print(f"wrote {out} ({len(html):,} bytes, {rows:,} cube rows, payload {len(blob):,})")
    print(f"  {meta['postings']:,} postings on {meta['days_with_postings']} listing dates; "
          f"{len(ind['master']):,} industry cells")
    print(f"  checks: views {meta['views']:,} apps {meta['apps']:,} "
          f"rate {meta['apps']*100/meta['views']:.2f}%")


if __name__ == "__main__":
    main()
