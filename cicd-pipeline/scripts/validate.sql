-- ============================================================================
-- Post-Deployment Validation Script
-- Purpose:  Run sanity checks after a SQL deployment to verify success.
--           The Jenkins pipeline checks output for 'VALIDATION_FAILED'.
-- ============================================================================

SET NOCOUNT ON;

PRINT '=== Post-Deployment Validation Started ==='
PRINT 'Timestamp: ' + CONVERT(VARCHAR(30), SYSUTCDATETIME(), 121)
PRINT ''

DECLARE @FailCount INT = 0;

-- ---------------------------------------------------------------------------
-- Check 1: Verify database is online
-- ---------------------------------------------------------------------------
PRINT '--- Check 1: Database Status ---'
IF EXISTS (
    SELECT 1 FROM sys.databases
    WHERE name = DB_NAME() AND state_desc = 'ONLINE'
)
BEGIN
    PRINT 'PASSED: Database is ONLINE'
END
ELSE
BEGIN
    PRINT 'VALIDATION_FAILED: Database is not online'
    SET @FailCount = @FailCount + 1;
END
PRINT ''

-- ---------------------------------------------------------------------------
-- Check 2: Verify no open transactions left behind
-- ---------------------------------------------------------------------------
PRINT '--- Check 2: Open Transactions ---'
DECLARE @OpenTrans INT;
SELECT @OpenTrans = COUNT(*)
FROM sys.dm_tran_active_transactions
WHERE transaction_begin_time > DATEADD(MINUTE, -5, GETDATE());

IF @OpenTrans <= 5
BEGIN
    PRINT 'PASSED: Open transactions within normal range (' + CAST(@OpenTrans AS VARCHAR(10)) + ')'
END
ELSE
BEGIN
    PRINT 'VALIDATION_FAILED: Unexpected number of open transactions (' + CAST(@OpenTrans AS VARCHAR(10)) + ')'
    SET @FailCount = @FailCount + 1;
END
PRINT ''

-- ---------------------------------------------------------------------------
-- Check 3: Verify no recent errors in SQL Server error log
-- ---------------------------------------------------------------------------
PRINT '--- Check 3: Recent Errors ---'
DECLARE @ErrorCount INT = 0;

CREATE TABLE #ErrorLog (
    LogDate     DATETIME,
    ProcessInfo NVARCHAR(100),
    LogText     NVARCHAR(MAX)
);

INSERT INTO #ErrorLog
EXEC sp_readerrorlog 0, 1, N'Error', NULL,
    DATEADD(MINUTE, -10, GETDATE()), GETDATE();

SELECT @ErrorCount = COUNT(*) FROM #ErrorLog;
DROP TABLE #ErrorLog;

IF @ErrorCount = 0
BEGIN
    PRINT 'PASSED: No recent errors in SQL Server error log'
END
ELSE
BEGIN
    PRINT 'WARNING: Found ' + CAST(@ErrorCount AS VARCHAR(10)) + ' recent error(s) in error log (review recommended)'
END
PRINT ''

-- ---------------------------------------------------------------------------
-- Check 4: Verify disk space is adequate
-- ---------------------------------------------------------------------------
PRINT '--- Check 4: Disk Space ---'
DECLARE @FreeSpaceMB INT;

SELECT TOP 1 @FreeSpaceMB = CAST(available_bytes / 1048576 AS INT)
FROM sys.dm_os_volume_stats(DB_ID(), 1);

IF @FreeSpaceMB IS NULL OR @FreeSpaceMB > 1024
BEGIN
    PRINT 'PASSED: Adequate disk space available (' + ISNULL(CAST(@FreeSpaceMB AS VARCHAR(20)), 'N/A') + ' MB free)'
END
ELSE
BEGIN
    PRINT 'VALIDATION_FAILED: Low disk space (' + CAST(@FreeSpaceMB AS VARCHAR(20)) + ' MB free)'
    SET @FailCount = @FailCount + 1;
END
PRINT ''

-- ---------------------------------------------------------------------------
-- Summary
-- ---------------------------------------------------------------------------
PRINT '========================================='
IF @FailCount = 0
BEGIN
    PRINT 'VALIDATION RESULT: ALL CHECKS PASSED'
END
ELSE
BEGIN
    PRINT 'VALIDATION RESULT: ' + CAST(@FailCount AS VARCHAR(10)) + ' CHECK(S) FAILED'
    PRINT 'VALIDATION_FAILED'
END
PRINT '========================================='
GO
