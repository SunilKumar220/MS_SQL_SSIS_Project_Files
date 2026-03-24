-- ============================================================================
-- Rollback Script: Drop Employees Table
-- Ticket:       SQLDEP-001
-- Author:       DBA Team
-- Date:         2026-03-24
-- Description:  Rolls back the creation of the Employees table.
--               WARNING: This will permanently delete all data in the table.
-- ============================================================================

PRINT '=== Starting Rollback: Drop Employees Table ==='

-- Drop dependent objects first (stored procedures)
IF OBJECT_ID('dbo.usp_GetEmployeesByDepartment', 'P') IS NOT NULL
BEGIN
    PRINT 'Dropping procedure [dbo].[usp_GetEmployeesByDepartment]...'
    DROP PROCEDURE [dbo].[usp_GetEmployeesByDepartment];
END
GO

IF OBJECT_ID('dbo.usp_UpdateEmployeeSalary', 'P') IS NOT NULL
BEGIN
    PRINT 'Dropping procedure [dbo].[usp_UpdateEmployeeSalary]...'
    DROP PROCEDURE [dbo].[usp_UpdateEmployeeSalary];
END
GO

-- Drop the table
IF EXISTS (
    SELECT 1
    FROM INFORMATION_SCHEMA.TABLES
    WHERE TABLE_SCHEMA = 'dbo'
      AND TABLE_NAME   = 'Employees'
)
BEGIN
    PRINT 'Dropping table [dbo].[Employees]...'
    DROP TABLE [dbo].[Employees];
    PRINT 'Table [dbo].[Employees] dropped successfully.'
END
ELSE
BEGIN
    PRINT 'Table [dbo].[Employees] does not exist. Nothing to roll back.'
END
GO

PRINT '=== Rollback Complete ==='
GO
