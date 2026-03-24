-- ============================================================================
-- SQL Deployment Script: Create/Update Stored Procedures
-- Ticket:       SQLDEP-002
-- Author:       DBA Team
-- Date:         2026-03-24
-- Environment:  Dev / QA / Staging / Production
-- Change Type:  Stored Procedure
-- Description:  Creates stored procedures for Employee CRUD operations.
-- ============================================================================

-- ---------------------------------------------------------------------------
-- Procedure: usp_GetEmployeesByDepartment
-- ---------------------------------------------------------------------------
IF OBJECT_ID('dbo.usp_GetEmployeesByDepartment', 'P') IS NOT NULL
    DROP PROCEDURE [dbo].[usp_GetEmployeesByDepartment];
GO

CREATE PROCEDURE [dbo].[usp_GetEmployeesByDepartment]
    @Department NVARCHAR(100),
    @ActiveOnly BIT = 1
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        [EmployeeID],
        [FirstName],
        [LastName],
        [Email],
        [Department],
        [JobTitle],
        [HireDate],
        [Salary],
        [IsActive]
    FROM [dbo].[Employees]
    WHERE [Department] = @Department
      AND (@ActiveOnly = 0 OR [IsActive] = 1)
    ORDER BY [LastName], [FirstName];
END
GO

PRINT 'Procedure [dbo].[usp_GetEmployeesByDepartment] created successfully.'
GO

-- ---------------------------------------------------------------------------
-- Procedure: usp_UpdateEmployeeSalary
-- ---------------------------------------------------------------------------
IF OBJECT_ID('dbo.usp_UpdateEmployeeSalary', 'P') IS NOT NULL
    DROP PROCEDURE [dbo].[usp_UpdateEmployeeSalary];
GO

CREATE PROCEDURE [dbo].[usp_UpdateEmployeeSalary]
    @EmployeeID INT,
    @NewSalary  DECIMAL(12,2),
    @UpdatedBy  NVARCHAR(128) = NULL
AS
BEGIN
    SET NOCOUNT ON;

    IF @NewSalary < 0
    BEGIN
        RAISERROR('Salary cannot be negative.', 16, 1);
        RETURN;
    END

    IF NOT EXISTS (SELECT 1 FROM [dbo].[Employees] WHERE [EmployeeID] = @EmployeeID)
    BEGIN
        RAISERROR('Employee not found with ID: %d', 16, 1, @EmployeeID);
        RETURN;
    END

    UPDATE [dbo].[Employees]
    SET [Salary]    = @NewSalary,
        [UpdatedAt] = SYSUTCDATETIME()
    WHERE [EmployeeID] = @EmployeeID;

    -- Return the updated record
    SELECT
        [EmployeeID],
        [FirstName],
        [LastName],
        [Salary],
        [UpdatedAt]
    FROM [dbo].[Employees]
    WHERE [EmployeeID] = @EmployeeID;

    PRINT 'Salary updated for EmployeeID: ' + CAST(@EmployeeID AS VARCHAR(10));
END
GO

PRINT 'Procedure [dbo].[usp_UpdateEmployeeSalary] created successfully.'
GO
