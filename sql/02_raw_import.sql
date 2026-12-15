
USE LinkedInAnalyticsDB;
GO

SET NOCOUNT ON;

-- =====================================================
-- LINKEDIN DATA ANALYSIS PROJECT
-- PAGE 02: RAW DATA IMPORT & VALIDATION
-- =====================================================

-- =====================================================
-- STEP 1: IMPORT REMAINING TABLES
-- Only import tables if they are currently empty.
-- Existing imported data will NOT be duplicated.
-- =====================================================

-- 1. INDUSTRIES

IF NOT EXISTS (SELECT 1 FROM raw_load.industries)
BEGIN
    BULK INSERT raw_load.industries
    FROM 'D:\DA.HEMA\Data\MY-Work\LinkedIn\Python script\SQL_Server_Export\industries.csv'
    WITH
    (
        FORMAT = 'CSV',
        FIRSTROW = 2,
        FIELDQUOTE = '"',
        CODEPAGE = '65001',
        TABLOCK
    );
END;
GO

-- 2. COMPANY INDUSTRIES

IF NOT EXISTS (SELECT 1 FROM raw_load.company_industries)
BEGIN
    BULK INSERT raw_load.company_industries
    FROM 'D:\DA.HEMA\Data\MY-Work\LinkedIn\Python script\SQL_Server_Export\company_industries.csv'
    WITH
    (
        FORMAT = 'CSV',
        FIRSTROW = 2,
        FIELDQUOTE = '"',
        CODEPAGE = '65001',
        TABLOCK
    );
END;
GO

-- 3. COMPANY SPECIALITIES

IF NOT EXISTS (SELECT 1 FROM raw_load.company_specialities)
BEGIN
    BULK INSERT raw_load.company_specialities
    FROM 'D:\DA.HEMA\Data\MY-Work\LinkedIn\Python script\SQL_Server_Export\company_specialities.csv'
    WITH
    (
        FORMAT = 'CSV',
        FIRSTROW = 2,
        FIELDQUOTE = '"',
        CODEPAGE = '65001',
        TABLOCK
    );
END;
GO

-- =====================================================
-- STEP 2: RAW LOAD VALIDATION
-- Check all imported tables, columns and row counts.
-- =====================================================

SELECT
    s.name AS Schema_Name,
    t.name AS Table_Name,
    COUNT(DISTINCT c.column_id) AS Column_Count,
    COALESCE(p.Total_Rows, 0) AS Total_Rows,

    CASE
        WHEN COALESCE(p.Total_Rows, 0) > 0
            THEN 'LOADED'
        ELSE 'EMPTY'
    END AS Import_Status

FROM sys.tables t

INNER JOIN sys.schemas s
    ON t.schema_id = s.schema_id

LEFT JOIN sys.columns c
    ON t.object_id = c.object_id

OUTER APPLY
(
    SELECT SUM(row_count) AS Total_Rows
    FROM sys.dm_db_partition_stats
    WHERE object_id = t.object_id
      AND index_id IN (0, 1)
) p

WHERE s.name = 'raw_load'

GROUP BY
    s.name,
    t.name,
    p.Total_Rows

ORDER BY t.name;
GO

-- =====================================================
-- STEP 3: IMPORT SUMMARY
-- =====================================================

SELECT
    COUNT(*) AS Total_Tables,

    SUM(CASE
        WHEN TotalRows > 0 THEN 1
        ELSE 0
    END) AS Loaded_Tables,

    SUM(CASE
        WHEN TotalRows = 0 THEN 1
        ELSE 0
    END) AS Empty_Tables,

    SUM(TotalRows) AS Total_Imported_Rows

FROM
(
    SELECT
        t.object_id,
        COALESCE(SUM(p.row_count), 0) AS TotalRows

    FROM sys.tables t

    INNER JOIN sys.schemas s
        ON t.schema_id = s.schema_id

    LEFT JOIN sys.dm_db_partition_stats p
        ON t.object_id = p.object_id
       AND p.index_id IN (0, 1)

    WHERE s.name = 'raw_load'

    GROUP BY t.object_id

) AS ImportSummary;
GO

-- =====================================================
-- END OF PAGE 02
-- =====================================================
