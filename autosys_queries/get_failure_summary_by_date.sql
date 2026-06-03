/*******************************************************************************
 * get_failure_summary_by_date.sql
 *
 * Aggregated summary of AutoSys failures for a given date.
 * Shows failure counts grouped by job, machine, and error string.
 *
 * Useful for quickly spotting the most problematic jobs or machines.
 *
 * Schema: CA Workload Automation AE r11.x+ (ujo_* tables).
 *         For the legacy schema, swap ujo_jobst -> event, ujo_job -> job,
 *         ujo_alarm -> alarm, alarm_description -> alarm_txt.
 ******************************************************************************/

DECLARE @TargetDate DATE = '2026-06-02';

-- ============================================================================
-- 1. Failures per job (top offenders first)
-- ============================================================================
SELECT
    j.job_name,
    j.job_type,
    j.machine                       AS run_machine,
    j.owner                         AS job_owner,
    COUNT(*)                        AS failure_count,
    MIN(js.status_time)             AS first_failure,
    MAX(js.status_time)             AS last_failure
FROM
    ujo_jobst js
    INNER JOIN ujo_job j ON js.joid = j.joid
WHERE
    js.status IN (7, 8)
    AND CAST(js.status_time AS DATE) = @TargetDate
GROUP BY
    j.job_name, j.job_type, j.machine, j.owner
ORDER BY
    failure_count DESC;


-- ============================================================================
-- 2. Failures grouped by error string (pattern detection)
-- ============================================================================
SELECT
    a.alarm_description             AS error_string,
    COUNT(*)                        AS occurrences,
    COUNT(DISTINCT j.job_name)      AS distinct_jobs_affected,
    MIN(a.alarm_time)               AS first_seen,
    MAX(a.alarm_time)               AS last_seen
FROM
    ujo_alarm a
    INNER JOIN ujo_job j ON a.joid = j.joid
WHERE
    CAST(a.alarm_time AS DATE) = @TargetDate
GROUP BY
    a.alarm_description
ORDER BY
    occurrences DESC;


-- ============================================================================
-- 3. Failures grouped by machine
-- ============================================================================
SELECT
    j.machine                       AS run_machine,
    COUNT(*)                        AS failure_count,
    COUNT(DISTINCT j.job_name)      AS distinct_jobs
FROM
    ujo_jobst js
    INNER JOIN ujo_job j ON js.joid = j.joid
WHERE
    js.status IN (7, 8)
    AND CAST(js.status_time AS DATE) = @TargetDate
GROUP BY
    j.machine
ORDER BY
    failure_count DESC;
