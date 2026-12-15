
USE LinkedInAnalyticsDB;
GO

/* =========================================================
   PROJECT: LinkedIn Analytics
   PAGE: 14 - EXECUTIVE INSIGHTS VALIDATION
   PURPOSE: Validate all 7 Executive Insights Views
   ========================================================= */

DECLARE @Views TABLE
(
    view_name NVARCHAR(255),
    expected_status NVARCHAR(20)
);

INSERT INTO @Views (view_name, expected_status)
VALUES
('vw_ExecutiveKPIDashboard', 'PASS'),
('vw_ExecutiveTopIndustries', 'PASS'),
('vw_ExecutiveTopSkills', 'PASS'),
('vw_ExecutiveExperienceInsights', 'PASS'),
('vw_ExecutiveWorkTypeInsights', 'PASS'),
('vw_ExecutiveTopCompanies', 'PASS'),
('vw_ExecutiveRiskIndicators', 'PASS');

-- 1. Validate view existence and row counts
SELECT
    v.view_name,
    CASE
        WHEN o.object_id IS NOT NULL THEN 'PASS'
        ELSE 'FAIL'
    END AS validation_status,
    CASE
        WHEN o.object_id IS NOT NULL THEN
            (SELECT COUNT_BIG(*)
             FROM sys.dm_db_partition_stats ps
             WHERE ps.object_id = o.object_id
               AND ps.index_id IN (0, 1))
        ELSE 0
    END AS metadata_row_count
FROM @Views v
LEFT JOIN sys.views o
    ON o.name = v.view_name
   AND SCHEMA_NAME(o.schema_id) = 'analytics'
ORDER BY v.view_name;


-- 2. Total validation summary
SELECT
    COUNT(*) AS total_views,
    SUM(CASE WHEN o.object_id IS NOT NULL THEN 1 ELSE 0 END)
        AS existing_views,
    SUM(CASE WHEN o.object_id IS NULL THEN 1 ELSE 0 END)
        AS missing_views,
    CASE
        WHEN COUNT(*) = SUM(
            CASE WHEN o.object_id IS NOT NULL THEN 1 ELSE 0 END
        )
        THEN '7 PASS'
        ELSE 'CHECK - MISSING VIEWS'
    END AS final_status
FROM @Views v
LEFT JOIN sys.views o
    ON o.name = v.view_name
   AND SCHEMA_NAME(o.schema_id) = 'analytics';
GO


-- 3. Executive KPI Dashboard
SELECT *
FROM analytics.vw_ExecutiveKPIDashboard;


-- 4. Top 20 Industries
SELECT TOP 20 *
FROM analytics.vw_ExecutiveTopIndustries;


-- 5. Top 20 Skills
SELECT TOP 20 *
FROM analytics.vw_ExecutiveTopSkills
ORDER BY total_job_postings DESC;


-- 6. Experience Insights
SELECT *
FROM analytics.vw_ExecutiveExperienceInsights;


-- 7. Work Type Insights
SELECT *
FROM analytics.vw_ExecutiveWorkTypeInsights;


-- 8. Top 30 Companies
SELECT TOP 30 *
FROM analytics.vw_ExecutiveTopCompanies;


-- 9. Risk Indicators
SELECT *
FROM analytics.vw_ExecutiveRiskIndicators;
GO

PRINT 'PAGE 14 - EXECUTIVE INSIGHTS VALIDATION COMPLETED';
GO
