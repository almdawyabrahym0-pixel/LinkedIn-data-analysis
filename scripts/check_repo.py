#!/usr/bin/env python3
"""Repository checks: fail loudly when the data or the documentation drifts."""
import csv, hashlib, json, os, re, sys

FAILS = []
def check(name, condition, detail=""):
    if condition:
        print(f"ok   {name}")
    else:
        FAILS.append(f"{name}: {detail}")
        print(f"FAIL {name}: {detail}")

def rows(path):
    with open(path, newline="", encoding="utf-8", errors="replace") as f:
        return list(csv.DictReader(f))

def header(path):
    with open(path, newline="", encoding="utf-8", errors="replace") as f:
        return next(csv.reader(f))


ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
def p(*a): return os.path.join(ROOT, *a)

sql = sorted(f for f in os.listdir(p("sql")) if f.endswith(".sql"))
check("fifteen sql scripts", len(sql) == 15, f"found {len(sql)}")
check("sql scripts numbered in order", [f.split("_")[0] for f in sql] == [f"{i:02d}" for i in range(1, 16)],
      str([f.split("_")[0] for f in sql]))
facts = json.load(open(p("docs", "project_facts.json"), encoding="utf-8"))
check("project_facts.json parses", isinstance(facts, (dict, list)))
for doc in ("docs/DATA_SOURCE.md", "docs/DATA_QUALITY_CHECKS.md", "docs/RUNBOOK.md", "docs/ARCHITECTURE.svg",
            "docs/DATA_PROVENANCE.md", "docs/DATA_MODEL.md", "docs/KPI_CATALOG.md"):
    check(f"doc {doc}", os.path.exists(p(doc)))
post = rows(p("data", "sample", "postings_sample.csv"))
check("postings sample is 500 rows", len(post) == 500, str(len(post)))
check("postings sample keeps 31 columns", len(post[0]) == 31, str(len(post[0])))
comp = rows(p("data", "sample", "companies_sample.csv"))
check("companies sample is 500 rows", len(comp) == 500, str(len(comp)))
readme = open(p("README.md"), encoding="utf-8").read()
check("readme marks the source unconfirmed", "TO BE CONFIRMED" in readme or "Not recorded" in readme)
sys.exit(1 if FAILS else 0)
