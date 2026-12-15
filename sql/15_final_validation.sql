
USE LinkedInAnalyticsDB;
GO

SET NOCOUNT ON;

/* =========================================================
   PROJECT: LinkedIn Analytics
   PAGE: 15 - FINAL SQL PROJECT VALIDATION

   PURPOSE:
   1. Validate STAGING vs CORE reconciliation.
   2. Validate CORE + EXCEPTIONS reconciliation.
   3. Validate all expected Analytics Views.
   4. Test Analytics Views execution.
   5. Validate Foreign Keys.
   6. Generate Final Project Status.

   IMPORTANT:
   - READ ONLY.
   - No data modification.
   - No table or view deletion.
   ========================================================= */


/* =========================================================
   STEP 1: TABLE RECONCILIATION
   ========================================================= */

DROP TABLE IF EXISTS #TableAudit;

CREATE TABLE #TableAudit
(
    table_name NVARCHAR(128),
    staging_rows BIGINT,
    target_rows BIGINT,
    difference BIGINT,
    validation_status NVARCHAR(20)
);

DECLARE @TableName NVARCHAR(128);
DECLARE @TargetExpression NVARCHAR(MAX);
DECLARE @SQL NVARCHAR(MAX);

DECLARE TableCursor CURSOR LOCAL FAST_FORWARD FOR

SELECT table_name, target_expression
FROM
(
    VALUES
    ('benefits',
     '(SELECT COUNT_BIG(*) FROM core.benefits)
      + (SELECT COUNT_BIG(*) FROM exceptions.benefits_orphan)'),

    ('companies',
     '(SELECT COUNT_BIG(*) FROM core.companies)'),

    ('company_industries',
     '(SELECT COUNT_BIG(*) FROM core.company_industries)'),

    ('company_specialities',
     '(SELECT COUNT_BIG(*) FROM core.company_specialities)'),

    ('employee_counts',
     '(SELECT COUNT_BIG(*) FROM core.employee_counts)'),

    ('industries',
     '(SELECT COUNT_BIG(*) FROM core.industries)'),

    ('job_industries',
     '(SELECT COUNT_BIG(*) FROM core.job_industries)
      + (SELECT COUNT_BIG(*) FROM exceptions.job_industries_orphan)'),

    ('job_skills',
     '(SELECT COUNT_BIG(*) FROM core.job_skills)
      + (SELECT COUNT_BIG(*) FROM exceptions.job_skills_orphan)'),

    ('postings',
     '(SELECT COUNT_BIG(*) FROM core.postings)'),

    ('salaries',
     '(SELECT COUNT_BIG(*) FROM core.salaries)
      + (SELECT COUNT_BIG(*) FROM exceptions.salaries_orphan)'),

    ('skills',
     '(SELECT COUNT_BIG(*) FROM core.skills)')
) AS T(table_name, target_expression);

OPEN TableCursor;

FETCH NEXT FROM TableCursor
INTO @TableName, @TargetExpression;

WHILE @@FETCH_STATUS = 0
BEGIN

    SET @SQL = N'
    INSERT INTO #TableAudit
    (
        table_name,
        staging_rows,
        target_rows,
        difference,
        validation_status
    )
    SELECT
        N''' + REPLACE(@TableName,'''','''''') + N''',
        S.row_count,
        ' + @TargetExpression + N',
        S.row_count - (' + @TargetExpression + N'),
        CASE
            WHEN S.row_count = (' + @TargetExpression + N')
            THEN ''PASS''
            ELSE ''FAIL''
        END
    FROM
    (
        SELECT COUNT_BIG(*) AS row_count
        FROM staging.' + QUOTENAME(@TableName) + N'
    ) S;';

    EXEC sys.sp_executesql @SQL;

    FETCH NEXT FROM TableCursor
    INTO @TableName, @TargetExpression;

END;

CLOSE TableCursor;
DEALLOCATE TableCursor;


-- Result 1: Table Reconciliation

SELECT *
FROM #TableAudit
ORDER BY table_name;


-- Result 2: Reconciliation Summary

SELECT
    COUNT(*) AS total_tables,
    SUM(CASE WHEN validation_status = 'PASS' THEN 1 ELSE 0 END)
        AS passed_tables,
    SUM(CASE WHEN validation_status = 'FAIL' THEN 1 ELSE 0 END)
        AS failed_tables,
    CASE
        WHEN SUM(CASE WHEN validation_status = 'FAIL' THEN 1 ELSE 0 END) = 0
        THEN 'PASS'
        ELSE 'FAIL'
    END AS final_status
FROM #TableAudit;


/* =========================================================
   STEP 2: EXPECTED ANALYTICS VIEWS
   ========================================================= */

DROP TABLE IF EXISTS #ExpectedViews;

CREATE TABLE #ExpectedViews
(
    view_name NVARCHAR(128) PRIMARY KEY
);

INSERT INTO #ExpectedViews (view_name)
VALUES

-- PAGE 05
('vw_JobOverview'),
('vw_CompanyOverview'),
('vw_IndustryDemand'),
('vw_SkillDemand'),
('vw_JobIndustryDetails'),
('vw_JobSkillDetails'),
('vw_SalaryAnalysis'),
('vw_JobBenefits'),
('vw_GeographicDemand'),
('vw_JobPostingPerformance'),
('vw_CompanyIndustryDetails'),
('vw_CompanySpecialityDetails'),

-- PAGE 07
('vw_KPI_ExecutiveSummary'),
('vw_MonthlyJobTrends'),
('vw_WorkTypeAnalysis'),
('vw_ExperienceLevelAnalysis'),
('vw_RemoteWorkAnalysis'),
('vw_CompanyPerformance'),
('vw_SalaryByCurrency'),

-- PAGE 08
('vw_AnomalySalaryReview'),
('vw_AnomalyJobEngagement'),
('vw_AnomalyPostingDates'),
('vw_AnomalyCompanyPerformance'),
('vw_AnomalySummary'),

-- PAGE 09
('vw_SkillMarketOverview'),
('vw_SkillDemandByExperience'),
('vw_SkillDemandByWorkType'),
('vw_SkillDemandByIndustry'),
('vw_CompanySkillDemand'),

-- PAGE 10
('vw_GeoMarketOverview'),
('vw_CountryJobDemand'),
('vw_StateJobDemand'),
('vw_CityJobDemand'),
('vw_RemoteWorkByCountry'),
('vw_GeoSalaryAnalysis'),

-- PAGE 11
('vw_SalaryMarketOverview'),
('vw_SalaryByExperience'),
('vw_SalaryByWorkType'),
('vw_SalaryByCompany'),
('vw_SalaryDataQuality'),
('vw_JobSalaryDetails'),

-- PAGE 12
('vw_CompanyHiringProfile'),
('vw_CompanyHiringByWorkType'),
('vw_CompanyIndustryLandscape'),
('vw_IndustryHiringProfile'),
('vw_IndustrySalaryProfile'),
('vw_CompanyBenefitsProfile'),

-- PAGE 13
('vw_JobMarketMonthlyTrends'),
('vw_JobMarketWeeklyTrends'),
('vw_JobMarketDailyTrends'),
('vw_JobPostingWeekdayTrends'),
('vw_JobPostingLifecycle'),
('vw_JobPostingDateQuality'),

-- PAGE 14
('vw_ExecutiveKPIDashboard'),
('vw_ExecutiveTopIndustries'),
('vw_ExecutiveTopSkills'),
('vw_ExecutiveExperienceInsights'),
('vw_ExecutiveWorkTypeInsights'),
('vw_ExecutiveTopCompanies'),
('vw_ExecutiveRiskIndicators');


/* =========================================================
   STEP 3: VALIDATE VIEW EXISTENCE
   ========================================================= */

SELECT
    e.view_name,
    CASE
        WHEN v.object_id IS NOT NULL THEN 'PASS'
        ELSE 'FAIL'
    END AS validation_status
FROM #ExpectedViews e
LEFT JOIN sys.views v
    ON v.name = e.view_name
   AND v.schema_id = SCHEMA_ID('analytics')
ORDER BY e.view_name;


-- View Existence Summary

SELECT
    COUNT(*) AS expected_views,
    SUM(CASE WHEN v.object_id IS NOT NULL THEN 1 ELSE 0 END)
        AS existing_views,
    SUM(CASE WHEN v.object_id IS NULL THEN 1 ELSE 0 END)
        AS missing_views,
    CASE
        WHEN SUM(CASE WHEN v.object_id IS NULL THEN 1 ELSE 0 END) = 0
        THEN 'PASS'
        ELSE 'FAIL'
    END AS final_status
FROM #ExpectedViews e
LEFT JOIN sys.views v
    ON v.name = e.view_name
   AND v.schema_id = SCHEMA_ID('analytics');


/* =========================================================
   STEP 4: TEST ALL EXPECTED ANALYTICS VIEWS
   ========================================================= */

DROP TABLE IF EXISTS #ViewAudit;

CREATE TABLE #ViewAudit
(
    view_name NVARCHAR(128),
    row_count BIGINT NULL,
    validation_status NVARCHAR(20),
    error_message NVARCHAR(4000) NULL
);

DECLARE ViewCursor CURSOR LOCAL FAST_FORWARD FOR

SELECT e.view_name
FROM #ExpectedViews e
INNER JOIN sys.views v
    ON v.name = e.view_name
   AND v.schema_id = SCHEMA_ID('analytics')
ORDER BY e.view_name;

DECLARE @ViewName NVARCHAR(128);

OPEN ViewCursor;

FETCH NEXT FROM ViewCursor INTO @ViewName;

WHILE @@FETCH_STATUS = 0
BEGIN

    BEGIN TRY

        SET @SQL = N'
        INSERT INTO #ViewAudit
        (
            view_name,
            row_count,
            validation_status,
            error_message
        )
        SELECT
            N''' + REPLACE(@ViewName,'''','''''') + N''',
            COUNT_BIG(*),
            ''PASS'',
            NULL
        FROM analytics.' + QUOTENAME(@ViewName) + N';';

        EXEC sys.sp_executesql @SQL;

    END TRY
    BEGIN CATCH

        INSERT INTO #ViewAudit
        (
            view_name,
            row_count,
            validation_status,
            error_message
        )
        VALUES
        (
            @ViewName,
            NULL,
            'FAIL',
            ERROR_MESSAGE()
        );

    END CATCH;

    FETCH NEXT FROM ViewCursor INTO @ViewName;

END;

CLOSE ViewCursor;
DEALLOCATE ViewCursor;


-- Result: All View Execution Tests

SELECT *
FROM #ViewAudit
ORDER BY view_name;


-- View Execution Summary

SELECT
    COUNT(*) AS tested_views,
    SUM(CASE WHEN validation_status = 'PASS' THEN 1 ELSE 0 END)
        AS passed_views,
    SUM(CASE WHEN validation_status = 'FAIL' THEN 1 ELSE 0 END)
        AS failed_views,
    CASE
        WHEN COUNT(*) = 60
         AND SUM(CASE WHEN validation_status = 'PASS' THEN 1 ELSE 0 END) = 60
        THEN 'PASS'
        ELSE 'CHECK'
    END AS final_status
FROM #ViewAudit;


/* =========================================================
   STEP 5: FOREIGN KEY VALIDATION
   ========================================================= */

SELECT
    fk.name AS foreign_key_name,
    OBJECT_SCHEMA_NAME(fk.parent_object_id) AS parent_schema,
    OBJECT_NAME(fk.parent_object_id) AS parent_table,
    OBJECT_NAME(fk.referenced_object_id) AS referenced_table,
    fk.is_disabled,
    fk.is_not_trusted,
    CASE
        WHEN fk.is_disabled = 0 AND fk.is_not_trusted = 0
        THEN 'PASS'
        ELSE 'CHECK'
    END AS validation_status
FROM sys.foreign_keys fk
ORDER BY parent_schema, parent_table, fk.name;


-- Foreign Key Summary

SELECT
    COUNT(*) AS total_foreign_keys,
    SUM(CASE WHEN is_disabled = 0 AND is_not_trusted = 0
        THEN 1 ELSE 0 END) AS valid_foreign_keys,
    SUM(CASE WHEN is_disabled = 1 OR is_not_trusted = 1
        THEN 1 ELSE 0 END) AS invalid_or_untrusted_foreign_keys,
    CASE
        WHEN SUM(CASE WHEN is_disabled = 1 OR is_not_trusted = 1
            THEN 1 ELSE 0 END) = 0
        THEN 'PASS'
        ELSE 'CHECK'
    END AS final_status
FROM sys.foreign_keys;


/* =========================================================
   STEP 6: CORE TABLE STRUCTURE
   ========================================================= */

SELECT
    s.name AS schema_name,
    t.name AS table_name,
    SUM(p.rows) AS total_rows
FROM sys.tables t
INNER JOIN sys.schemas s
    ON t.schema_id = s.schema_id
LEFT JOIN sys.partitions p
    ON t.object_id = p.object_id
   AND p.index_id IN (0, 1)
WHERE s.name IN ('core', 'exceptions')
GROUP BY s.name, t.name
ORDER BY s.name, t.name;


/* =========================================================
   STEP 7: FINAL PROJECT SUMMARY
   ========================================================= */

SELECT
    (SELECT COUNT(*) FROM #TableAudit) AS tables_tested,

    (SELECT COUNT(*)
     FROM #TableAudit
     WHERE validation_status = 'PASS') AS tables_passed,

    (SELECT COUNT(*)
     FROM #ExpectedViews) AS expected_views,

    (SELECT COUNT(*)
     FROM #ViewAudit
     WHERE validation_status = 'PASS') AS views_passed,

    (SELECT COUNT(*)
     FROM #ViewAudit
     WHERE validation_status = 'FAIL') AS views_failed,

    (SELECT COUNT(*)
     FROM #ExpectedViews e
     LEFT JOIN sys.views v
        ON v.name = e.view_name
       AND v.schema_id = SCHEMA_ID('analytics')
     WHERE v.object_id IS NULL) AS missing_views,

    (SELECT COUNT(*)
     FROM sys.foreign_keys
     WHERE is_disabled = 1 OR is_not_trusted = 1)
        AS invalid_foreign_keys,

    CASE
        WHEN (SELECT COUNT(*) FROM #TableAudit
              WHERE validation_status = 'FAIL') = 0

         AND (SELECT COUNT(*) FROM #ViewAudit
              WHERE validation_status = 'PASS') = 60

         AND (SELECT COUNT(*) FROM #ViewAudit
              WHERE validation_status = 'FAIL') = 0

         AND (SELECT COUNT(*)
              FROM #ExpectedViews e
              LEFT JOIN sys.views v
                ON v.name = e.view_name
               AND v.schema_id = SCHEMA_ID('analytics')
              WHERE v.object_id IS NULL) = 0

         AND (SELECT COUNT(*)
              FROM sys.foreign_keys
              WHERE is_disabled = 1 OR is_not_trusted = 1) = 0

        THEN 'PROJECT VALIDATION PASSED'
        ELSE 'PROJECT NEEDS REVIEW'
    END AS final_project_status;

PRINT 'PAGE 15 - FINAL SQL VALIDATION COMPLETED';
GO
