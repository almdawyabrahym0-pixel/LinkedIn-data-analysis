# D.A. HEMA LinkedIn BI Portal

A Streamlit portal over `LinkedInAnalyticsDB`. Four KPI dashboards (Executive Overview, Hiring & Companies, Skills & Salary, Data Quality) plus exploration, export and methodology pages, in a dark navy and crimson theme.

## Windows quick start

1. Make sure Python 3.10 or newer and Microsoft ODBC Driver 17 for SQL Server are installed.
2. Install the dependencies and start the app:

```cmd
python -m pip install -r requirements.txt
python -m streamlit run app.py
```

`launch.bat` runs both steps on a double-click.

## SQL connection

- Server: `.\SQLEXPRESS`
- Database: `LinkedInAnalyticsDB`
- Authentication: Windows trusted connection
- Driver: ODBC Driver 17 for SQL Server

The connection is set in `get_engine()` in `app.py`. If SQL Server is not reachable the app opens a connection help page instead of failing.

## Notes

- The app only reads; it does not modify SQL tables.
- Metrics are calculated from the selected table and the active filters.
- AI Insights are local statistical summaries, not a call to an external AI service.
- Dashboard Builder selections are session-based and are not saved.
