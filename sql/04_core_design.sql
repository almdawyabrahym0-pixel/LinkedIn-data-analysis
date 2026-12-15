
/* ============================================================
   PROJECT  : LinkedIn Analytics
   DATABASE : LinkedInAnalyticsDB
   PAGE     : 04_CORE_Design.sql

   PURPOSE:
   1. Create normalized CORE tables.
   2. Create Primary Keys.
   3. Create valid Foreign Keys.
   4. Preserve orphan records in EXCEPTIONS.
   5. Preserve all source records.
   6. Validate source-to-core reconciliation.
   7. Audit duplicates and relationships.
   8. Generate final validation reports.

   SOURCE:
   staging schema.

   IMPORTANT:
   - raw_load is NEVER modified.
   - staging is NEVER modified.
   - Core and Exceptions are rebuilt on every execution.
   - All operations run inside one transaction.
   - No source records are intentionally deleted.
   ============================================================ */

USE LinkedInAnalyticsDB;
GO

SET NOCOUNT ON;
SET XACT_ABORT ON;

BEGIN TRY

    BEGIN TRANSACTION;

    /* ========================================================
       STEP 01: ENSURE SCHEMAS
       ======================================================== */

    IF SCHEMA_ID(N'core') IS NULL
        EXEC(N'CREATE SCHEMA core');

    IF SCHEMA_ID(N'exceptions') IS NULL
        EXEC(N'CREATE SCHEMA exceptions');


    /* ========================================================
       STEP 02: DROP PREVIOUS PAGE 04 TABLES
       ======================================================== */

    DROP TABLE IF EXISTS core.benefits;
    DROP TABLE IF EXISTS core.job_industries;
    DROP TABLE IF EXISTS core.job_skills;
    DROP TABLE IF EXISTS core.salaries;
    DROP TABLE IF EXISTS core.employee_counts;
    DROP TABLE IF EXISTS core.company_industries;
    DROP TABLE IF EXISTS core.company_specialities;
    DROP TABLE IF EXISTS core.postings;
    DROP TABLE IF EXISTS core.companies;
    DROP TABLE IF EXISTS core.industries;
    DROP TABLE IF EXISTS core.skills;

    DROP TABLE IF EXISTS exceptions.benefits_orphan;
    DROP TABLE IF EXISTS exceptions.job_industries_orphan;
    DROP TABLE IF EXISTS exceptions.job_skills_orphan;
    DROP TABLE IF EXISTS exceptions.salaries_orphan;


    /* ========================================================
       STEP 03: CREATE CORE ENTITY TABLES
       ======================================================== */

    SELECT TOP (0) *
    INTO core.companies
    FROM staging.companies;

    SELECT TOP (0) *
    INTO core.industries
    FROM staging.industries;

    SELECT TOP (0)
        CAST(skill_abr AS NVARCHAR(450)) AS skill_abr,
        skill_name
    INTO core.skills
    FROM staging.skills
    WHERE 1 = 0;

    SELECT TOP (0) *
    INTO core.postings
    FROM staging.postings;

    SELECT TOP (0) *
    INTO core.salaries
    FROM staging.salaries;

    SELECT TOP (0)
        IDENTITY(BIGINT, 1, 1) AS employee_count_id,
        company_id,
        employee_count,
        follower_count,
        time_recorded,
        time_recorded_datetime_utc
    INTO core.employee_counts
    FROM staging.employee_counts;


    /* ========================================================
       STEP 04: CREATE CORE BRIDGE TABLES
       ======================================================== */

    SELECT TOP (0)
        IDENTITY(BIGINT, 1, 1) AS company_industry_id,
        company_id,
        industry
    INTO core.company_industries
    FROM staging.company_industries;

    SELECT TOP (0)
        IDENTITY(BIGINT, 1, 1) AS company_speciality_id,
        company_id,
        speciality
    INTO core.company_specialities
    FROM staging.company_specialities;

    SELECT TOP (0)
        IDENTITY(BIGINT, 1, 1) AS job_industry_id,
        job_id,
        industry_id
    INTO core.job_industries
    FROM staging.job_industries;

    SELECT TOP (0)
        IDENTITY(BIGINT, 1, 1) AS job_skill_id,
        job_id,
        CAST(skill_abr AS NVARCHAR(450)) AS skill_abr
    INTO core.job_skills
    FROM staging.job_skills;

    SELECT TOP (0)
        IDENTITY(BIGINT, 1, 1) AS benefit_id,
        job_id,
        inferred,
        [type]
    INTO core.benefits
    FROM staging.benefits;


    /* ========================================================
       STEP 05: CREATE EXCEPTION TABLES
       ======================================================== */

    SELECT TOP (0)
        *,
        CAST(NULL AS NVARCHAR(200)) AS exception_reason
    INTO exceptions.benefits_orphan
    FROM staging.benefits;

    SELECT TOP (0)
        *,
        CAST(NULL AS NVARCHAR(200)) AS exception_reason
    INTO exceptions.job_industries_orphan
    FROM staging.job_industries;

    SELECT TOP (0)
        *,
        CAST(NULL AS NVARCHAR(200)) AS exception_reason
    INTO exceptions.job_skills_orphan
    FROM staging.job_skills;

    SELECT TOP (0)
        *,
        CAST(NULL AS NVARCHAR(200)) AS exception_reason
    INTO exceptions.salaries_orphan
    FROM staging.salaries;


    /* ========================================================
       STEP 06: VALIDATE SKILL KEY LENGTH
       NVARCHAR(450) supports up to 900 bytes.
       ======================================================== */

    IF EXISTS
    (
        SELECT 1
        FROM staging.skills
        WHERE DATALENGTH(skill_abr) > 900
    )
        THROW 51001,
              'Skill abbreviation exceeds NVARCHAR(450).',
              1;

    IF EXISTS
    (
        SELECT 1
        FROM staging.job_skills
        WHERE DATALENGTH(skill_abr) > 900
    )
        THROW 51002,
              'Job skill abbreviation exceeds NVARCHAR(450).',
              1;


    /* ========================================================
       STEP 07: MAKE KEY COLUMNS NOT NULL
       ======================================================== */

    ALTER TABLE core.companies
        ALTER COLUMN company_id BIGINT NOT NULL;

    ALTER TABLE core.industries
        ALTER COLUMN industry_id BIGINT NOT NULL;

    ALTER TABLE core.skills
        ALTER COLUMN skill_abr NVARCHAR(450) NOT NULL;

    ALTER TABLE core.postings
        ALTER COLUMN job_id BIGINT NOT NULL;

    ALTER TABLE core.salaries
        ALTER COLUMN salary_id BIGINT NOT NULL;

    ALTER TABLE core.company_industries
        ALTER COLUMN company_id BIGINT NOT NULL;

    ALTER TABLE core.company_specialities
        ALTER COLUMN company_id BIGINT NOT NULL;

    ALTER TABLE core.job_industries
        ALTER COLUMN job_id BIGINT NOT NULL;

    ALTER TABLE core.job_industries
        ALTER COLUMN industry_id BIGINT NOT NULL;

    ALTER TABLE core.job_skills
        ALTER COLUMN job_id BIGINT NOT NULL;

    ALTER TABLE core.job_skills
        ALTER COLUMN skill_abr NVARCHAR(450) NOT NULL;

    ALTER TABLE core.benefits
        ALTER COLUMN job_id BIGINT NOT NULL;

    ALTER TABLE core.employee_counts
        ALTER COLUMN company_id BIGINT NOT NULL;


    /* ========================================================
       STEP 08: LOAD ENTITY TABLES
       ======================================================== */

    INSERT INTO core.companies
    SELECT *
    FROM staging.companies;

    INSERT INTO core.industries
    SELECT *
    FROM staging.industries;

    INSERT INTO core.skills
        (skill_abr, skill_name)
    SELECT
        skill_abr,
        skill_name
    FROM staging.skills;

    INSERT INTO core.postings
    SELECT *
    FROM staging.postings;

    PRINT 'STEP 08: ENTITY TABLES LOADED';


    /* ========================================================
       STEP 09: LOAD COMPANY RELATIONSHIPS
       ======================================================== */

    INSERT INTO core.company_industries
        (company_id, industry)
    SELECT
        ci.company_id,
        ci.industry
    FROM staging.company_industries ci
    WHERE EXISTS
    (
        SELECT 1
        FROM core.companies c
        WHERE c.company_id = ci.company_id
    );

    INSERT INTO core.company_specialities
        (company_id, speciality)
    SELECT
        cs.company_id,
        cs.speciality
    FROM staging.company_specialities cs
    WHERE EXISTS
    (
        SELECT 1
        FROM core.companies c
        WHERE c.company_id = cs.company_id
    );

    INSERT INTO core.employee_counts
    (
        company_id,
        employee_count,
        follower_count,
        time_recorded,
        time_recorded_datetime_utc
    )
    SELECT
        ec.company_id,
        ec.employee_count,
        ec.follower_count,
        ec.time_recorded,
        ec.time_recorded_datetime_utc
    FROM staging.employee_counts ec
    WHERE EXISTS
    (
        SELECT 1
        FROM core.companies c
        WHERE c.company_id = ec.company_id
    );

    PRINT 'STEP 09: COMPANY RELATIONSHIPS LOADED';


    /* ========================================================
       STEP 10: LOAD VALID BENEFITS
       ======================================================== */

    INSERT INTO core.benefits
        (job_id, inferred, [type])
    SELECT
        b.job_id,
        b.inferred,
        b.[type]
    FROM staging.benefits b
    WHERE EXISTS
    (
        SELECT 1
        FROM core.postings p
        WHERE p.job_id = b.job_id
    );


    /* ========================================================
       STEP 11: LOAD VALID JOB INDUSTRIES
       ======================================================== */

    INSERT INTO core.job_industries
        (job_id, industry_id)
    SELECT
        ji.job_id,
        ji.industry_id
    FROM staging.job_industries ji
    WHERE EXISTS
    (
        SELECT 1
        FROM core.postings p
        WHERE p.job_id = ji.job_id
    )
    AND EXISTS
    (
        SELECT 1
        FROM core.industries i
        WHERE i.industry_id = ji.industry_id
    );


    /* ========================================================
       STEP 12: LOAD VALID JOB SKILLS
       ======================================================== */

    INSERT INTO core.job_skills
        (job_id, skill_abr)
    SELECT
        js.job_id,
        js.skill_abr
    FROM staging.job_skills js
    WHERE EXISTS
    (
        SELECT 1
        FROM core.postings p
        WHERE p.job_id = js.job_id
    )
    AND EXISTS
    (
        SELECT 1
        FROM core.skills s
        WHERE s.skill_abr = js.skill_abr
    );


    /* ========================================================
       STEP 13: LOAD VALID SALARIES
       ======================================================== */

    INSERT INTO core.salaries
    (
        salary_id,
        job_id,
        max_salary,
        med_salary,
        min_salary,
        pay_period,
        currency,
        compensation_type
    )
    SELECT
        s.salary_id,
        s.job_id,
        s.max_salary,
        s.med_salary,
        s.min_salary,
        s.pay_period,
        s.currency,
        s.compensation_type
    FROM staging.salaries s
    WHERE EXISTS
    (
        SELECT 1
        FROM core.postings p
        WHERE p.job_id = s.job_id
    );

    PRINT 'STEP 10-13: JOB RELATIONSHIPS AND SALARIES LOADED';


    /* ========================================================
       STEP 14: PRESERVE ORPHAN BENEFITS
       ======================================================== */

    INSERT INTO exceptions.benefits_orphan
    SELECT
        b.*,
        N'Job ID not found in core.postings'
    FROM staging.benefits b
    WHERE NOT EXISTS
    (
        SELECT 1
        FROM core.postings p
        WHERE p.job_id = b.job_id
    );


    /* ========================================================
       STEP 15: PRESERVE ORPHAN JOB INDUSTRIES
       ======================================================== */

    INSERT INTO exceptions.job_industries_orphan
    SELECT
        ji.*,
        CASE
            WHEN NOT EXISTS
            (
                SELECT 1
                FROM core.postings p
                WHERE p.job_id = ji.job_id
            )
            AND NOT EXISTS
            (
                SELECT 1
                FROM core.industries i
                WHERE i.industry_id = ji.industry_id
            )
            THEN N'Job ID and Industry ID not found'

            WHEN NOT EXISTS
            (
                SELECT 1
                FROM core.postings p
                WHERE p.job_id = ji.job_id
            )
            THEN N'Job ID not found in core.postings'

            ELSE N'Industry ID not found in core.industries'
        END
    FROM staging.job_industries ji
    WHERE NOT EXISTS
    (
        SELECT 1
        FROM core.postings p
        WHERE p.job_id = ji.job_id
    )
    OR NOT EXISTS
    (
        SELECT 1
        FROM core.industries i
        WHERE i.industry_id = ji.industry_id
    );


    /* ========================================================
       STEP 16: PRESERVE ORPHAN JOB SKILLS
       ======================================================== */

    INSERT INTO exceptions.job_skills_orphan
    SELECT
        js.*,
        CASE
            WHEN NOT EXISTS
            (
                SELECT 1
                FROM core.postings p
                WHERE p.job_id = js.job_id
            )
            AND NOT EXISTS
            (
                SELECT 1
                FROM core.skills s
                WHERE s.skill_abr = js.skill_abr
            )
            THEN N'Job ID and Skill abbreviation not found'

            WHEN NOT EXISTS
            (
                SELECT 1
                FROM core.postings p
                WHERE p.job_id = js.job_id
            )
            THEN N'Job ID not found in core.postings'

            ELSE N'Skill abbreviation not found in core.skills'
        END
    FROM staging.job_skills js
    WHERE NOT EXISTS
    (
        SELECT 1
        FROM core.postings p
        WHERE p.job_id = js.job_id
    )
    OR NOT EXISTS
    (
        SELECT 1
        FROM core.skills s
        WHERE s.skill_abr = js.skill_abr
    );


    /* ========================================================
       STEP 17: PRESERVE ORPHAN SALARIES
       ======================================================== */

    INSERT INTO exceptions.salaries_orphan
    SELECT
        s.*,
        N'Job ID not found in core.postings'
    FROM staging.salaries s
    WHERE NOT EXISTS
    (
        SELECT 1
        FROM core.postings p
        WHERE p.job_id = s.job_id
    );

    PRINT 'STEP 14-17: ORPHAN RECORDS PRESERVED';


    /* ========================================================
       STEP 18: CREATE PRIMARY KEYS
       ======================================================== */

    ALTER TABLE core.companies
        ADD CONSTRAINT PK_core_companies
        PRIMARY KEY CLUSTERED (company_id);

    ALTER TABLE core.industries
        ADD CONSTRAINT PK_core_industries
        PRIMARY KEY CLUSTERED (industry_id);

    ALTER TABLE core.skills
        ADD CONSTRAINT PK_core_skills
        PRIMARY KEY CLUSTERED (skill_abr);

    ALTER TABLE core.postings
        ADD CONSTRAINT PK_core_postings
        PRIMARY KEY CLUSTERED (job_id);

    ALTER TABLE core.salaries
        ADD CONSTRAINT PK_core_salaries
        PRIMARY KEY CLUSTERED (salary_id);

    ALTER TABLE core.employee_counts
        ADD CONSTRAINT PK_core_employee_counts
        PRIMARY KEY CLUSTERED (employee_count_id);

    ALTER TABLE core.company_industries
        ADD CONSTRAINT PK_core_company_industries
        PRIMARY KEY CLUSTERED (company_industry_id);

    ALTER TABLE core.company_specialities
        ADD CONSTRAINT PK_core_company_specialities
        PRIMARY KEY CLUSTERED (company_speciality_id);

    ALTER TABLE core.job_industries
        ADD CONSTRAINT PK_core_job_industries
        PRIMARY KEY CLUSTERED (job_industry_id);

    ALTER TABLE core.job_skills
        ADD CONSTRAINT PK_core_job_skills
        PRIMARY KEY CLUSTERED (job_skill_id);

    ALTER TABLE core.benefits
        ADD CONSTRAINT PK_core_benefits
        PRIMARY KEY CLUSTERED (benefit_id);


    /* ========================================================
       STEP 19: CREATE VALID FOREIGN KEYS
       ======================================================== */

    ALTER TABLE core.company_industries
        ADD CONSTRAINT FK_core_company_industries_companies
        FOREIGN KEY (company_id)
        REFERENCES core.companies(company_id);

    ALTER TABLE core.company_specialities
        ADD CONSTRAINT FK_core_company_specialities_companies
        FOREIGN KEY (company_id)
        REFERENCES core.companies(company_id);

    ALTER TABLE core.employee_counts
        ADD CONSTRAINT FK_core_employee_counts_companies
        FOREIGN KEY (company_id)
        REFERENCES core.companies(company_id);

    ALTER TABLE core.job_industries
        ADD CONSTRAINT FK_core_job_industries_postings
        FOREIGN KEY (job_id)
        REFERENCES core.postings(job_id);

    ALTER TABLE core.job_industries
        ADD CONSTRAINT FK_core_job_industries_industries
        FOREIGN KEY (industry_id)
        REFERENCES core.industries(industry_id);

    ALTER TABLE core.job_skills
        ADD CONSTRAINT FK_core_job_skills_postings
        FOREIGN KEY (job_id)
        REFERENCES core.postings(job_id);

    ALTER TABLE core.job_skills
        ADD CONSTRAINT FK_core_job_skills_skills
        FOREIGN KEY (skill_abr)
        REFERENCES core.skills(skill_abr);

    ALTER TABLE core.benefits
        ADD CONSTRAINT FK_core_benefits_postings
        FOREIGN KEY (job_id)
        REFERENCES core.postings(job_id);

    ALTER TABLE core.salaries
        ADD CONSTRAINT FK_core_salaries_postings
        FOREIGN KEY (job_id)
        REFERENCES core.postings(job_id);

    PRINT 'STEP 18-19: PRIMARY AND FOREIGN KEYS CREATED';


    /* ========================================================
       STEP 20: SOURCE-TO-CORE RECONCILIATION
       ======================================================== */

    CREATE TABLE #Reconciliation
    (
        table_name NVARCHAR(100),
        source_rows BIGINT,
        core_rows BIGINT,
        exception_rows BIGINT,
        total_preserved BIGINT,
        validation_status NVARCHAR(20)
    );


    INSERT INTO #Reconciliation

    SELECT
        N'companies',
        (SELECT COUNT_BIG(*) FROM staging.companies),
        (SELECT COUNT_BIG(*) FROM core.companies),
        0,
        (SELECT COUNT_BIG(*) FROM core.companies),
        CASE
            WHEN (SELECT COUNT_BIG(*) FROM staging.companies)
               = (SELECT COUNT_BIG(*) FROM core.companies)
            THEN N'PASS' ELSE N'FAIL'
        END

    UNION ALL

    SELECT
        N'industries',
        (SELECT COUNT_BIG(*) FROM staging.industries),
        (SELECT COUNT_BIG(*) FROM core.industries),
        0,
        (SELECT COUNT_BIG(*) FROM core.industries),
        CASE
            WHEN (SELECT COUNT_BIG(*) FROM staging.industries)
               = (SELECT COUNT_BIG(*) FROM core.industries)
            THEN N'PASS' ELSE N'FAIL'
        END

    UNION ALL

    SELECT
        N'skills',
        (SELECT COUNT_BIG(*) FROM staging.skills),
        (SELECT COUNT_BIG(*) FROM core.skills),
        0,
        (SELECT COUNT_BIG(*) FROM core.skills),
        CASE
            WHEN (SELECT COUNT_BIG(*) FROM staging.skills)
               = (SELECT COUNT_BIG(*) FROM core.skills)
            THEN N'PASS' ELSE N'FAIL'
        END

    UNION ALL

    SELECT
        N'postings',
        (SELECT COUNT_BIG(*) FROM staging.postings),
        (SELECT COUNT_BIG(*) FROM core.postings),
        0,
        (SELECT COUNT_BIG(*) FROM core.postings),
        CASE
            WHEN (SELECT COUNT_BIG(*) FROM staging.postings)
               = (SELECT COUNT_BIG(*) FROM core.postings)
            THEN N'PASS' ELSE N'FAIL'
        END

    UNION ALL

    SELECT
        N'benefits',
        (SELECT COUNT_BIG(*) FROM staging.benefits),
        (SELECT COUNT_BIG(*) FROM core.benefits),
        (SELECT COUNT_BIG(*) FROM exceptions.benefits_orphan),
        (SELECT COUNT_BIG(*) FROM core.benefits)
            + (SELECT COUNT_BIG(*) FROM exceptions.benefits_orphan),
        CASE
            WHEN (SELECT COUNT_BIG(*) FROM staging.benefits)
               = (SELECT COUNT_BIG(*) FROM core.benefits)
               + (SELECT COUNT_BIG(*) FROM exceptions.benefits_orphan)
            THEN N'PASS' ELSE N'FAIL'
        END

    UNION ALL

    SELECT
        N'company_industries',
        (SELECT COUNT_BIG(*) FROM staging.company_industries),
        (SELECT COUNT_BIG(*) FROM core.company_industries),
        0,
        (SELECT COUNT_BIG(*) FROM core.company_industries),
        CASE
            WHEN (SELECT COUNT_BIG(*) FROM staging.company_industries)
               = (SELECT COUNT_BIG(*) FROM core.company_industries)
            THEN N'PASS' ELSE N'FAIL'
        END

    UNION ALL

    SELECT
        N'company_specialities',
        (SELECT COUNT_BIG(*) FROM staging.company_specialities),
        (SELECT COUNT_BIG(*) FROM core.company_specialities),
        0,
        (SELECT COUNT_BIG(*) FROM core.company_specialities),
        CASE
            WHEN (SELECT COUNT_BIG(*) FROM staging.company_specialities)
               = (SELECT COUNT_BIG(*) FROM core.company_specialities)
            THEN N'PASS' ELSE N'FAIL'
        END

    UNION ALL

    SELECT
        N'employee_counts',
        (SELECT COUNT_BIG(*) FROM staging.employee_counts),
        (SELECT COUNT_BIG(*) FROM core.employee_counts),
        0,
        (SELECT COUNT_BIG(*) FROM core.employee_counts),
        CASE
            WHEN (SELECT COUNT_BIG(*) FROM staging.employee_counts)
               = (SELECT COUNT_BIG(*) FROM core.employee_counts)
            THEN N'PASS' ELSE N'FAIL'
        END

    UNION ALL

    SELECT
        N'job_industries',
        (SELECT COUNT_BIG(*) FROM staging.job_industries),
        (SELECT COUNT_BIG(*) FROM core.job_industries),
        (SELECT COUNT_BIG(*) FROM exceptions.job_industries_orphan),
        (SELECT COUNT_BIG(*) FROM core.job_industries)
            + (SELECT COUNT_BIG(*) FROM exceptions.job_industries_orphan),
        CASE
            WHEN (SELECT COUNT_BIG(*) FROM staging.job_industries)
               = (SELECT COUNT_BIG(*) FROM core.job_industries)
               + (SELECT COUNT_BIG(*) FROM exceptions.job_industries_orphan)
            THEN N'PASS' ELSE N'FAIL'
        END

    UNION ALL

    SELECT
        N'job_skills',
        (SELECT COUNT_BIG(*) FROM staging.job_skills),
        (SELECT COUNT_BIG(*) FROM core.job_skills),
        (SELECT COUNT_BIG(*) FROM exceptions.job_skills_orphan),
        (SELECT COUNT_BIG(*) FROM core.job_skills)
            + (SELECT COUNT_BIG(*) FROM exceptions.job_skills_orphan),
        CASE
            WHEN (SELECT COUNT_BIG(*) FROM staging.job_skills)
               = (SELECT COUNT_BIG(*) FROM core.job_skills)
               + (SELECT COUNT_BIG(*) FROM exceptions.job_skills_orphan)
            THEN N'PASS' ELSE N'FAIL'
        END

    UNION ALL

    SELECT
        N'salaries',
        (SELECT COUNT_BIG(*) FROM staging.salaries),
        (SELECT COUNT_BIG(*) FROM core.salaries),
        (SELECT COUNT_BIG(*) FROM exceptions.salaries_orphan),
        (SELECT COUNT_BIG(*) FROM core.salaries)
            + (SELECT COUNT_BIG(*) FROM exceptions.salaries_orphan),
        CASE
            WHEN (SELECT COUNT_BIG(*) FROM staging.salaries)
               = (SELECT COUNT_BIG(*) FROM core.salaries)
               + (SELECT COUNT_BIG(*) FROM exceptions.salaries_orphan)
            THEN N'PASS' ELSE N'FAIL'
        END;


    /* ========================================================
       STEP 21: DUPLICATE AUDIT
       ======================================================== */

    SELECT
        N'companies' AS table_name,
        COUNT_BIG(*) - COUNT_BIG(DISTINCT company_id)
            AS duplicate_count
    FROM core.companies

    UNION ALL

    SELECT
        N'industries',
        COUNT_BIG(*) - COUNT_BIG(DISTINCT industry_id)
    FROM core.industries

    UNION ALL

    SELECT
        N'postings',
        COUNT_BIG(*) - COUNT_BIG(DISTINCT job_id)
    FROM core.postings

    UNION ALL

    SELECT
        N'salaries',
        COUNT_BIG(*) - COUNT_BIG(DISTINCT salary_id)
    FROM core.salaries

    UNION ALL

    SELECT
        N'skills',
        COUNT_BIG(*) - COUNT_BIG(DISTINCT skill_abr)
    FROM core.skills;


    /* ========================================================
       STEP 22: ORPHAN RECORD SUMMARY
       ======================================================== */

    SELECT
        N'benefits' AS table_name,
        COUNT_BIG(*) AS orphan_rows
    FROM exceptions.benefits_orphan

    UNION ALL

    SELECT
        N'job_industries',
        COUNT_BIG(*)
    FROM exceptions.job_industries_orphan

    UNION ALL

    SELECT
        N'job_skills',
        COUNT_BIG(*)
    FROM exceptions.job_skills_orphan

    UNION ALL

    SELECT
        N'salaries',
        COUNT_BIG(*)
    FROM exceptions.salaries_orphan;


    /* ========================================================
       STEP 23: POSTINGS-COMPANY RELATIONSHIP AUDIT
       ======================================================== */

    SELECT
        COUNT_BIG(*) AS total_postings,

        SUM
        (
            CASE
                WHEN p.company_id IS NULL THEN 1
                ELSE 0
            END
        ) AS missing_company_id,

        SUM
        (
            CASE
                WHEN p.company_id IS NOT NULL
                 AND c.company_id IS NULL THEN 1
                ELSE 0
            END
        ) AS unmatched_company_id,

        SUM
        (
            CASE
                WHEN c.company_id IS NOT NULL THEN 1
                ELSE 0
            END
        ) AS matched_company_id

    FROM core.postings p
    LEFT JOIN core.companies c
        ON p.company_id = c.company_id;


    /* ========================================================
       STEP 24: FOREIGN KEY VALIDATION
       ======================================================== */

    SELECT
        fk.name AS foreign_key_name,
        OBJECT_SCHEMA_NAME(fk.parent_object_id) AS schema_name,
        OBJECT_NAME(fk.parent_object_id) AS child_table,
        OBJECT_NAME(fk.referenced_object_id) AS parent_table,
        fk.is_disabled,
        fk.is_not_trusted
    FROM sys.foreign_keys fk
    WHERE OBJECT_SCHEMA_NAME(fk.parent_object_id) = N'core'
    ORDER BY fk.name;


    /* ========================================================
       STEP 25: RECONCILIATION REPORT
       ======================================================== */

    SELECT
        table_name,
        source_rows,
        core_rows,
        exception_rows,
        total_preserved,
        validation_status
    FROM #Reconciliation
    ORDER BY table_name;


    /* ========================================================
       STEP 26: FINAL VALIDATION SUMMARY
       ======================================================== */

    SELECT
        COUNT(*) AS total_tables_checked,

        SUM
        (
            CASE
                WHEN validation_status = N'PASS'
                THEN 1 ELSE 0
            END
        ) AS passed_tables,

        SUM
        (
            CASE
                WHEN validation_status = N'FAIL'
                THEN 1 ELSE 0
            END
        ) AS failed_tables,

        CASE
            WHEN MIN
            (
                CASE
                    WHEN validation_status = N'PASS'
                    THEN 1 ELSE 0
                END
            ) = 1
            THEN N'PAGE 04 VALIDATION PASSED'
            ELSE N'PAGE 04 VALIDATION FAILED'
        END AS final_status

    FROM #Reconciliation;


    /* ========================================================
       STEP 27: FINAL SAFETY CHECK
       ======================================================== */

    IF EXISTS
    (
        SELECT 1
        FROM #Reconciliation
        WHERE validation_status <> N'PASS'
    )
    BEGIN
        THROW 51004,
              'Core reconciliation failed. Transaction rolled back.',
              1;
    END;


    /* ========================================================
       STEP 28: COMMIT TRANSACTION
       ======================================================== */

    DROP TABLE #Reconciliation;

    COMMIT TRANSACTION;

    PRINT '==============================================';
    PRINT 'PAGE 04 COMPLETED SUCCESSFULLY';
    PRINT 'CORE TABLES CREATED';
    PRINT 'PRIMARY KEYS CREATED';
    PRINT 'FOREIGN KEYS CREATED';
    PRINT 'ORPHAN RECORDS PRESERVED';
    PRINT 'SOURCE DATA RECONCILED';
    PRINT 'RAW AND STAGING NOT MODIFIED';
    PRINT '==============================================';

END TRY

BEGIN CATCH

    IF @@TRANCOUNT > 0
        ROLLBACK TRANSACTION;

    PRINT '==============================================';
    PRINT 'PAGE 04 EXECUTION FAILED';
    PRINT 'TRANSACTION ROLLED BACK';
    PRINT '==============================================';

    PRINT ERROR_MESSAGE();

    THROW;

END CATCH;
GO
