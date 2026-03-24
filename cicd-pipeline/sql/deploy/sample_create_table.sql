-- ============================================================================
-- SQL Deployment Script: Create Employees Table
-- Ticket:       SQLDEP-001
-- Author:       DBA Team
-- Date:         2026-03-24
-- Environment:  Dev / QA / Staging / Production
-- Change Type:  DDL
-- Description:  Creates the Employees table with proper constraints,
--               indexes, and audit columns.
-- ============================================================================

-- Pre-check: Only create if the table does not already exist
IF NOT EXISTS (
    SELECT 1
    FROM INFORMATION_SCHEMA.TABLES
    WHERE TABLE_SCHEMA = 'dbo'
      AND TABLE_NAME   = 'Employees'
)
BEGIN
    PRINT 'Creating table [dbo].[Employees]...'

    CREATE TABLE [dbo].[Employees] (
        [EmployeeID]    INT            IDENTITY(1,1) NOT NULL,
        [FirstName]     NVARCHAR(100)  NOT NULL,
        [LastName]      NVARCHAR(100)  NOT NULL,
        [Email]         NVARCHAR(255)  NOT NULL,
        [Department]    NVARCHAR(100)  NULL,
        [JobTitle]      NVARCHAR(150)  NULL,
        [HireDate]      DATE           NOT NULL DEFAULT GETDATE(),
        [Salary]        DECIMAL(12,2)  NULL,
        [IsActive]      BIT            NOT NULL DEFAULT 1,
        [CreatedAt]     DATETIME2      NOT NULL DEFAULT SYSUTCDATETIME(),
        [UpdatedAt]     DATETIME2      NOT NULL DEFAULT SYSUTCDATETIME(),
        [CreatedBy]     NVARCHAR(128)  NOT NULL DEFAULT SUSER_SNAME(),

        CONSTRAINT [PK_Employees] PRIMARY KEY CLUSTERED ([EmployeeID]),
        CONSTRAINT [UQ_Employees_Email] UNIQUE ([Email]),
        CONSTRAINT [CK_Employees_Salary] CHECK ([Salary] >= 0)
    );

    -- Create indexes for common query patterns
    CREATE NONCLUSTERED INDEX [IX_Employees_Department]
        ON [dbo].[Employees] ([Department])
        INCLUDE ([FirstName], [LastName], [Email]);

    CREATE NONCLUSTERED INDEX [IX_Employees_HireDate]
        ON [dbo].[Employees] ([HireDate] DESC)
        INCLUDE ([FirstName], [LastName], [Department]);

    CREATE NONCLUSTERED INDEX [IX_Employees_IsActive]
        ON [dbo].[Employees] ([IsActive])
        WHERE [IsActive] = 1;

    PRINT 'Table [dbo].[Employees] created successfully.'
END
ELSE
BEGIN
    PRINT 'Table [dbo].[Employees] already exists. Skipping creation.'
END
GO

-- ============================================================================
-- Insert sample data (for Dev/QA environments only — remove for Production)
-- ============================================================================
IF NOT EXISTS (SELECT 1 FROM [dbo].[Employees])
BEGIN
    PRINT 'Inserting sample data...'

    INSERT INTO [dbo].[Employees]
        ([FirstName], [LastName], [Email], [Department], [JobTitle], [HireDate], [Salary])
    VALUES
        ('John',    'Doe',      'john.doe@company.com',     'Engineering',  'Software Engineer',    '2024-01-15', 85000.00),
        ('Jane',    'Smith',    'jane.smith@company.com',   'Engineering',  'Senior Developer',     '2023-06-01', 105000.00),
        ('Robert',  'Johnson',  'robert.j@company.com',     'Data',         'DBA',                  '2022-03-20', 95000.00),
        ('Emily',   'Davis',    'emily.d@company.com',      'QA',           'QA Engineer',          '2024-07-10', 78000.00),
        ('Michael', 'Wilson',   'michael.w@company.com',    'DevOps',       'DevOps Engineer',      '2023-11-05', 92000.00);

    PRINT 'Sample data inserted successfully.'
END
GO
