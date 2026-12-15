-- ==========================================
-- STEP 1: CREATE LINKEDIN ANALYTICS DATABASE
-- ==========================================

CREATE DATABASE LinkedInAnalyticsDB;
GO

USE LinkedInAnalyticsDB;
GO

-- Raw imported data
CREATE SCHEMA raw;
GO

-- Temporary loading and transformation
CREATE SCHEMA staging;
GO

-- Validated relational tables
CREATE SCHEMA core;
GO

-- Orphan and exceptional records
CREATE SCHEMA exceptions;
GO

-- Analytical views for Power BI
CREATE SCHEMA analytics;
GO

-- Verify schemas
SELECT
    name AS Schema_Name
FROM sys.schemas
WHERE name IN (
    'raw',
    'staging',
    'core',
    'exceptions',
    'analytics'
)
ORDER BY name;
GO

SELECT @@VERSION AS SQL_Server_Version;

USE LinkedInAnalyticsDB;
GO

SELECT
    DB_NAME() AS Database_Name,
    SUM(size) * 8.0 / 1024 AS Allocated_Size_MB
FROM sys.database_files
WHERE type_desc = 'ROWS'
GROUP BY type_desc;
GO

SELECT
    SERVERPROPERTY('Edition') AS Edition,
    SERVERPROPERTY('ProductVersion') AS Version;
GO