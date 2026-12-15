# LinkedIn Data Analytics | D.A. HEMA
# Dynamic Streamlit dashboard for LinkedInAnalyticsDB
# Run: python -m streamlit run app.py

import io
import re
import urllib.parse
from datetime import date, datetime

import pandas as pd
import plotly.express as px
import streamlit as st
from sqlalchemy import create_engine, inspect, text
from sqlalchemy.engine import URL

st.set_page_config(
    page_title="LinkedIn Data Analytics",
    page_icon="📊",
    layout="wide",
    initial_sidebar_state="expanded",
)

NAVY = "#101820"
PANEL = "#171F2A"
BLUE = "#D62839"
CYAN = "#F06A75"
GOLD = "#E7B65A"
BG = "#0B1017"
TEXT = "#F8FAFC"
PLOT_TEMPLATE = "plotly_dark"

st.markdown("""
<style>
@import url('https://fonts.googleapis.com/css2?family=Inter:wght@400;500;600;700;800&display=swap');
:root{--line:rgba(220,70,82,.20)}
html,body,[class*="css"]{font-family:Inter,Arial,sans-serif}
.stApp{background:radial-gradient(ellipse at 78% -12%,#34202a 0%,#151b24 35%,#0b1017 78%);color:#F7FAFF}
[data-testid="stHeader"],#MainMenu,footer{background:transparent}
.block-container{max-width:1680px;padding:1.05rem 2rem 2.2rem 2rem}
h1,h2,h3,h4,h5,h6{color:#F7FAFF!important;letter-spacing:-.025em}
[data-testid="stSidebar"]{background:linear-gradient(180deg,#171c25,#111720 65%,#0d121a);border-right:1px solid var(--line);min-width:265px!important;max-width:265px!important}
[data-testid="stSidebar"] *{color:#EAF1FF}
[data-testid="stSidebar"] [role="radiogroup"]{gap:5px}
[data-testid="stSidebar"] [role="radiogroup"] label{background:rgba(255,255,255,.028);border:1px solid transparent;border-radius:10px;padding:7px 10px;min-height:38px;font-size:13px;transition:all .18s ease}
[data-testid="stSidebar"] [role="radiogroup"] label:has(input:checked){background:linear-gradient(100deg,rgba(214,40,57,.48),rgba(115,36,49,.22));border:1px solid rgba(240,106,117,.52);box-shadow:inset 3px 0 #F06A75}
.brand-lockup{display:flex;align-items:center;gap:10px;padding:13px 12px;margin:0 0 13px;border-radius:14px;background:rgba(255,255,255,.06);border:1px solid var(--line)}
.linkedin-mark{display:inline-flex;align-items:center;justify-content:center;width:36px;height:36px;border-radius:8px;background:#0A66C2;color:white;font-size:24px;font-weight:800;letter-spacing:-2px;flex-shrink:0}
.brand-name{color:#fff;font-weight:800;font-size:15px}
.brand-pill{display:block;color:#9FC8FF;font-size:10px;font-weight:700;letter-spacing:.08em;margin-top:2px}
.hero{display:flex;align-items:center;gap:14px;padding:16px 21px;border:1px solid var(--line);border-radius:17px;background:linear-gradient(105deg,rgba(25,31,40,.98),rgba(83,31,42,.95) 65%,rgba(151,34,48,.92));box-shadow:0 14px 35px rgba(0,0,0,.22);margin:0 0 18px}
.hero .linkedin-mark{width:48px;height:48px;font-size:32px;border-radius:11px}
.hero h1{font-size:clamp(23px,3vw,34px);margin:0 0 4px;color:#fff!important}
.hero p{color:#C9D9F8!important;margin:0;font-size:13px}
[data-testid="stMetric"]{background:linear-gradient(145deg,rgba(34,43,54,.98),rgba(20,27,36,.98))!important;border:1px solid rgba(240,106,117,.22)!important;border-radius:15px!important;padding:16px 17px!important;box-shadow:0 10px 24px rgba(0,0,0,.16);min-height:112px}
[data-testid="stMetricLabel"]{color:#B8CBEA!important;font-weight:650!important}
[data-testid="stMetricValue"]{color:#fff!important;font-weight:800!important;font-size:clamp(22px,2vw,30px)!important}
[data-testid="stMetricDelta"]{color:#73E2B8!important}
.kpi-card{position:relative;overflow:hidden;min-height:132px;padding:15px 16px;border-radius:15px;background:linear-gradient(145deg,#3a202a,#202630);border:1px solid rgba(240,106,117,.28);box-shadow:0 9px 25px rgba(0,0,0,.20);transition:transform .2s ease}
.kpi-card:hover{transform:translateY(-2px)}
.kpi-card:before{content:"";position:absolute;left:0;right:0;top:0;height:3px;background:linear-gradient(90deg,#F06A75,#D62839)}
.kpi-card.gold:before{background:linear-gradient(90deg,#E7B65A,#FFDA72)}
.kpi-label{color:#C2D4F4;font-size:11px;font-weight:750;letter-spacing:.055em;text-transform:uppercase}
.kpi-value{color:#fff;font-size:28px;line-height:1.35;font-weight:800;margin:6px 0 2px}
.kpi-foot{color:#7FE3C0;font-size:11px;font-weight:650}
.kpi-foot.gold-text{color:#FFDA72}
[data-testid="stDataFrame"],[data-testid="stTable"]{background:rgba(12,35,83,.88);border:1px solid var(--line);border-radius:13px}
[data-baseweb="select"]>div,[data-baseweb="input"]>div,[data-baseweb="textarea"]>div{background:#1a222d!important;border-color:rgba(240,106,117,.24)!important;color:#fff!important}
[data-testid="stExpander"]{background:rgba(13,36,82,.82);border:1px solid var(--line);border-radius:13px}
div.stButton>button,div.stDownloadButton>button{border-radius:10px;border:1px solid rgba(240,106,117,.34);background:linear-gradient(110deg,#A91F31,#D62839);color:white;font-weight:700}
[data-testid="stCaptionContainer"],.stCaption{color:#A9BBDD!important}
.footer{text-align:center;color:#AEB7C4;padding:25px 0 8px;font-weight:800;letter-spacing:3px}
[data-testid="stTabs"] button{font-weight:700}
[data-testid="stDataFrame"]{border:1px solid rgba(240,106,117,.18);border-radius:12px}
hr{border-color:rgba(240,106,117,.16)!important}
.top-meta{display:flex;gap:9px;flex-wrap:wrap;align-items:center;color:#AEBBCD;font-size:11px;margin:-5px 0 16px}
.top-meta span{padding:5px 9px;border:1px solid rgba(240,106,117,.17);border-radius:99px;background:rgba(255,255,255,.025)}
*{font-variant-numeric:tabular-nums}
</style>
""", unsafe_allow_html=True)


def render_chart(fig, **kwargs):
    # Prevent duplicate keyword errors when callers also pass use_container_width.
    kwargs.pop("use_container_width", None)
    fig.update_layout(
        template="plotly_dark",
        paper_bgcolor="rgba(0,0,0,0)",
        plot_bgcolor="rgba(5,18,49,0.18)",
        font=dict(family="Inter, Arial, sans-serif", color="#DCE8FF", size=11),
        xaxis=dict(showgrid=True, gridcolor="rgba(151,180,235,.12)", zerolinecolor="rgba(151,180,235,.18)"),
        yaxis=dict(showgrid=True, gridcolor="rgba(151,180,235,.10)", zerolinecolor="rgba(151,180,235,.18)"),
        title_font=dict(color="#F8FAFC"),
        legend_font=dict(color="#CBD5E1"),
        margin=dict(l=12, r=12, t=24, b=12),
    )
    st.plotly_chart(fig, use_container_width=True, **kwargs)



@st.cache_resource
def get_engine():
    connection_url = URL.create(
        "mssql+pyodbc",
        query={
            "odbc_connect": (
                "DRIVER={ODBC Driver 17 for SQL Server};"
                "SERVER=.\\SQLEXPRESS;"
                "DATABASE=LinkedInAnalyticsDB;"
                "Trusted_Connection=yes;"
                "TrustServerCertificate=yes;"
            )
        },
    )
    return create_engine(connection_url, pool_pre_ping=True, fast_executemany=True)


@st.cache_data(ttl=300, show_spinner=False)
def get_table_names():
    inspector = inspect(get_engine())
    result = []
    for schema in inspector.get_schema_names():
        if schema.lower() in ("sys", "information_schema"):
            continue
        for table in inspector.get_table_names(schema=schema):
            result.append(f"{schema}.{table}")
    return result


@st.cache_data(ttl=300, show_spinner=False)
def get_schema_metadata():
    inspector = inspect(get_engine())
    items = []
    for schema in inspector.get_schema_names():
        if schema.lower() in ("sys", "information_schema"):
            continue
        for table in inspector.get_table_names(schema=schema):
            full_name = f"{schema}.{table}"
            try:
                columns = inspector.get_columns(table, schema=schema)
                fks = inspector.get_foreign_keys(table, schema=schema)
            except Exception:
                columns, fks = [], []
            for fk in fks:
                referred_schema = fk.get("referred_schema") or schema
                referred_table = fk.get("referred_table") or "?"
                local_cols = ", ".join(fk.get("constrained_columns") or [])
                remote_cols = ", ".join(fk.get("referred_columns") or [])
                items.append({
                    "Table": full_name,
                    "Column(s)": local_cols,
                    "Related table": f"{referred_schema}.{referred_table}",
                    "Related column(s)": remote_cols,
                    "Relationship": "Foreign key",
                })
    return items


@st.cache_data(ttl=300, show_spinner=False)
def get_table_columns(full_name):
    schema, table = full_name.split(".", 1)
    return inspect(get_engine()).get_columns(table, schema=schema)


@st.cache_data(ttl=300, show_spinner=False)
def load_table(full_name):
    schema, table = full_name.split(".", 1)
    # Identifiers are escaped using SQL Server bracket quoting.
    safe_schema = schema.replace("]", "]]")
    safe_table = table.replace("]", "]]")
    query = f"SELECT * FROM [{safe_schema}].[{safe_table}]"
    with get_engine().connect() as conn:
        return pd.read_sql(text(query), conn)


def clean_frame(df):
    if df.empty:
        return df
    out = df.copy()
    out.columns = [str(c) for c in out.columns]
    for col in out.columns:
        if out[col].dtype == "object":
            # Convert date-looking text only when pandas can parse a meaningful share.
            if any(token in col.lower() for token in ("date", "created", "posted", "time")):
                parsed = pd.to_datetime(out[col], errors="coerce")
                if parsed.notna().mean() >= 0.5:
                    out[col] = parsed
    return out


def fmt_num(value):
    try:
        return f"{float(value):,.0f}"
    except Exception:
        return "—"


def extract_skill_items(value):
    """Normalize skill text and discard job-description sentences."""
    if pd.isna(value):
        return []
    raw = str(value).strip()
    if not raw:
        return []
    raw = re.sub(r"(?i)^\\s*this\\s+position\\s+requires\\s+the\\s+following\\s+skills\\s*[:：-]?\\s*", "", raw)
    raw = re.sub(r"(?i)^\\s*(required\\s+)?skills\\s*[:：-]?\\s*", "", raw)
    descriptive_starts = (
        "as a ", "this position", "the role", "the successful candidate",
        "you will ", "we are ", "responsibilities include", "job description",
        "about the role", "the principal point", "in this role"
    )
    if raw.lower().startswith(descriptive_starts) and not re.search(r"[,;|/\\n]", raw):
        return []
    parts = re.split(r"[,;|/\\n•·]+", raw)
    result = []
    blocked = ("this position", "as a ", "you will", "the role", "responsibilities",
               "the successful", "we are", "job description", "in this role")
    for part in parts:
        item = re.sub(r"^\\s*[-*•]+\\s*", "", part).strip(" .:;|-/\\t")
        if not item or len(item) > 45 or len(item.split()) > 6:
            continue
        if item.lower().startswith(blocked) or re.search(r"[.!?]", item):
            continue
        if re.search(r"[A-Za-z0-9]", item):
            result.append(item)
    return result


def numeric_columns(df):
    return list(df.select_dtypes(include="number").columns)


def date_columns(df):
    return [c for c in df.columns if pd.api.types.is_datetime64_any_dtype(df[c])]


def category_columns(df):
    return [c for c in df.columns if (
        pd.api.types.is_object_dtype(df[c]) or
        isinstance(df[c].dtype, pd.CategoricalDtype) or
        pd.api.types.is_bool_dtype(df[c])
    ) and df[c].nunique(dropna=True) <= 100]


def show_connection_help(error):
    st.error("تعذر الاتصال بقاعدة البيانات أو قراءة الجداول.")
    st.code(str(error))
    st.markdown("""
    **راجع الإعدادات التالية:**
    - SQL Server يعمل على `.\\SQLEXPRESS`.
    - اسم قاعدة البيانات `LinkedInAnalyticsDB`.
    - تعريف ODBC Driver 17 for SQL Server مثبت.
    - حساب Windows الحالي لديه صلاحية الدخول إلى قاعدة البيانات.
    """)



# -------------------- FIXED BUSINESS DASHBOARDS --------------------
# These dashboards use explicit core-table sources and job-grain calculations.
# The original exploratory workspace below is retained for advanced use.

@st.cache_data(ttl=300, show_spinner=False)
def load_postings_dashboard():
    q = """
    SELECT job_id, company_id, company_name, title, location, views, applies,
           remote_allowed, sponsored, normalized_salary, min_salary, med_salary,
           max_salary, currency, pay_period, compensation_type,
           formatted_work_type, work_type, formatted_experience_level,
           listed_time_datetime_utc, listed_time
    FROM core.postings
    """
    with get_engine().connect() as conn:
        return pd.read_sql(text(q), conn)

@st.cache_data(ttl=300, show_spinner=False)
def load_companies_dashboard():
    q = """
    SELECT company_id, name, country, state, city, company_size
    FROM core.companies
    """
    with get_engine().connect() as conn:
        return pd.read_sql(text(q), conn)

@st.cache_data(ttl=300, show_spinner=False)
def load_salaries_dashboard():
    q = """
    SELECT salary_id, job_id, min_salary, med_salary, max_salary,
           pay_period, currency, compensation_type
    FROM core.salaries
    WHERE job_id IS NOT NULL
    """
    with get_engine().connect() as conn:
        return pd.read_sql(text(q), conn)

@st.cache_data(ttl=300, show_spinner=False)
def load_skills_dashboard():
    q = """
    SELECT js.job_id, js.skill_abr, s.skill_name
    FROM core.job_skills AS js
    LEFT JOIN core.skills AS s ON s.skill_abr = js.skill_abr
    """
    with get_engine().connect() as conn:
        return pd.read_sql(text(q), conn)

@st.cache_data(ttl=300, show_spinner=False)
def load_quality_dashboard():
    q = """
    SELECT
      (SELECT COUNT_BIG(*) FROM core.postings) AS total_postings,
      (SELECT COUNT_BIG(*) FROM core.companies) AS total_companies,
      (SELECT COUNT_BIG(*) FROM core.salaries) AS salary_records,
      (SELECT COUNT_BIG(*) FROM core.job_skills) AS job_skill_links,
      (SELECT COUNT_BIG(*) FROM core.job_industries) AS job_industry_links,
      (SELECT COUNT_BIG(*) FROM exceptions.benefits_orphan) AS benefits_orphans,
      (SELECT COUNT_BIG(*) FROM exceptions.job_industries_orphan) AS industry_orphans,
      (SELECT COUNT_BIG(*) FROM exceptions.job_skills_orphan) AS skill_orphans,
      (SELECT COUNT_BIG(*) FROM exceptions.salaries_orphan) AS salary_orphans
    """
    with get_engine().connect() as conn:
        return pd.read_sql(text(q), conn).iloc[0].to_dict()

def apply_posting_filters(frame, key_prefix):
    data = frame.copy()
    date_col = "listed_time_datetime_utc"
    data[date_col] = pd.to_datetime(data[date_col], errors="coerce", utc=True).dt.tz_convert(None)
    valid_dates = data[date_col].dropna()
    with st.sidebar.expander("Global dashboard filters", expanded=True):
        if not valid_dates.empty:
            d1, d2 = valid_dates.min().date(), valid_dates.max().date()
            selected_range = st.date_input("Posting date range", value=(d1, d2), min_value=d1, max_value=d2, key=f"{key_prefix}_dates")
            if isinstance(selected_range, tuple) and len(selected_range) == 2:
                data = data[data[date_col].dt.date.between(selected_range[0], selected_range[1])]
        work_col = "formatted_work_type" if "formatted_work_type" in data.columns else "work_type"
        if work_col in data.columns:
            vals = sorted(data[work_col].dropna().astype(str).unique().tolist())
            chosen = st.multiselect("Work type", vals, key=f"{key_prefix}_work")
            if chosen:
                data = data[data[work_col].astype(str).isin(chosen)]
        exp_col = "formatted_experience_level"
        if exp_col in data.columns:
            vals = sorted(data[exp_col].dropna().astype(str).unique().tolist())
            chosen = st.multiselect("Experience level", vals, key=f"{key_prefix}_exp")
            if chosen:
                data = data[data[exp_col].astype(str).isin(chosen)]
    return data

def metric_row(items):
    cols = st.columns(len(items))
    for col, (label, value, help_text) in zip(cols, items):
        col.metric(label, value, help=help_text)

def chart_layout(fig, height=350):
    fig.update_layout(template="plotly_dark", paper_bgcolor="rgba(0,0,0,0)",
                      plot_bgcolor="rgba(10,16,25,.25)", height=height,
                      margin=dict(l=15, r=18, t=38, b=18),
                      font=dict(color="#E7EDF7", family="Inter, Arial"))
    return fig

def render_executive_dashboard():
    st.markdown("## Executive Overview")
    st.caption("Job-market performance · Posting-level KPIs · Live SQL Server data")
    p = apply_posting_filters(load_postings_dashboard(), "exec")
    companies = load_companies_dashboard()
    matched = p[p["company_id"].notna()][["company_id"]].drop_duplicates().merge(
        companies[["company_id"]].drop_duplicates(), on="company_id", how="inner")
    jobs = len(p)
    views = pd.to_numeric(p["views"], errors="coerce").fillna(0).sum()
    applies = pd.to_numeric(p["applies"], errors="coerce").fillna(0).sum()
    rate = (applies / views * 100) if views else 0
    remote = int((pd.to_numeric(p["remote_allowed"], errors="coerce") == 1).sum())
    sponsored = int((pd.to_numeric(p["sponsored"], errors="coerce") == 1).sum())
    metric_row([
        ("Job Postings", f"{jobs:,}", "Posting records after dashboard filters"),
        ("Matched Companies", f"{len(matched):,}", "Distinct company IDs matched to core.companies"),
        ("Total Views", f"{views:,.0f}", "NULL views treated as zero for summation"),
        ("Applications", f"{applies:,.0f}", "NULL applies treated as zero for summation"),
        ("Application / View", f"{rate:.2f}%", "Total applications divided by total views"),
        ("Remote Allowed", f"{remote:,}", "remote_allowed = 1 only; not inferred from text"),
    ])
    st.divider()
    left, right = st.columns(2)
    with left:
        st.markdown("#### Job postings over time")
        trend = p.dropna(subset=["listed_time_datetime_utc"]).copy()
        if not trend.empty:
            trend["Date"] = trend["listed_time_datetime_utc"].dt.date
            trend = trend.groupby("Date").size().reset_index(name="Postings")
            fig = px.line(trend, x="Date", y="Postings", markers=True, color_discrete_sequence=[CYAN])
            render_chart(chart_layout(fig, 360))
        else:
            st.info("No valid posting dates in the selected range.")
    with right:
        st.markdown("#### Views vs applications")
        comparison = pd.DataFrame({"Metric": ["Views", "Applications"], "Count": [views, applies]})
        fig = px.bar(comparison, x="Metric", y="Count", text_auto=".3s", color="Metric",
                     color_discrete_map={"Views": CYAN, "Applications": BLUE})
        fig.update_layout(showlegend=False)
        render_chart(chart_layout(fig, 360))
    left, right = st.columns(2)
    with left:
        st.markdown("#### Work type distribution")
        col = "formatted_work_type" if "formatted_work_type" in p.columns else "work_type"
        if col in p.columns:
            d = p[col].fillna("Unknown").astype(str).value_counts().head(10).rename_axis("Work type").reset_index(name="Postings")
            render_chart(chart_layout(px.pie(d, names="Work type", values="Postings", hole=.58), 340))
    with right:
        st.markdown("#### Experience level")
        col = "formatted_experience_level"
        if col in p.columns:
            d = p[col].fillna("Unknown").astype(str).value_counts().head(10).rename_axis("Experience").reset_index(name="Postings")
            fig = px.bar(d.sort_values("Postings"), x="Postings", y="Experience", orientation="h", color_discrete_sequence=[BLUE])
            render_chart(chart_layout(fig, 340))
    st.caption(f"Sponsored postings in current selection: {sponsored:,}. Data period is limited to the source dates; no year-over-year comparison is implied.")

def render_hiring_dashboard():
    st.markdown("## Hiring & Companies")
    st.caption("Company-level hiring activity · Engagement · Work arrangement")
    p = apply_posting_filters(load_postings_dashboard(), "hire")
    companies = load_companies_dashboard()
    joined = p[p["company_id"].notna()].merge(companies, on="company_id", how="inner", suffixes=("", "_company"))
    counts = joined.groupby(["company_id", "name"], dropna=False).agg(
        Postings=("job_id", "nunique"), Views=("views", "sum"), Applications=("applies", "sum")
    ).reset_index()
    metric_row([
        ("Companies with matched jobs", f"{counts['company_id'].nunique():,}", "Company IDs successfully matched to core.companies"),
        ("Jobs with company link", f"{joined['job_id'].nunique():,}", "Jobs with a valid company record"),
        ("Jobs missing company", f"{p['company_id'].isna().sum():,}", "NULL company_id; excludes the single unmatched non-NULL ID"),
        ("Avg applications / job", f"{pd.to_numeric(joined['applies'], errors='coerce').mean():.2f}" if joined['applies'].notna().any() else "—", "Mean of non-null posting application counts"),
    ])
    left, right = st.columns(2)
    with left:
        st.markdown("#### Top companies by job postings")
        top = counts.sort_values("Postings", ascending=False).head(15).sort_values("Postings")
        fig = px.bar(top, x="Postings", y="name", orientation="h", color_discrete_sequence=[BLUE])
        fig.update_layout(yaxis_title="Company", xaxis_title="Unique job postings")
        render_chart(chart_layout(fig, 470))
    with right:
        st.markdown("#### Hiring activity by company size")
        if "company_size" in joined.columns:
            size = joined["company_size"].fillna("Unknown").astype(str).value_counts().rename_axis("Company size").reset_index(name="Job postings")
            render_chart(chart_layout(px.bar(size, x="Company size", y="Job postings", color_discrete_sequence=[CYAN]), 470))
    st.markdown("#### Company performance table")
    st.dataframe(counts.sort_values(["Postings", "Applications"], ascending=False).head(100), use_container_width=True, hide_index=True)
    st.download_button("Download company performance CSV", counts.to_csv(index=False).encode("utf-8-sig"), "company_hiring_performance.csv", "text/csv")

def render_skills_salary_dashboard():
    st.markdown("## Skills & Salary Intelligence")
    st.caption("Demanded skills and compensation · Salary comparisons stay separated by currency and pay period")
    p = apply_posting_filters(load_postings_dashboard(), "skillsalary")
    skills = load_skills_dashboard()
    filtered_ids = set(p["job_id"].dropna().tolist())
    skills = skills[skills["job_id"].isin(filtered_ids)].copy()
    skills["Skill"] = skills["skill_name"].fillna(skills["skill_abr"]).astype(str)
    skill_counts = skills.groupby("Skill")["job_id"].nunique().sort_values(ascending=False).head(20).reset_index(name="Jobs requiring skill")
    salaries = load_salaries_dashboard()
    salaries = salaries[salaries["job_id"].isin(filtered_ids)].copy()
    metric_row([
        ("Unique skills", f"{skills['Skill'].nunique():,}", "Distinct skill labels in filtered job-skill links"),
        ("Job-skill links", f"{len(skills):,}", "Relationship rows; duplicate pairs were previously tested"),
        ("Jobs with salary record", f"{salaries['job_id'].nunique():,}", "Distinct filtered jobs represented in core.salaries"),
        ("Salary records", f"{len(salaries):,}", "Salary records in selected job population"),
    ])
    left, right = st.columns([1.15, 1])
    with left:
        st.markdown("#### Most demanded skills")
        if not skill_counts.empty:
            fig = px.bar(skill_counts.sort_values("Jobs requiring skill"), x="Jobs requiring skill", y="Skill", orientation="h", color_discrete_sequence=[CYAN])
            render_chart(chart_layout(fig, 520))
        else:
            st.info("No skill links found for the selected job filters.")
    with right:
        st.markdown("#### Salary distribution by currency and pay period")
        if not salaries.empty:
            summary = salaries.groupby(["currency", "pay_period"], dropna=False).agg(
                Records=("salary_id", "count"), Median_salary=("med_salary", "median")
            ).reset_index().sort_values("Records", ascending=False)
            st.dataframe(summary, use_container_width=True, hide_index=True)
            st.caption("Do not compare or combine median salary values across different currencies or pay periods.")
        else:
            st.info("No salary records for the selected jobs.")
    st.markdown("#### Experience level distribution")
    exp = p["formatted_experience_level"].fillna("Unknown").astype(str).value_counts().rename_axis("Experience").reset_index(name="Postings")
    fig = px.bar(exp, x="Experience", y="Postings", color_discrete_sequence=[BLUE])
    render_chart(chart_layout(fig, 320))
    if not salaries.empty:
        st.markdown("#### Salary detail by currency / period")
        st.dataframe(salaries.sort_values("max_salary", ascending=False).head(100), use_container_width=True, hide_index=True)

def render_quality_dashboard():
    st.markdown("## Data Quality & Explorer")
    st.caption("Source integrity · Missing values · Exception records · Read-only inspection")
    q = load_quality_dashboard()
    metric_row([
        ("Job postings", f"{int(q['total_postings']):,}", "core.postings row count"),
        ("Companies", f"{int(q['total_companies']):,}", "core.companies row count"),
        ("Salary records", f"{int(q['salary_records']):,}", "core.salaries row count"),
        ("Job-skill links", f"{int(q['job_skill_links']):,}", "core.job_skills row count"),
    ])
    st.markdown("#### Exception records")
    exc = pd.DataFrame([
        {"Exception table":"benefits_orphan", "Records":int(q["benefits_orphans"])},
        {"Exception table":"job_industries_orphan", "Records":int(q["industry_orphans"])},
        {"Exception table":"job_skills_orphan", "Records":int(q["skill_orphans"])},
        {"Exception table":"salaries_orphan", "Records":int(q["salary_orphans"])},
    ])
    a,b = st.columns([1,1])
    with a:
        st.dataframe(exc, use_container_width=True, hide_index=True)
    with b:
        render_chart(chart_layout(px.bar(exc, x="Exception table", y="Records", color_discrete_sequence=[BLUE]), 320))
    st.markdown("#### Posting-level missingness")
    p = load_postings_dashboard()
    quality = pd.DataFrame({"Column":p.columns, "Missing":p.isna().sum().values,
                            "Missing %":(p.isna().mean().values*100).round(2),
                            "Distinct values":p.nunique(dropna=True).values})
    st.dataframe(quality.sort_values("Missing %", ascending=False), use_container_width=True, hide_index=True)
    st.markdown("#### Posting explorer")
    search = st.text_input("Search job title, company or location", key="quality_job_search")
    view = p.copy()
    if search:
        mask = view[["title", "company_name", "location"]].fillna("").astype(str).apply(lambda c: c.str.contains(re.escape(search), case=False, na=False)).any(axis=1)
        view = view[mask]
    st.dataframe(view.head(500), use_container_width=True, hide_index=True)
    st.caption(f"Showing up to 500 of {len(view):,} matching posting records. Source tables are not modified.")


st.markdown("""
<div class="hero">
  <div class="linkedin-mark">in</div>
  <div style="flex:1"><h1>LinkedIn Data Analytics</h1>
  <p>BUSINESS INTELLIGENCE PORTAL · HIRING MARKET · SKILLS · COMPENSATION</p></div>
  <div style="text-align:right;min-width:125px"><div style="font-size:10px;letter-spacing:.14em;color:#F5A0A8;font-weight:800">POWERED BY</div><div style="font-size:17px;letter-spacing:.16em;color:#fff;font-weight:800">D.A. HEMA</div></div>
</div>
""", unsafe_allow_html=True)

with st.sidebar:
    st.markdown(
        '<div class="brand-lockup"><div class="brand-name">DA.HEMA BI PORTAL</div>'
        '<span class="brand-pill">v3.1 · TREK INSPIRED · LIVE SQL</span></div>',
        unsafe_allow_html=True,
    )
    st.markdown("## 📊 Workspace")
    page = st.radio(
        "Navigation",
        [
            "01 · Executive Overview",
            "02 · Hiring & Companies",
            "03 · Skills & Salary",
            "04 · Data Quality",
            "Command Center",
            "Hiring Market",
            "Skills Intelligence",
            "Salary Analysis",
            "Company Insights",
            "Data Sources",
            "Data Explorer",
            "Data Quality",
            "Data Modeling",
            "Chart Studio",
            "Dashboard Builder",
            "Reports & Export",
            "AI Insights",
            "Methodology",
        ],
        label_visibility="collapsed",
    )
    st.divider()
    st.caption("🗄️ SQL Server · LinkedInAnalyticsDB")
    if st.button("🔄 Refresh data", use_container_width=True):
        st.cache_data.clear()
        st.session_state["last_refresh"] = datetime.now().strftime("%d %b %Y · %H:%M")
        st.rerun()
    st.caption(f"🕒 Updated: {st.session_state.get('last_refresh', 'First load')}")

try:
    tables = get_table_names()
except Exception as exc:
    show_connection_help(exc)
    st.stop()

if not tables:
    st.warning("تم الاتصال بقاعدة البيانات، لكن لم يتم العثور على جداول قابلة للعرض.")
    st.stop()

if page == "01 · Executive Overview":
    try:
        render_executive_dashboard()
    except Exception as exc:
        show_connection_help(exc)
    st.markdown('<div class="footer">D.A. HEMA</div>', unsafe_allow_html=True)
    st.stop()
elif page == "02 · Hiring & Companies":
    try:
        render_hiring_dashboard()
    except Exception as exc:
        show_connection_help(exc)
    st.markdown('<div class="footer">D.A. HEMA</div>', unsafe_allow_html=True)
    st.stop()
elif page == "03 · Skills & Salary":
    try:
        render_skills_salary_dashboard()
    except Exception as exc:
        show_connection_help(exc)
    st.markdown('<div class="footer">D.A. HEMA</div>', unsafe_allow_html=True)
    st.stop()
elif page == "04 · Data Quality":
    try:
        render_quality_dashboard()
    except Exception as exc:
        show_connection_help(exc)
    st.markdown('<div class="footer">D.A. HEMA</div>', unsafe_allow_html=True)
    st.stop()

# Prefer a fact-like postings table or analytical view; avoid bridge/lookup tables by default.
def table_score(name):
    n = name.lower()
    score = 0
    if "vw" in n or "view" in n or "analytics" in n:
        score += 7
    if "posting" in n or "job_post" in n or "jobposting" in n:
        score += 12
    if "job" in n:
        score += 4
    if any(x in n for x in ("bridge", "job_skills", "job_industries", "lookup", "mapping")):
        score -= 15
    if any(x in n for x in ("skill", "industry", "company_industries")):
        score -= 4
    return score

default_table = max(tables, key=table_score)

with st.sidebar:
    selected_table = st.selectbox(
        "Main dataset",
        tables,
        index=tables.index(default_table),
        help="اختار الجدول الأساسي الذي تريد تحليله.",
    )

try:
    with st.spinner("Loading dataset..."):
        df = clean_frame(load_table(selected_table))
except Exception as exc:
    show_connection_help(exc)
    st.stop()

if df.empty:
    st.warning(f"الجدول `{selected_table}` موجود لكنه لا يحتوي على بيانات.")
    st.stop()

# Global filters
dates = date_columns(df)
cats = category_columns(df)
nums = numeric_columns(df)
filtered = df.copy()

with st.sidebar:
    st.divider()
    with st.expander("⚙ Filters", expanded=True):
        if st.button("Reset filters", use_container_width=True):
            for key in ("filter_date_range", "filter_date_col", "filter_category", "filter_values"):
                st.session_state.pop(key, None)
            st.rerun()
        active_filter_count = 0
        if dates:
            date_col = st.selectbox("Date field", dates, key="filter_date_col")
            valid_dates = pd.to_datetime(df[date_col], errors="coerce").dropna()
            if not valid_dates.empty:
                min_d = valid_dates.min().date()
                max_d = valid_dates.max().date()
                chosen = st.date_input(
                    "Date range", value=(min_d, max_d), min_value=min_d, max_value=max_d,
                    key="filter_date_range"
                )
                if isinstance(chosen, tuple) and len(chosen) == 2:
                    start_d, end_d = chosen
                    date_values = pd.to_datetime(filtered[date_col], errors="coerce")
                    filtered = filtered[date_values.dt.date.between(start_d, end_d)]
                    if start_d != min_d or end_d != max_d:
                        active_filter_count += 1
        filterable_cats = [c for c in cats if filtered[c].nunique(dropna=True) <= 100]
        chosen_cat = st.selectbox("Category filter", ["All"] + filterable_cats, key="filter_category") if filterable_cats else "All"
        if chosen_cat != "All":
            vals = sorted(filtered[chosen_cat].dropna().astype(str).unique().tolist())
            chosen_vals = st.multiselect("Values", vals, default=[], key="filter_values")
            if chosen_vals:
                filtered = filtered[filtered[chosen_cat].astype(str).isin(chosen_vals)]
                active_filter_count += 1
        if not dates and not filterable_cats:
            st.caption("No date or low-cardinality category fields were found in this table.")
        st.caption(f"Active filters: {active_filter_count}")

    st.markdown(
        f'<span class="status-pill">● SQL SERVER CONNECTED · LinkedInAnalyticsDB</span> '
        f'<span class="brand-pill">TABLE · {selected_table}</span> '
        f'<span class="brand-pill">FULL DATASET · LIVE SQL</span>',
        unsafe_allow_html=True,
    )
st.markdown(f'<div class="top-meta"><span>● LIVE SQL DATA</span><span>TABLE · {selected_table}</span><span>{len(filtered):,} ROWS</span><span>{len(df.columns):,} COLUMNS</span><span>UPDATED · {st.session_state.get("last_refresh", "SESSION LOAD")}</span></div>', unsafe_allow_html=True)

# Dynamic column identification
lower_map = {c.lower(): c for c in df.columns}
def find_col(keywords):
    for col in df.columns:
        if any(k in col.lower() for k in keywords):
            return col
    return None

title_col = find_col(["title", "job_title", "position"])
company_col = find_col(["company_name", "company"])
location_col = find_col(["location", "city", "country"])
skill_col = find_col(["skill_name", "skill"])
salary_col = find_col(["salary", "compensation", "pay"])
experience_col = find_col(["experience", "seniority", "level"])
date_col_main = dates[0] if dates else None

table_lower = selected_table.lower()
is_bridge = any(token in table_lower for token in ("job_skills", "job_industries", "bridge", "mapping")) or (
    len(df.columns) <= 4 and any("id" in c.lower() for c in df.columns)
)
is_lookup = any(token in table_lower for token in ("skills", "industries", "lookup", "dimension", "dim_")) and not is_bridge
table_kind = "Bridge / relationship table" if is_bridge else ("Lookup / dimension table" if is_lookup else "Fact / analytical table")

def show_table_context():
    st.info(
        f"**Detected table type: {table_kind}.** "
        + ("This table links records through IDs. Showing the most frequent available codes and relationship columns instead of job-level KPIs."
           if is_bridge else
           "Metrics and charts are based only on columns available in this selected table.")
    )
    st.caption("Available columns: " + " · ".join(map(str, df.columns.tolist())))

def show_top_available_categories(frame, limit=15):
    candidates = [c for c in frame.columns if frame[c].nunique(dropna=True) <= 250]
    if not candidates:
        st.info("This table has no low-cardinality category/code column to rank.")
        return
    preferred_cols = [c for c in candidates if any(x in c.lower() for x in ("industry", "skill", "category", "type", "status", "code", "name"))]
    col = preferred_cols[0] if preferred_cols else candidates[0]
    counts = frame[col].fillna("Unknown").astype(str).value_counts().head(limit).reset_index()
    counts.columns = [col, "Records"]
    st.markdown(f"#### Top {col} values")
    fig = px.bar(counts, x="Records", y=col, orientation="h", color="Records",
                 color_continuous_scale=[NAVY, BLUE, CYAN])
    fig.update_layout(coloraxis_showscale=False, height=420)
    render_chart(fig, use_container_width=True)
    st.dataframe(counts, use_container_width=True, hide_index=True)

if page == "Command Center":
    st.subheader("Executive Overview")

    # Context indicators are calculated from the loaded sample, not extrapolated to the full database.
    total_rows = len(filtered)
    company_count = filtered[company_col].nunique() if company_col else None
    location_count = filtered[location_col].nunique() if location_col else None
    missing_rate = (filtered.isna().sum().sum() / max(1, filtered.size)) * 100
    jobs_per_company = (total_rows / company_count) if company_count else None

    remote_count = int(filtered[location_col].astype(str).str.contains(r"remote|work from home", case=False, na=False).sum()) if location_col else None
    remote_share = (remote_count / max(1, total_rows) * 100) if remote_count is not None else None
    salary_values = pd.to_numeric(filtered[salary_col], errors="coerce").dropna() if salary_col else pd.Series(dtype=float)
    avg_salary = float(salary_values.mean()) if not salary_values.empty else None
    latest_date = pd.to_datetime(filtered[date_col_main], errors="coerce").max() if date_col_main else pd.NaT
    kpis = [
        ("▦", "TOTAL RECORDS", fmt_num(total_rows), f"{missing_rate:.1f}% missing cells", False),
        ("▤", "COMPANIES", fmt_num(company_count) if company_count is not None else "N/A",
         f"Avg {jobs_per_company:.1f} records / company" if jobs_per_company is not None else "Company field unavailable", False),
        ("⌖", "LOCATIONS", fmt_num(location_count) if location_count is not None else "N/A",
         "Unique locations in selected data" if location_count is not None else "Location field unavailable", False),
        ("◉", "REMOTE SHARE", f"{remote_share:.1f}%" if remote_share is not None else "N/A",
         f"{remote_count:,} remote mentions" if remote_count is not None else "Location field unavailable", True),
        ("$", "AVG. SALARY", f"{avg_salary:,.0f}" if avg_salary is not None else "N/A",
         f"{len(salary_values):,} valid salary values" if avg_salary is not None else "Salary field unavailable", True),
        ("▥", "LAST POSTING", latest_date.strftime("%d %b %Y") if pd.notna(latest_date) else "N/A",
         f"{len(filtered.columns):,} fields in dataset", False),
    ]
    cols = st.columns(3)
    for idx, item in enumerate(kpis):
        icon, label, value, foot, gold = item
        foot_class = "kpi-foot gold-text" if gold else "kpi-foot"
        card_class = "kpi-card gold" if gold else "kpi-card"
        with cols[idx % 3]:
            st.markdown(
                f'<div class="{card_class}"><div class="kpi-label">{icon} &nbsp;{label}</div>'
                f'<div class="kpi-value">{value}</div><div class="{foot_class}">{foot}</div></div>',
                unsafe_allow_html=True,
            )

    left, right = st.columns(2)
    with left:
        st.markdown("#### Dataset profile")
        profile_values = [
            ("Rows", len(filtered)),
            ("Columns", len(filtered.columns)),
            ("Duplicate rows", int(filtered.duplicated().sum())),
            ("Missing cells", int(filtered.isna().sum().sum())),
        ]
        max_value = max([v for _, v in profile_values] + [1])
        for metric_name, metric_value in profile_values:
            pct = min(100, (metric_value / max_value) * 100)
            st.markdown(
                f'<div style="margin:10px 0 13px">'
                f'<div style="display:flex;justify-content:space-between;color:#CBD5E1;font-size:12px;margin-bottom:5px">'
                f'<span>{metric_name}</span><b style="color:#F8FAFC">{metric_value:,}</b></div>'
                f'<div style="height:7px;background:#1E293B;border-radius:99px;overflow:hidden">'
                f'<div style="width:{pct:.1f}%;height:7px;background:linear-gradient(90deg,#1D4ED8,#38BDF8);border-radius:99px"></div>'
                f'</div></div>',
                unsafe_allow_html=True,
            )

    with right:
        st.markdown("#### Records by category")
        # Prefer meaningful employment/experience dimensions over company names or arbitrary first columns.
        preferred_category = None
        for token in ("work_type", "work type", "employment_type", "employment type",
                      "experience_level", "experience level", "seniority", "job_type", "job type"):
            preferred_category = next((c for c in filtered.columns if token in c.lower()), None)
            if preferred_category:
                break
        if preferred_category is None and cats:
            candidates = [c for c in cats if filtered[c].nunique(dropna=True) > 1]
            preferred_category = candidates[0] if candidates else None

        if preferred_category:
            counts = (filtered[preferred_category].fillna("Unknown").astype(str)
                      .value_counts().head(10).sort_values().reset_index())
            counts.columns = [preferred_category, "Records"]
            if counts[preferred_category].nunique() <= 5:
                fig = px.pie(counts, names=preferred_category, values="Records", hole=.58,
                             color_discrete_sequence=["#38BDF8", "#2563EB", "#0EA5E9", "#F59E0B", "#64748B"])
                fig.update_traces(textposition="inside", textinfo="percent+label")
                fig.update_layout(showlegend=True, height=330, margin=dict(l=8,r=8,t=8,b=8))
            else:
                counts["Share"] = counts["Records"] / max(1, counts["Records"].sum()) * 100
                counts["Label"] = counts.apply(lambda row: f'{row["Records"]:,} · {row["Share"]:.1f}%', axis=1)
                fig = px.bar(counts, x="Records", y=preferred_category, orientation="h",
                             text="Label", color_discrete_sequence=["#38BDF8"])
                fig.update_traces(textposition="outside", cliponaxis=False,
                                  hovertemplate="%{y}<br>Records: %{x:,}<br>%{customdata[0]:.1f}%<extra></extra>",
                                  customdata=counts[["Share"]].to_numpy())
                fig.update_layout(showlegend=False, height=330, margin=dict(l=18,r=78,t=12,b=12),
                                  xaxis=dict(automargin=True), yaxis=dict(title="", automargin=True))
            render_chart(fig, use_container_width=True)
            st.caption(f"Distribution by {preferred_category} · selected table")
        else:
            st.info("No suitable Work Type or Experience Level field was found. Available columns: " +
                    ", ".join(map(str, filtered.columns[:12])))

    show_table_context()
    if date_col_main:
        st.markdown("#### Records over time")
        trend_controls = st.columns([1, 1, 2])
        granularity = trend_controls[0].selectbox("Time grain", ["Weekly", "Monthly", "Daily"], index=0, key="cc_time_grain")
        trend_mode = trend_controls[1].selectbox("Metric", ["Cumulative", "Period records"], index=0, key="cc_trend_mode")
        trend_controls[2].caption("Trend is calculated from the currently selected table and active filters.")
        trend = filtered.dropna(subset=[date_col_main]).copy()
        trend["_date"] = pd.to_datetime(trend[date_col_main], errors="coerce")
        trend = trend.dropna(subset=["_date"])
        if granularity == "Weekly":
            trend["_period"] = trend["_date"].dt.to_period("W").dt.start_time
            date_format = "%d %b %Y"
        elif granularity == "Monthly":
            trend["_period"] = trend["_date"].dt.to_period("M").dt.start_time
            date_format = "%b %Y"
        else:
            trend["_period"] = trend["_date"].dt.floor("D")
            date_format = "%d %b"
        trend = trend.groupby("_period").size().reset_index(name="Period records").sort_values("_period")
        trend["Cumulative"] = trend["Period records"].cumsum()
        y_metric = "Cumulative" if trend_mode == "Cumulative" else "Period records"
        fig = px.line(trend, x="_period", y=y_metric, markers=True)
        fig.update_traces(line_color=BLUE, marker_color=CYAN, line_width=3,
                          marker=dict(size=6),
                          hovertemplate="%{x|%d %b %Y}<br>" + y_metric + ": %{y:,}<extra></extra>")
        fig.update_layout(title=f"{trend_mode} Job Postings · {granularity}",
                          xaxis_title="Date", yaxis_title="Job postings", height=390,
                          margin=dict(l=18,r=24,t=58,b=28),
                          xaxis=dict(automargin=True, tickformat=date_format, nticks=9, tickangle=0,
                                     showspikes=True, spikemode="across", spikesnap="cursor"),
                          yaxis=dict(automargin=True, separatethousands=True),
                          hovermode="x unified")
        render_chart(fig, use_container_width=True, config={"displaylogo": False, "modeBarButtonsToRemove": ["lasso2d", "select2d"]})
        with st.expander("View trend data"):
            st.dataframe(trend.rename(columns={"_period":"Period"}), use_container_width=True, hide_index=True)
    else:
        st.info("No recognized date column is available for the time-series analysis.")

elif page == "Hiring Market":
    st.subheader("💼 Hiring Market")
    st.caption("Workspace / Hiring Market")
    hiring_total = len(filtered)
    hiring_titles = filtered[title_col].nunique() if title_col else 0
    hiring_remote = (filtered[location_col].astype(str).str.contains("remote", case=False, na=False).sum()
                     if location_col else 0)
    hk1, hk2, hk3 = st.columns(3)
    hk1.metric("📌 Job postings", fmt_num(hiring_total))
    hk2.metric("🏷️ Unique job titles", fmt_num(hiring_titles))
    hk3.metric("🌐 Remote mentions", fmt_num(hiring_remote))
    if title_col:
        top = filtered[title_col].fillna("Unknown").astype(str).value_counts().head(15).reset_index()
        top.columns = ["Job title", "Postings"]
        fig = px.bar(top, x="Postings", y="Job title", orientation="h", color="Postings",
                     color_continuous_scale=[NAVY, BLUE, CYAN])
        fig.update_layout(coloraxis_showscale=False, height=500)
        render_chart(fig, use_container_width=True)
    else:
        if is_bridge or is_lookup:
            show_top_available_categories(filtered)
        else:
            st.info("لم أتعرف تلقائيًا على عمود المسمى الوظيفي في الجدول المختار. راجع الأعمدة المتاحة أدناه.")
            st.caption("Available columns: " + ", ".join(map(str, filtered.columns)))
    if is_bridge:
        show_table_context()
    a, b = st.columns(2)
    with a:
        if location_col:
            loc = filtered[location_col].fillna("Unknown").astype(str).value_counts().head(12).reset_index()
            loc.columns = ["Location", "Records"]
            location_fig = px.bar(loc, x="Records", y="Location", orientation="h",
                                  color_discrete_sequence=[CYAN])
            location_fig.update_layout(showlegend=False, margin=dict(l=18,r=22,t=20,b=14),
                                       xaxis=dict(automargin=True), yaxis=dict(automargin=True))
            render_chart(location_fig, use_container_width=True)
    with b:
        if experience_col:
            exp = filtered[experience_col].fillna("Unknown").astype(str).value_counts().reset_index()
            exp.columns = ["Experience", "Records"]
            render_chart(px.pie(exp, names="Experience", values="Records", hole=.58),
                            use_container_width=True)


elif page == "Skills Intelligence":
    st.subheader("🧠 Skills Intelligence")
    st.caption("Workspace / Skills Intelligence")
    if skill_col:
        skill_items = (
            filtered[skill_col].dropna().apply(extract_skill_items)
            .explode().dropna().astype(str).str.strip()
        )
        skill_items = skill_items[skill_items.ne("")]
        skill_counts_all = skill_items.value_counts().rename_axis("Skill").reset_index(name="Mentions")
        if skill_counts_all.empty:
            st.warning("لم يتم العثور على مهارات نظيفة. جرّب اختيار جدول skills أو job_skills.")
        else:
            total_mentions = int(skill_counts_all["Mentions"].sum())
            unique_skills = int(skill_counts_all["Skill"].nunique())
            top_skill = skill_counts_all.iloc[0]["Skill"]
            sk1, sk2, sk3, sk4 = st.columns(4)
            sk1.metric("🧩 Extracted mentions", fmt_num(total_mentions))
            sk2.metric("🏆 Top skill", str(top_skill)[:24])
            sk3.metric("✨ Unique skills", fmt_num(unique_skills))
            sk4.metric("📚 Avg skills / record",
                       f"{total_mentions / max(1, filtered[skill_col].notna().sum()):.1f}")
            st.markdown("#### 🎛️ Skill filter")
            selected_skills = st.multiselect(
                "Choose skills to focus on", options=skill_counts_all["Skill"].tolist(),
                default=[], placeholder="All skills — search and select skills",
                key="skills_intelligence_filter"
            )
            skill_counts = skill_counts_all.copy()
            if selected_skills:
                skill_counts = skill_counts[skill_counts["Skill"].isin(selected_skills)]
            skill_counts = skill_counts.head(20).sort_values("Mentions", ascending=True)
            left, right = st.columns([1.65, 1])
            with left:
                st.markdown("#### 📊 Top 20 clean skills")
                fig = px.bar(skill_counts, x="Mentions", y="Skill", orientation="h",
                             text="Mentions", color_discrete_sequence=[CYAN])
                fig.update_traces(textposition="outside", cliponaxis=False,
                                  hovertemplate="%{y}<br>Mentions: %{x:,}<extra></extra>")
                fig.update_layout(showlegend=False, height=max(420, 30 * len(skill_counts) + 100),
                                  margin=dict(l=18,r=65,t=20,b=18),
                                  xaxis=dict(automargin=True), yaxis=dict(title="", automargin=True))
                render_chart(fig, use_container_width=True)
            with right:
                st.markdown("#### 📋 Skill leaderboard")
                leaderboard = skill_counts.sort_values("Mentions", ascending=False).reset_index(drop=True)
                st.dataframe(leaderboard, use_container_width=True, height=430, hide_index=True)
                st.download_button("⬇️ Export clean skills CSV",
                                   data=skill_counts_all.to_csv(index=False).encode("utf-8-sig"),
                                   file_name="clean_skills.csv", mime="text/csv",
                                   use_container_width=True)
    else:
        st.info("لم يتم العثور على عمود مهارات في الجدول المختار. جرّب اختيار جدول skills أو job_skills من القائمة الجانبية.")
    if cats:
        st.caption("Detected categorical fields: " + ", ".join(cats[:12]))

elif page == "Salary Analysis":
    st.subheader("Salary & Compensation")
    if salary_col and pd.api.types.is_numeric_dtype(filtered[salary_col]):
        salary = pd.to_numeric(filtered[salary_col], errors="coerce").dropna()
        if not salary.empty:
            a, b, c = st.columns(3)
            a.metric("Average salary", fmt_num(salary.mean()))
            b.metric("Median salary", fmt_num(salary.median()))
            c.metric("Salary records", fmt_num(len(salary)))
            st.caption("القيم معروضة كما هي في المصدر؛ لم يتم افتراض عملة أو تحويل الراتب إلى سنوي.")
            fig = px.histogram(pd.DataFrame({"Salary": salary}), x="Salary", nbins=40,
                               color_discrete_sequence=[BLUE])
            fig.update_layout(height=380)
            render_chart(fig, use_container_width=True)
            st.dataframe(salary.describe().to_frame("Value"), use_container_width=True)
        else:
            st.info("عمود الراتب موجود لكن لا توجد قيم رقمية صالحة بعد تطبيق الفلاتر.")
    else:
        st.info("لم يتم التعرف على عمود راتب رقمي في الجدول المختار. اختر جدول الرواتب أو جدول الوظائف المناسب.")

elif page == "Company Insights":
    st.subheader("🏢 Company Insights")
    st.caption("Workspace / Company Insights")
    if company_col:
        companies = filtered[company_col].fillna("").astype(str).str.strip()
        companies = companies[~companies.str.lower().isin(["", "unknown", "none", "nan", "null"])]
        counts = companies.value_counts().head(20).reset_index()
        counts.columns = ["Company", "Records"]
        a, b = st.columns([2, 1])
        with a:
            fig = px.bar(counts, x="Records", y="Company", orientation="h", color="Records",
                         color_continuous_scale=[NAVY, BLUE, CYAN])
            fig.update_layout(coloraxis_showscale=False, height=600)
            render_chart(fig, use_container_width=True)
        with b:
            st.metric("Companies identified", fmt_num(companies.nunique()))
            missing_rate = filtered[company_col].isna().mean() * 100
            st.metric("Missing company rate", f"{missing_rate:.1f}%")
    else:
        st.info("لم يتم العثور على عمود شركة في الجدول المختار.")

elif page == "Data Explorer":
    st.subheader("🗂️ Data Explorer")
    st.caption("Workspace / Data Explorer")
    st.write("استعرض البيانات بعد تطبيق الفلاتر، وابحث داخل الصفوف أو نزّل النتائج.")
    search = st.text_input("Search across visible values")
    view = filtered
    if search:
        mask = view.astype(str).apply(lambda col: col.str.contains(re.escape(search), case=False, na=False)).any(axis=1)
        view = view[mask]
    st.caption(f"{len(view):,} rows shown")
    st.dataframe(view, use_container_width=True, height=520)
    csv_data = view.to_csv(index=False).encode("utf-8-sig")
    st.download_button("⬇ Download filtered CSV", csv_data, "linkedin_filtered_data.csv", "text/csv")
    try:
        excel_buffer = io.BytesIO()
        with pd.ExcelWriter(excel_buffer, engine="openpyxl") as writer:
            view.to_excel(writer, index=False, sheet_name="Filtered Data")
        st.download_button("⬇ Download filtered Excel", excel_buffer.getvalue(),
                           "linkedin_filtered_data.xlsx",
                           "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet")
    except Exception:
        st.caption("تصدير Excel يحتاج تثبيت openpyxl: pip install openpyxl")

elif page == "Data Quality":
    st.subheader("🛡️ Data Quality")
    st.caption("Workspace / Data Quality")
    quality = pd.DataFrame({
        "Column": filtered.columns,
        "Data type": [str(filtered[c].dtype) for c in filtered.columns],
        "Missing": [int(filtered[c].isna().sum()) for c in filtered.columns],
        "Missing %": [round(filtered[c].isna().mean() * 100, 2) for c in filtered.columns],
        "Unique values": [int(filtered[c].nunique(dropna=True)) for c in filtered.columns],
    }).sort_values("Missing %", ascending=False)
    a, b, c = st.columns(3)
    a.metric("Duplicate rows", fmt_num(filtered.duplicated().sum()))
    b.metric("Missing cells", fmt_num(filtered.isna().sum().sum()))
    c.metric("Completeness", f"{(1 - filtered.isna().sum().sum() / max(1, filtered.size)) * 100:.1f}%")
    st.dataframe(quality, use_container_width=True, hide_index=True)
    st.markdown("#### Missing values by column")
    missing = quality[quality["Missing"] > 0].head(20)
    if not missing.empty:
        fig = px.bar(missing, x="Missing %", y="Column", orientation="h",
                     color="Missing %", color_continuous_scale=["#F6D98B", GOLD, "#D95D5D"])
        fig.update_layout(coloraxis_showscale=False, height=450)
        render_chart(fig, use_container_width=True)
    else:
        st.success("No missing values detected in the filtered dataset.")

    st.markdown("#### Numeric outlier scan (IQR method)")
    numeric_cols = numeric_columns(filtered)
    outlier_rows = []
    for col in numeric_cols:
        series = pd.to_numeric(filtered[col], errors="coerce").dropna()
        if len(series) < 8 or series.nunique() < 4:
            continue
        q1, q3 = series.quantile([0.25, 0.75])
        iqr = q3 - q1
        if iqr == 0:
            continue
        low, high = q1 - 1.5 * iqr, q3 + 1.5 * iqr
        mask = (series < low) | (series > high)
        outlier_rows.append({
            "Column": col, "Outlier count": int(mask.sum()),
            "Outlier %": round(mask.mean() * 100, 2),
            "Lower bound": round(float(low), 3), "Upper bound": round(float(high), 3)
        })
    if outlier_rows:
        outliers = pd.DataFrame(outlier_rows).sort_values("Outlier %", ascending=False)
        st.dataframe(outliers, use_container_width=True, hide_index=True)
        st.caption("IQR is a statistical flag, not proof that a value is erroneous. Review salary units and business context before removing anything.")
    else:
        st.info("Not enough numeric variation to run a meaningful IQR outlier scan.")

    st.markdown("#### Date range validation")
    if dates:
        date_checks = []
        for col in dates:
            values = pd.to_datetime(filtered[col], errors="coerce").dropna()
            date_checks.append({
                "Column": col, "Valid dates": len(values),
                "Minimum": str(values.min()) if len(values) else "—",
                "Maximum": str(values.max()) if len(values) else "—",
            })
        st.dataframe(pd.DataFrame(date_checks), use_container_width=True, hide_index=True)
    else:
        st.caption("No parsed date columns detected.")

elif page == "Methodology":
    st.subheader("📘 Methodology")
    st.caption("Workspace / Methodology")
    st.markdown("""
    **Architecture & data dictionary**
    The application discovers schemas, tables, columns and declared foreign-key relationships directly from SQL Server metadata.
    The selected table is classified heuristically as a fact/analytical table, bridge table, or lookup/dimension table.
    Bridge tables such as `job_skills` and `job_industries` are intended to connect a job identifier to a skill or industry identifier;
    descriptive labels may require joining to the corresponding lookup table.

    **Data pipeline**
    1. Connect to SQL Server using the local Windows account.
    2. Discover available tables and schemas automatically.
    3. Load the selected table into Pandas.
    4. Apply optional date and category filters.
    5. Build charts from detected column names and data types.
    6. Export the filtered dataset to CSV or Excel.

    **Cleaning & normalization rules**
    - Column names are preserved as provided by SQL Server.
    - Text fields are not overwritten or aggressively normalized.
    - Date-like text columns are parsed only when at least half of the values are parseable.
    - Missing values remain missing; no fabricated values are inserted.
    - Duplicate rows are measured, not automatically deleted.
    - Numeric outliers are flagged using the 1.5 × IQR rule, not automatically removed.

    **Live database schema / ER overview**
    
    - Column detection is heuristic; select the correct source table from the sidebar.
    - The displayed record count is calculated from all rows loaded from the selected SQL table; no artificial TOP limit is applied.
    - No rows are modified in SQL Server; the app is read-only.
    """)


elif page == "Data Sources":
    st.subheader("Data Sources & Connection")
    st.caption("Live SQL Server metadata · read-only connection")
    a, b, c = st.columns(3)
    a.metric("Available tables", fmt_num(len(tables)))
    b.metric("Selected dataset rows", fmt_num(len(df)))
    c.metric("Selected dataset columns", fmt_num(len(df.columns)))
    st.markdown("#### Database connection")
    st.code("SQL Server: .\\SQLEXPRESS\nDatabase: LinkedInAnalyticsDB\nDriver: ODBC Driver 17 for SQL Server\nAuthentication: Windows Trusted Connection", language="text")
    st.markdown("#### Available tables and views")
    table_summary = []
    try:
        inspector = inspect(get_engine())
        for full_name in tables:
            schema_name, table_name = full_name.split(".", 1)
            try:
                cols_meta = inspector.get_columns(table_name, schema=schema_name)
                table_summary.append({"Object": full_name, "Columns": len(cols_meta), "Type": "Table" if table_name in inspector.get_table_names(schema=schema_name) else "View"})
            except Exception:
                table_summary.append({"Object": full_name, "Columns": None, "Type": "Available"})
        st.dataframe(pd.DataFrame(table_summary), use_container_width=True, hide_index=True)
    except Exception as exc:
        st.warning(f"Could not inspect all metadata: {exc}")
    st.info("The portal reads from SQL Server. It does not modify, delete, or write back to your source tables.")

elif page == "Data Modeling":
    st.subheader("Data Model & Relationships")
    st.caption("Discovered directly from SQL Server metadata; semantic-model-only relationships may not appear here.")
    try:
        schema_rows = get_schema_metadata()
        if schema_rows:
            rel = pd.DataFrame(schema_rows)
            x, y = st.columns(2)
            x.metric("Declared relationships", fmt_num(len(rel)))
            y.metric("Tables in database", fmt_num(len(tables)))
            st.dataframe(rel, use_container_width=True, hide_index=True)
        else:
            st.info("No declared foreign-key relationships were found in SQL Server metadata. Relationships created only in Power BI or the semantic model are not discoverable through this SQL metadata scan.")
        st.markdown("#### Selected table structure")
        structure = pd.DataFrame([{
            "Column": col["name"], "Data type": str(col["type"]),
            "Nullable": col.get("nullable"), "Primary key": bool(col.get("primary_key", False))
        } for col in get_table_columns(selected_table)])
        st.dataframe(structure, use_container_width=True, hide_index=True)
    except Exception as exc:
        st.error(f"Unable to read model metadata: {exc}")

elif page == "Chart Studio":
    st.subheader("Dynamic Chart Studio")
    st.caption("Build a chart from the selected SQL dataset. All calculations use the active global filters.")
    all_cols = list(filtered.columns)
    numeric_cols_local = numeric_columns(filtered)
    categorical_cols_local = [c for c in all_cols if c not in numeric_cols_local and not pd.api.types.is_datetime64_any_dtype(filtered[c])]
    date_cols_local = [c for c in all_cols if pd.api.types.is_datetime64_any_dtype(filtered[c])]
    c1, c2, c3 = st.columns(3)
    chart_type = c1.selectbox("Chart type", ["Bar", "Line", "Area", "Scatter", "Pie", "Donut", "Histogram", "Box", "Violin", "Treemap", "Heatmap"])
    x_options = categorical_cols_local + date_cols_local + numeric_cols_local
    x_col = c2.selectbox("X / Category", x_options, index=0 if x_options else None, placeholder="Choose X column")
    measure_mode = c3.selectbox("Y measure", ["Count records"] + numeric_cols_local)
    c4, c5, c6 = st.columns(3)
    agg = c4.selectbox("Aggregation", ["Count", "Sum", "Average", "Median", "Minimum", "Maximum"])
    color_col = c5.selectbox("Color / Split by", ["None"] + categorical_cols_local)
    top_n = c6.slider("Top categories", min_value=5, max_value=50, value=15, step=5)
    if x_col:
        chart_data = filtered.copy()
        chart_data[x_col] = chart_data[x_col].astype(str).replace({"NaT": "Unknown", "nan": "Unknown", "None": "Unknown"})
        if chart_type in ("Histogram", "Box", "Violin"):
            if measure_mode == "Count records":
                st.info("Select a numeric Y measure for Histogram, Box, or Violin charts.")
            else:
                if chart_type == "Histogram":
                    fig = px.histogram(filtered, x=measure_mode, color=None if color_col == "None" else color_col, nbins=35)
                elif chart_type == "Box":
                    fig = px.box(filtered, x=None if x_col in numeric_cols_local else x_col, y=measure_mode, color=None if color_col == "None" else color_col)
                else:
                    fig = px.violin(filtered, x=None if x_col in numeric_cols_local else x_col, y=measure_mode, color=None if color_col == "None" else color_col, box=True)
                fig.update_layout(height=480)
                render_chart(fig)
        elif chart_type == "Heatmap":
            if len(numeric_cols_local) >= 2:
                corr = filtered[numeric_cols_local].corr(numeric_only=True)
                fig = px.imshow(corr, text_auto=".2f", aspect="auto", color_continuous_scale="RdBu_r")
                fig.update_layout(height=520)
                render_chart(fig)
            else:
                st.info("Heatmap requires at least two numeric columns in the selected dataset.")
        else:
            if measure_mode == "Count records":
                if color_col != "None":
                    grouped = chart_data.groupby([x_col, color_col], dropna=False).size().reset_index(name="Records")
                else:
                    grouped = chart_data.groupby(x_col, dropna=False).size().reset_index(name="Records")
                y_col = "Records"
            else:
                if agg == "Count":
                    grouped = chart_data.groupby([x_col] + ([] if color_col == "None" else [color_col]), dropna=False)[measure_mode].count().reset_index(name="Value")
                else:
                    fn = {"Sum": "sum", "Average": "mean", "Median": "median", "Minimum": "min", "Maximum": "max"}[agg]
                    grouped = chart_data.groupby([x_col] + ([] if color_col == "None" else [color_col]), dropna=False)[measure_mode].agg(fn).reset_index(name="Value")
                y_col = "Value"
            if y_col in grouped.columns:
                grouped = grouped.sort_values(y_col, ascending=False).head(top_n)
                if chart_type in ("Pie", "Donut", "Treemap") and color_col != "None":
                    st.info("For Pie, Donut and Treemap, set Color / Split by to None so the selected category remains unambiguous.")
                elif chart_type == "Bar":
                    fig = px.bar(grouped, x=x_col, y=y_col, color=None if color_col == "None" else color_col, text_auto=".3s")
                elif chart_type == "Line":
                    fig = px.line(grouped.sort_values(x_col), x=x_col, y=y_col, color=None if color_col == "None" else color_col, markers=True)
                elif chart_type == "Area":
                    fig = px.area(grouped.sort_values(x_col), x=x_col, y=y_col, color=None if color_col == "None" else color_col)
                elif chart_type == "Scatter":
                    fig = px.scatter(grouped, x=x_col, y=y_col, color=None if color_col == "None" else color_col, size=y_col if pd.api.types.is_numeric_dtype(grouped[y_col]) else None)
                elif chart_type in ("Pie", "Donut"):
                    fig = px.pie(grouped, names=x_col, values=y_col, hole=.55 if chart_type == "Donut" else 0)
                elif chart_type == "Treemap":
                    fig = px.treemap(grouped, path=[x_col], values=y_col)
                else:
                    fig = px.bar(grouped, x=x_col, y=y_col, color=None if color_col == "None" else color_col)
                fig.update_layout(height=490, margin=dict(l=15, r=20, t=35, b=20))
                render_chart(fig)
                with st.expander("View chart data"):
                    st.dataframe(grouped, use_container_width=True, hide_index=True)
                    st.download_button("Download chart data CSV", grouped.to_csv(index=False).encode("utf-8-sig"), "chart_data.csv", "text/csv")
    else:
        st.info("The selected table does not contain columns to chart.")

elif page == "Dashboard Builder":
    st.subheader("Dashboard Builder")
    st.caption("Compose a lightweight dashboard from live columns. Your selections stay in this browser session.")
    numeric_cols_local = numeric_columns(filtered)
    category_cols_local = category_columns(filtered)
    k1, k2, k3, k4 = st.columns(4)
    k1.metric("Filtered records", fmt_num(len(filtered)))
    k2.metric("Fields", fmt_num(len(filtered.columns)))
    k3.metric("Numeric fields", fmt_num(len(numeric_cols_local)))
    k4.metric("Category fields", fmt_num(len(category_cols_local)))
    chart_fields = st.multiselect("Choose fields for your dashboard", options=list(filtered.columns), default=(numeric_cols_local[:2] + category_cols_local[:1]))
    if chart_fields:
        for field in chart_fields[:6]:
            st.markdown(f"#### {field}")
            if field in numeric_cols_local:
                series = pd.to_numeric(filtered[field], errors="coerce").dropna()
                left, right = st.columns([1, 2])
                left.metric(f"{field} · total", fmt_num(series.sum()))
                right.metric(f"{field} · average", f"{series.mean():,.2f}" if not series.empty else "—")
                if not series.empty:
                    fig = px.histogram(pd.DataFrame({field: series}), x=field, nbins=30)
                    fig.update_layout(height=300)
                    render_chart(fig)
            else:
                counts = filtered[field].fillna("Unknown").astype(str).value_counts().head(12).reset_index()
                counts.columns = [field, "Records"]
                fig = px.bar(counts, x="Records", y=field, orientation="h", text="Records")
                fig.update_layout(height=320, margin=dict(l=15, r=35, t=20, b=15))
                render_chart(fig)
    else:
        st.info("Choose at least one field to populate the dashboard.")

elif page == "Reports & Export":
    st.subheader("Reports & Export")
    st.caption("Export the currently filtered dataset and a compact data-quality report.")
    a, b, c = st.columns(3)
    a.metric("Rows in report", fmt_num(len(filtered)))
    b.metric("Columns", fmt_num(len(filtered.columns)))
    c.metric("Duplicate rows", fmt_num(filtered.duplicated().sum()))
    st.markdown("#### Export dataset")
    st.download_button("Download filtered CSV", filtered.to_csv(index=False).encode("utf-8-sig"), "linkedin_filtered_report.csv", "text/csv", use_container_width=True)
    try:
        xbuf = io.BytesIO()
        with pd.ExcelWriter(xbuf, engine="openpyxl") as writer:
            filtered.to_excel(writer, index=False, sheet_name="Filtered Data")
            pd.DataFrame({"Column": filtered.columns, "Data type": [str(filtered[x].dtype) for x in filtered.columns], "Missing": [int(filtered[x].isna().sum()) for x in filtered.columns], "Missing %": [round(float(filtered[x].isna().mean()*100), 2) for x in filtered.columns]}).to_excel(writer, index=False, sheet_name="Data Quality")
        st.download_button("Download Excel report", xbuf.getvalue(), "linkedin_analytics_report.xlsx", "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet", use_container_width=True)
    except Exception as exc:
        st.warning(f"Excel export is unavailable. Install openpyxl: {exc}")
    quality_report = pd.DataFrame({"Column": filtered.columns, "Data type": [str(filtered[x].dtype) for x in filtered.columns], "Missing": [int(filtered[x].isna().sum()) for x in filtered.columns], "Unique": [int(filtered[x].nunique(dropna=True)) for x in filtered.columns]})
    st.markdown("#### Report preview")
    st.dataframe(quality_report, use_container_width=True, hide_index=True)

elif page == "AI Insights":
    st.subheader("Insights & Findings")
    st.caption("Automated descriptive insights calculated locally from the selected data. No external AI provider is connected.")
    insights = []
    insights.append(f"The active dataset contains {len(filtered):,} records and {len(filtered.columns):,} columns after global filters.")
    missing_total = int(filtered.isna().sum().sum())
    completeness = (1 - missing_total / max(1, filtered.size)) * 100
    insights.append(f"Overall cell completeness is {completeness:.1f}% ({missing_total:,} missing cells).")
    duplicate_count = int(filtered.duplicated().sum())
    insights.append(f"Exact duplicate rows detected: {duplicate_count:,}.")
    for col in category_columns(filtered)[:3]:
        vc = filtered[col].fillna("Unknown").astype(str).value_counts()
        if not vc.empty:
            share = vc.iloc[0] / max(1, len(filtered)) * 100
            insights.append(f"'{vc.index[0]}' is the most frequent value in {col} ({vc.iloc[0]:,} records; {share:.1f}% of filtered rows).")
    for col in numeric_columns(filtered)[:3]:
        values = pd.to_numeric(filtered[col], errors="coerce").dropna()
        if not values.empty:
            insights.append(f"{col}: mean {values.mean():,.2f}, median {values.median():,.2f}, range {values.min():,.2f} to {values.max():,.2f} based on {len(values):,} valid values.")
    for idx, insight in enumerate(insights, 1):
        st.markdown(f"<div class='panel' style='margin:9px 0;padding:14px 17px'><b style='color:#F06A75'>INSIGHT {idx:02d}</b><br>{insight}</div>", unsafe_allow_html=True)
    st.info("These are statistical summaries, not causal explanations or AI-generated recommendations. An AI provider can be integrated later through a secured backend and API key.")

if page == "Methodology":
    try:
        schema_rows = get_schema_metadata()
        if schema_rows:
            st.dataframe(pd.DataFrame(schema_rows), use_container_width=True, hide_index=True)
        else:
            st.info("No declared foreign-key constraints were found in SQL Server metadata. Relationships may exist only in the BI semantic model or may not be enforced in the database.")
        st.markdown("#### Available tables")
        st.dataframe(pd.DataFrame({"Table": tables}), use_container_width=True, hide_index=True)
    except Exception as schema_error:
        st.warning(f"Could not read schema metadata: {schema_error}")

st.markdown('<div class="footer">D.A. HEMA</div>', unsafe_allow_html=True)
