
/* =========================================================
   PROJECT  : LinkedIn Analytics
   DATABASE : LinkedInAnalyticsDB
   PAGE     : 03_STAGING_Cleaning.sql

   PURPOSE:
   1. Create Staging tables.
   2. Clean and convert Raw_Load data.
   3. Preserve all source records.
   4. Validate row counts.
   5. Audit data quality and relationships.

   RULES:
   - Never modify raw_load.
   - Reload Staging inside a transaction.
   - Never delete orphan records.
   - Keep invalid conversions as NULL.
   ========================================================= */

USE LinkedInAnalyticsDB;
GO

SET NOCOUNT ON;
SET XACT_ABORT ON;


/* =========================================================
   SECTION 01: CREATE STAGING TABLES
   ========================================================= */

IF SCHEMA_ID('staging') IS NULL
    EXEC('CREATE SCHEMA staging');
GO

IF OBJECT_ID('staging.benefits', 'U') IS NULL
CREATE TABLE staging.benefits
(
    job_id BIGINT,
    inferred BIT,
    type NVARCHAR(MAX)
);

IF OBJECT_ID('staging.companies', 'U') IS NULL
CREATE TABLE staging.companies
(
    company_id BIGINT,
    name NVARCHAR(MAX),
    description NVARCHAR(MAX),
    company_size TINYINT,
    state NVARCHAR(MAX),
    country NVARCHAR(MAX),
    city NVARCHAR(MAX),
    zip_code NVARCHAR(MAX),
    address NVARCHAR(MAX),
    url NVARCHAR(MAX),
    url_original NVARCHAR(MAX),
    url_type NVARCHAR(MAX)
);

IF OBJECT_ID('staging.company_industries', 'U') IS NULL
CREATE TABLE staging.company_industries
(
    company_id BIGINT,
    industry NVARCHAR(MAX)
);

IF OBJECT_ID('staging.company_specialities', 'U') IS NULL
CREATE TABLE staging.company_specialities
(
    company_id BIGINT,
    speciality NVARCHAR(MAX)
);

IF OBJECT_ID('staging.employee_counts', 'U') IS NULL
CREATE TABLE staging.employee_counts
(
    company_id BIGINT,
    employee_count BIGINT,
    follower_count BIGINT,
    time_recorded BIGINT,
    time_recorded_datetime_utc DATETIME2(0)
);

IF OBJECT_ID('staging.industries', 'U') IS NULL
CREATE TABLE staging.industries
(
    industry_id BIGINT,
    industry_name NVARCHAR(MAX)
);

IF OBJECT_ID('staging.job_industries', 'U') IS NULL
CREATE TABLE staging.job_industries
(
    job_id BIGINT,
    industry_id BIGINT
);

IF OBJECT_ID('staging.job_skills', 'U') IS NULL
CREATE TABLE staging.job_skills
(
    job_id BIGINT,
    skill_abr NVARCHAR(MAX)
);

IF OBJECT_ID('staging.postings', 'U') IS NULL
CREATE TABLE staging.postings
(
    job_id BIGINT,
    company_name NVARCHAR(MAX),
    title NVARCHAR(MAX),
    description NVARCHAR(MAX),
    max_salary DECIMAL(18,2),
    pay_period NVARCHAR(MAX),
    location NVARCHAR(MAX),
    company_id BIGINT,
    views BIGINT,
    med_salary DECIMAL(18,2),
    min_salary DECIMAL(18,2),
    formatted_work_type NVARCHAR(MAX),
    applies BIGINT,
    original_listed_time BIGINT,
    remote_allowed BIT,
    job_posting_url NVARCHAR(MAX),
    application_url NVARCHAR(MAX),
    application_type NVARCHAR(MAX),
    expiry BIGINT,
    closed_time BIGINT,
    formatted_experience_level NVARCHAR(MAX),
    skills_desc NVARCHAR(MAX),
    listed_time BIGINT,
    posting_domain NVARCHAR(MAX),
    sponsored BIT,
    work_type NVARCHAR(MAX),
    currency NVARCHAR(MAX),
    compensation_type NVARCHAR(MAX),
    normalized_salary DECIMAL(18,2),
    zip_code NVARCHAR(MAX),
    fips NVARCHAR(MAX),
    original_listed_time_datetime_utc DATETIME2(0),
    listed_time_datetime_utc DATETIME2(0),
    expiry_datetime_utc DATETIME2(0),
    closed_time_datetime_utc DATETIME2(0),
    application_url_original NVARCHAR(MAX),
    application_url_type NVARCHAR(MAX),
    application_url_clean NVARCHAR(MAX),
    url_cleaning_action NVARCHAR(MAX)
);

IF OBJECT_ID('staging.salaries', 'U') IS NULL
CREATE TABLE staging.salaries
(
    salary_id BIGINT,
    job_id BIGINT,
    max_salary DECIMAL(18,2),
    med_salary DECIMAL(18,2),
    min_salary DECIMAL(18,2),
    pay_period NVARCHAR(MAX),
    currency NVARCHAR(MAX),
    compensation_type NVARCHAR(MAX)
);

IF OBJECT_ID('staging.skills', 'U') IS NULL
CREATE TABLE staging.skills
(
    skill_abr NVARCHAR(MAX),
    skill_name NVARCHAR(MAX)
);
GO


/* =========================================================
   SECTION 02: RELOAD STAGING
   ========================================================= */

BEGIN TRY

    BEGIN TRANSACTION;

    DELETE FROM staging.benefits;
    DELETE FROM staging.companies;
    DELETE FROM staging.company_industries;
    DELETE FROM staging.company_specialities;
    DELETE FROM staging.employee_counts;
    DELETE FROM staging.industries;
    DELETE FROM staging.job_industries;
    DELETE FROM staging.job_skills;
    DELETE FROM staging.postings;
    DELETE FROM staging.salaries;
    DELETE FROM staging.skills;


    /* 02.1 BENEFITS */

    INSERT INTO staging.benefits
    (
        job_id, inferred, type
    )
    SELECT
        TRY_CONVERT(BIGINT, C01),
        TRY_CONVERT(BIT, C02),
        NULLIF(LTRIM(RTRIM(C03)), '')
    FROM raw_load.benefits;


    /* 02.2 COMPANIES */

    INSERT INTO staging.companies
    (
        company_id, name, description, company_size,
        state, country, city, zip_code, address,
        url, url_original, url_type
    )
    SELECT
        TRY_CONVERT(BIGINT, C01),
        NULLIF(LTRIM(RTRIM(C02)), ''),
        NULLIF(LTRIM(RTRIM(C03)), ''),
        TRY_CONVERT(TINYINT, TRY_CONVERT(DECIMAL(10,2), C04)),
        NULLIF(LTRIM(RTRIM(C05)), ''),
        NULLIF(LTRIM(RTRIM(C06)), ''),
        NULLIF(LTRIM(RTRIM(C07)), ''),
        NULLIF(LTRIM(RTRIM(C08)), ''),
        NULLIF(LTRIM(RTRIM(C09)), ''),
        NULLIF(LTRIM(RTRIM(C10)), ''),
        NULLIF(LTRIM(RTRIM(C11)), ''),
        NULLIF(LTRIM(RTRIM(C12)), '')
    FROM raw_load.companies;


    /* 02.3 COMPANY INDUSTRIES */

    INSERT INTO staging.company_industries
    SELECT
        TRY_CONVERT(BIGINT, C01),
        NULLIF(LTRIM(RTRIM(C02)), '')
    FROM raw_load.company_industries;


    /* 02.4 COMPANY SPECIALITIES */

    INSERT INTO staging.company_specialities
    SELECT
        TRY_CONVERT(BIGINT, C01),
        NULLIF(LTRIM(RTRIM(C02)), '')
    FROM raw_load.company_specialities;


    /* 02.5 EMPLOYEE COUNTS */

    INSERT INTO staging.employee_counts
    SELECT
        TRY_CONVERT(BIGINT, C01),
        TRY_CONVERT(BIGINT, C02),
        TRY_CONVERT(BIGINT, C03),
        TRY_CONVERT(BIGINT, C04),
        TRY_CONVERT(DATETIME2(0), NULLIF(LTRIM(RTRIM(C05)), ''))
    FROM raw_load.employee_counts;


    /* 02.6 INDUSTRIES */

    INSERT INTO staging.industries
    SELECT
        TRY_CONVERT(BIGINT, C01),
        NULLIF(LTRIM(RTRIM(C02)), '')
    FROM raw_load.industries;


    /* 02.7 JOB INDUSTRIES */

    INSERT INTO staging.job_industries
    SELECT
        TRY_CONVERT(BIGINT, C01),
        TRY_CONVERT
        (
            BIGINT,
            REPLACE(
                REPLACE(
                    REPLACE(LTRIM(RTRIM(C02)), CHAR(13), ''),
                    CHAR(10), ''
                ),
                CHAR(9), ''
            )
        )
    FROM raw_load.job_industries;


    /* 02.8 JOB SKILLS */

    INSERT INTO staging.job_skills
    SELECT
        TRY_CONVERT(BIGINT, C01),
        NULLIF(LTRIM(RTRIM(C02)), '')
    FROM raw_load.job_skills;


    /* 02.9 POSTINGS */

    INSERT INTO staging.postings
    (
        job_id, company_name, title, description,
        max_salary, pay_period, location, company_id,
        views, med_salary, min_salary, formatted_work_type,
        applies, original_listed_time, remote_allowed,
        job_posting_url, application_url, application_type,
        expiry, closed_time, formatted_experience_level,
        skills_desc, listed_time, posting_domain, sponsored,
        work_type, currency, compensation_type,
        normalized_salary, zip_code, fips,
        original_listed_time_datetime_utc,
        listed_time_datetime_utc, expiry_datetime_utc,
        closed_time_datetime_utc, application_url_original,
        application_url_type, application_url_clean,
        url_cleaning_action
    )
    SELECT
        TRY_CONVERT(BIGINT, C01),
        NULLIF(LTRIM(RTRIM(C02)), ''),
        NULLIF(LTRIM(RTRIM(C03)), ''),
        NULLIF(LTRIM(RTRIM(C04)), ''),
        TRY_CONVERT(DECIMAL(18,2), C05),
        NULLIF(LTRIM(RTRIM(C06)), ''),
        NULLIF(LTRIM(RTRIM(C07)), ''),
        TRY_CONVERT(BIGINT, C08),

        CASE
            WHEN TRY_CONVERT(DECIMAL(18,2), C09) IS NOT NULL
             AND TRY_CONVERT(DECIMAL(18,2), C09)
                 = FLOOR(TRY_CONVERT(DECIMAL(18,2), C09))
            THEN TRY_CONVERT(BIGINT, TRY_CONVERT(DECIMAL(18,2), C09))
            ELSE NULL
        END,

        TRY_CONVERT(DECIMAL(18,2), C10),
        TRY_CONVERT(DECIMAL(18,2), C11),
        NULLIF(LTRIM(RTRIM(C12)), ''),

        CASE
            WHEN TRY_CONVERT(DECIMAL(18,2), C13) IS NOT NULL
             AND TRY_CONVERT(DECIMAL(18,2), C13)
                 = FLOOR(TRY_CONVERT(DECIMAL(18,2), C13))
            THEN TRY_CONVERT(BIGINT, TRY_CONVERT(DECIMAL(18,2), C13))
            ELSE NULL
        END,

        TRY_CONVERT(BIGINT, C14),

        CASE
            WHEN TRY_CONVERT(DECIMAL(18,2), C15) IN (0,1)
            THEN TRY_CONVERT(BIT, TRY_CONVERT(DECIMAL(18,2), C15))
            ELSE NULL
        END,

        NULLIF(LTRIM(RTRIM(C16)), ''),
        NULLIF(LTRIM(RTRIM(C17)), ''),
        NULLIF(LTRIM(RTRIM(C18)), ''),
        TRY_CONVERT(BIGINT, C19),
        TRY_CONVERT(BIGINT, C20),
        NULLIF(LTRIM(RTRIM(C21)), ''),
        NULLIF(LTRIM(RTRIM(C22)), ''),
        TRY_CONVERT(BIGINT, C23),
        NULLIF(LTRIM(RTRIM(C24)), ''),

        CASE
            WHEN TRY_CONVERT(DECIMAL(18,2), C25) IN (0,1)
            THEN TRY_CONVERT(BIT, TRY_CONVERT(DECIMAL(18,2), C25))
            ELSE NULL
        END,

        NULLIF(LTRIM(RTRIM(C26)), ''),
        NULLIF(LTRIM(RTRIM(C27)), ''),
        NULLIF(LTRIM(RTRIM(C28)), ''),
        TRY_CONVERT(DECIMAL(18,2), C29),
        NULLIF(LTRIM(RTRIM(C30)), ''),
        NULLIF(LTRIM(RTRIM(C31)), ''),

        TRY_CONVERT(DATETIME2(0), NULLIF(LTRIM(RTRIM(C32)), '')),
        TRY_CONVERT(DATETIME2(0), NULLIF(LTRIM(RTRIM(C33)), '')),
        TRY_CONVERT(DATETIME2(0), NULLIF(LTRIM(RTRIM(C34)), '')),
        TRY_CONVERT(DATETIME2(0), NULLIF(LTRIM(RTRIM(C35)), '')),

        NULLIF(LTRIM(RTRIM(C36)), ''),
        NULLIF(LTRIM(RTRIM(C37)), ''),
        NULLIF(LTRIM(RTRIM(C38)), ''),
        NULLIF(LTRIM(RTRIM(C39)), '')

    FROM raw_load.postings;


    /* 02.10 SALARIES */

    INSERT INTO staging.salaries
    SELECT
        TRY_CONVERT(BIGINT, C01),
        TRY_CONVERT(BIGINT, C02),
        TRY_CONVERT(DECIMAL(18,2), C03),
        TRY_CONVERT(DECIMAL(18,2), C04),
        TRY_CONVERT(DECIMAL(18,2), C05),
        NULLIF(LTRIM(RTRIM(C06)), ''),
        NULLIF(LTRIM(RTRIM(C07)), ''),
        NULLIF(LTRIM(RTRIM(C08)), '')
    FROM raw_load.salaries;


    /* 02.11 SKILLS */

    INSERT INTO staging.skills
    SELECT
        NULLIF(LTRIM(RTRIM(C01)), ''),
        NULLIF(LTRIM(RTRIM(C02)), '')
    FROM raw_load.skills;


    /* =====================================================
       SECTION 02.12: ROW COUNT VALIDATION
       ===================================================== */

    IF (SELECT COUNT_BIG(*) FROM raw_load.benefits)
       <> (SELECT COUNT_BIG(*) FROM staging.benefits)
        THROW 50001, 'Benefits row count mismatch.', 1;

    IF (SELECT COUNT_BIG(*) FROM raw_load.companies)
       <> (SELECT COUNT_BIG(*) FROM staging.companies)
        THROW 50002, 'Companies row count mismatch.', 1;

    IF (SELECT COUNT_BIG(*) FROM raw_load.company_industries)
       <> (SELECT COUNT_BIG(*) FROM staging.company_industries)
        THROW 50003, 'Company industries row count mismatch.', 1;

    IF (SELECT COUNT_BIG(*) FROM raw_load.company_specialities)
       <> (SELECT COUNT_BIG(*) FROM staging.company_specialities)
        THROW 50004, 'Company specialities row count mismatch.', 1;

    IF (SELECT COUNT_BIG(*) FROM raw_load.employee_counts)
       <> (SELECT COUNT_BIG(*) FROM staging.employee_counts)
        THROW 50005, 'Employee counts row count mismatch.', 1;

    IF (SELECT COUNT_BIG(*) FROM raw_load.industries)
       <> (SELECT COUNT_BIG(*) FROM staging.industries)
        THROW 50006, 'Industries row count mismatch.', 1;

    IF (SELECT COUNT_BIG(*) FROM raw_load.job_industries)
       <> (SELECT COUNT_BIG(*) FROM staging.job_industries)
        THROW 50007, 'Job industries row count mismatch.', 1;

    IF (SELECT COUNT_BIG(*) FROM raw_load.job_skills)
       <> (SELECT COUNT_BIG(*) FROM staging.job_skills)
        THROW 50008, 'Job skills row count mismatch.', 1;

    IF (SELECT COUNT_BIG(*) FROM raw_load.postings)
       <> (SELECT COUNT_BIG(*) FROM staging.postings)
        THROW 50009, 'Postings row count mismatch.', 1;

    IF (SELECT COUNT_BIG(*) FROM raw_load.salaries)
       <> (SELECT COUNT_BIG(*) FROM staging.salaries)
        THROW 50010, 'Salaries row count mismatch.', 1;

    IF (SELECT COUNT_BIG(*) FROM raw_load.skills)
       <> (SELECT COUNT_BIG(*) FROM staging.skills)
        THROW 50011, 'Skills row count mismatch.', 1;


    COMMIT TRANSACTION;

    PRINT 'STAGING LOAD COMPLETED SUCCESSFULLY';

END TRY
BEGIN CATCH

    IF XACT_STATE() <> 0
        ROLLBACK TRANSACTION;

    PRINT 'STAGING LOAD FAILED';
    THROW;

END CATCH;
GO


/* =========================================================
   SECTION 03: ROW COUNT VALIDATION REPORT
   ========================================================= */

SELECT
    Table_Name,
    Raw_Rows,
    Staging_Rows,
    Staging_Rows - Raw_Rows AS Difference,
    CASE WHEN Raw_Rows = Staging_Rows THEN 'PASS'
         ELSE 'FAIL' END AS Validation_Status
FROM
(
    SELECT 'benefits' AS Table_Name,
           (SELECT COUNT_BIG(*) FROM raw_load.benefits) AS Raw_Rows,
           (SELECT COUNT_BIG(*) FROM staging.benefits) AS Staging_Rows
    UNION ALL
    SELECT 'companies',
           (SELECT COUNT_BIG(*) FROM raw_load.companies),
           (SELECT COUNT_BIG(*) FROM staging.companies)
    UNION ALL
    SELECT 'company_industries',
           (SELECT COUNT_BIG(*) FROM raw_load.company_industries),
           (SELECT COUNT_BIG(*) FROM staging.company_industries)
    UNION ALL
    SELECT 'company_specialities',
           (SELECT COUNT_BIG(*) FROM raw_load.company_specialities),
           (SELECT COUNT_BIG(*) FROM staging.company_specialities)
    UNION ALL
    SELECT 'employee_counts',
           (SELECT COUNT_BIG(*) FROM raw_load.employee_counts),
           (SELECT COUNT_BIG(*) FROM staging.employee_counts)
    UNION ALL
    SELECT 'industries',
           (SELECT COUNT_BIG(*) FROM raw_load.industries),
           (SELECT COUNT_BIG(*) FROM staging.industries)
    UNION ALL
    SELECT 'job_industries',
           (SELECT COUNT_BIG(*) FROM raw_load.job_industries),
           (SELECT COUNT_BIG(*) FROM staging.job_industries)
    UNION ALL
    SELECT 'job_skills',
           (SELECT COUNT_BIG(*) FROM raw_load.job_skills),
           (SELECT COUNT_BIG(*) FROM staging.job_skills)
    UNION ALL
    SELECT 'postings',
           (SELECT COUNT_BIG(*) FROM raw_load.postings),
           (SELECT COUNT_BIG(*) FROM staging.postings)
    UNION ALL
    SELECT 'salaries',
           (SELECT COUNT_BIG(*) FROM raw_load.salaries),
           (SELECT COUNT_BIG(*) FROM staging.salaries)
    UNION ALL
    SELECT 'skills',
           (SELECT COUNT_BIG(*) FROM raw_load.skills),
           (SELECT COUNT_BIG(*) FROM staging.skills)
) AS RowValidation
ORDER BY Table_Name;
GO


/* =========================================================
   SECTION 04: CONVERSION VALIDATION
   ========================================================= */

SELECT
    'postings' AS Table_Name,
    COUNT_BIG(*) AS Total_Rows,
    COUNT_BIG(views) AS Valid_Views,
    COUNT_BIG(applies) AS Valid_Applies,
    COUNT_BIG(remote_allowed) AS Valid_Remote_Allowed,
    COUNT_BIG(sponsored) AS Valid_Sponsored
FROM staging.postings;

SELECT
    'job_industries' AS Table_Name,
    COUNT_BIG(*) AS Total_Rows,
    COUNT_BIG(industry_id) AS Valid_Industry_IDs,
    SUM(CASE WHEN industry_id IS NULL THEN 1 ELSE 0 END)
        AS Null_Industry_IDs
FROM staging.job_industries;
GO


/* =========================================================
   SECTION 05: NULL PRIMARY KEY AUDIT
   ========================================================= */

SELECT 'companies' AS Table_Name, COUNT_BIG(*) AS Null_Keys
FROM staging.companies WHERE company_id IS NULL
UNION ALL
SELECT 'industries', COUNT_BIG(*)
FROM staging.industries WHERE industry_id IS NULL
UNION ALL
SELECT 'postings', COUNT_BIG(*)
FROM staging.postings WHERE job_id IS NULL
UNION ALL
SELECT 'salaries', COUNT_BIG(*)
FROM staging.salaries WHERE salary_id IS NULL
UNION ALL
SELECT 'skills', COUNT_BIG(*)
FROM staging.skills WHERE skill_abr IS NULL;
GO


/* =========================================================
   SECTION 06: DUPLICATE AUDIT
   ========================================================= */

SELECT 'companies' AS Table_Name, COUNT_BIG(*) AS Duplicate_Groups
FROM
(
    SELECT company_id
    FROM staging.companies
    WHERE company_id IS NOT NULL
    GROUP BY company_id
    HAVING COUNT_BIG(*) > 1
) d

UNION ALL

SELECT 'industries', COUNT_BIG(*)
FROM
(
    SELECT industry_id
    FROM staging.industries
    WHERE industry_id IS NOT NULL
    GROUP BY industry_id
    HAVING COUNT_BIG(*) > 1
) d

UNION ALL

SELECT 'postings', COUNT_BIG(*)
FROM
(
    SELECT job_id
    FROM staging.postings
    WHERE job_id IS NOT NULL
    GROUP BY job_id
    HAVING COUNT_BIG(*) > 1
) d

UNION ALL

SELECT 'salaries', COUNT_BIG(*)
FROM
(
    SELECT salary_id
    FROM staging.salaries
    WHERE salary_id IS NOT NULL
    GROUP BY salary_id
    HAVING COUNT_BIG(*) > 1
) d

UNION ALL

SELECT 'skills', COUNT_BIG(*)
FROM
(
    SELECT skill_abr
    FROM staging.skills
    WHERE skill_abr IS NOT NULL
    GROUP BY skill_abr
    HAVING COUNT_BIG(*) > 1
) d;
GO


/* =========================================================
   SECTION 07: RELATIONSHIP AUDIT
   Orphan records are reported, never deleted.
   ========================================================= */

SELECT 'benefits -> postings' AS Relationship, COUNT_BIG(*) AS Orphan_Rows
FROM staging.benefits b
WHERE NOT EXISTS
(
    SELECT 1 FROM staging.postings p WHERE p.job_id = b.job_id
)
UNION ALL
SELECT 'company_industries -> companies', COUNT_BIG(*)
FROM staging.company_industries ci
WHERE NOT EXISTS
(
    SELECT 1 FROM staging.companies c WHERE c.company_id = ci.company_id
)
UNION ALL
SELECT 'company_specialities -> companies', COUNT_BIG(*)
FROM staging.company_specialities cs
WHERE NOT EXISTS
(
    SELECT 1 FROM staging.companies c WHERE c.company_id = cs.company_id
)
UNION ALL
SELECT 'employee_counts -> companies', COUNT_BIG(*)
FROM staging.employee_counts ec
WHERE NOT EXISTS
(
    SELECT 1 FROM staging.companies c WHERE c.company_id = ec.company_id
)
UNION ALL
SELECT 'postings -> companies', COUNT_BIG(*)
FROM staging.postings p
WHERE p.company_id IS NOT NULL
  AND NOT EXISTS
(
    SELECT 1 FROM staging.companies c WHERE c.company_id = p.company_id
)
UNION ALL
SELECT 'job_industries -> postings', COUNT_BIG(*)
FROM staging.job_industries ji
WHERE NOT EXISTS
(
    SELECT 1 FROM staging.postings p WHERE p.job_id = ji.job_id
)
UNION ALL
SELECT 'job_industries -> industries', COUNT_BIG(*)
FROM staging.job_industries ji
WHERE NOT EXISTS
(
    SELECT 1 FROM staging.industries i WHERE i.industry_id = ji.industry_id
)
UNION ALL
SELECT 'job_skills -> postings', COUNT_BIG(*)
FROM staging.job_skills js
WHERE NOT EXISTS
(
    SELECT 1 FROM staging.postings p WHERE p.job_id = js.job_id
)
UNION ALL
SELECT 'salaries -> postings', COUNT_BIG(*)
FROM staging.salaries s
WHERE NOT EXISTS
(
    SELECT 1 FROM staging.postings p WHERE p.job_id = s.job_id
);
GO


/* =========================================================
   SECTION 08: SALARY CONSISTENCY AUDIT
   ========================================================= */

SELECT
    'postings' AS Table_Name,
    COALESCE(SUM(CASE
        WHEN min_salary IS NOT NULL
         AND max_salary IS NOT NULL
         AND min_salary > max_salary
        THEN 1 ELSE 0 END), 0) AS Min_Greater_Than_Max,
    COALESCE(SUM(CASE
        WHEN min_salary IS NOT NULL
         AND med_salary IS NOT NULL
         AND med_salary < min_salary
        THEN 1 ELSE 0 END), 0) AS Median_Below_Min,
    COALESCE(SUM(CASE
        WHEN max_salary IS NOT NULL
         AND med_salary IS NOT NULL
         AND med_salary > max_salary
        THEN 1 ELSE 0 END), 0) AS Median_Above_Max
FROM staging.postings

UNION ALL

SELECT
    'salaries',
    COALESCE(SUM(CASE
        WHEN min_salary IS NOT NULL
         AND max_salary IS NOT NULL
         AND min_salary > max_salary
        THEN 1 ELSE 0 END), 0),
    COALESCE(SUM(CASE
        WHEN min_salary IS NOT NULL
         AND med_salary IS NOT NULL
         AND med_salary < min_salary
        THEN 1 ELSE 0 END), 0),
    COALESCE(SUM(CASE
        WHEN max_salary IS NOT NULL
         AND med_salary IS NOT NULL
         AND med_salary > max_salary
        THEN 1 ELSE 0 END), 0)
FROM staging.salaries;
GO


/* =========================================================
   SECTION 09: NEGATIVE VALUES AUDIT
   ========================================================= */

SELECT 'employee_counts.employee_count' AS Column_Name,
       COUNT_BIG(*) AS Negative_Values
FROM staging.employee_counts WHERE employee_count < 0

UNION ALL
SELECT 'employee_counts.follower_count', COUNT_BIG(*)
FROM staging.employee_counts WHERE follower_count < 0

UNION ALL
SELECT 'postings.views', COUNT_BIG(*)
FROM staging.postings WHERE views < 0

UNION ALL
SELECT 'postings.applies', COUNT_BIG(*)
FROM staging.postings WHERE applies < 0

UNION ALL
SELECT 'postings.max_salary', COUNT_BIG(*)
FROM staging.postings WHERE max_salary < 0

UNION ALL
SELECT 'postings.med_salary', COUNT_BIG(*)
FROM staging.postings WHERE med_salary < 0

UNION ALL
SELECT 'postings.min_salary', COUNT_BIG(*)
FROM staging.postings WHERE min_salary < 0

UNION ALL
SELECT 'postings.normalized_salary', COUNT_BIG(*)
FROM staging.postings WHERE normalized_salary < 0

UNION ALL
SELECT 'salaries.max_salary', COUNT_BIG(*)
FROM staging.salaries WHERE max_salary < 0

UNION ALL
SELECT 'salaries.med_salary', COUNT_BIG(*)
FROM staging.salaries WHERE med_salary < 0

UNION ALL
SELECT 'salaries.min_salary', COUNT_BIG(*)
FROM staging.salaries WHERE min_salary < 0;
GO


/* =========================================================
   END OF PAGE 03
   STAGING CLEANING AND DATA QUALITY AUDIT
   ========================================================= */
