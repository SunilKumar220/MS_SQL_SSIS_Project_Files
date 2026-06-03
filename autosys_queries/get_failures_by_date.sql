/*******************************************************************************
 * get_failures_by_date.sql
 *
 * Retrieve all AutoSys job failures (with error strings) for a given date.
 *
 * Usage:
 *   1. Set @TargetDate to the date you want to inspect.
 *   2. Uncomment the section that matches your AutoSys schema version:
 *        - Section A  : CA Workload Automation AE r11.x+ (ujo_* tables)
 *        - Section B  : Legacy / pre-r11 schema (event / alarm tables)
 *   3. Run in your AutoSys repository database (AEDB).
 *
 * Status codes reference:
 *   1 = STARTING, 3 = RESTART, 4 = RUNNING, 5 = SUCCESS,
 *   6 = ON_ICE,   7 = FAILURE, 8 = TERMINATED, 9 = ON_HOLD,
 *  11 = QUE_WAIT, 14 = WAIT_REPLY
 ******************************************************************************/

-- ============================================================================
-- Parameter: change this date to the day you want to query
-- ============================================================================
DECLARE @TargetDate DATE = '2026-06-02';   -- YYYY-MM-DD

-- Include TERMINATED jobs alongside FAILURE? (1 = yes, 0 = no)
DECLARE @IncludeTerminated BIT = 1;


-- ============================================================================
-- Section A : CA Workload Automation AE r11.x+ (ujo_* tables)
-- ============================================================================

SELECT
    j.job_name,
    CASE js.status
        WHEN 7 THEN 'FAILURE'
        WHEN 8 THEN 'TERMINATED'
        ELSE CAST(js.status AS VARCHAR(10))
    END                             AS status_text,
    js.exit_code,
    js.status_time                  AS failure_time,
    a.alarm_description             AS error_string,
    a.alarm_time,
    j.job_type,
    j.machine                       AS run_machine,
    j.owner                         AS job_owner
FROM
    ujo_jobst js
    INNER JOIN ujo_job j
        ON js.joid = j.joid
    LEFT JOIN ujo_alarm a
        ON  a.joid       = js.joid
        AND CAST(a.alarm_time AS DATE) = CAST(js.status_time AS DATE)
WHERE
    js.status IN (7, CASE WHEN @IncludeTerminated = 1 THEN 8 ELSE NULL END)
    AND CAST(js.status_time AS DATE) = @TargetDate
ORDER BY
    js.status_time DESC;


/*
-- ============================================================================
-- Section B : Legacy / pre-r11 schema (event / alarm tables)
-- Uncomment this block and comment Section A if you are on the older schema.
-- ============================================================================

SELECT
    j.job_name,
    CASE e.status
        WHEN 7 THEN 'FAILURE'
        WHEN 8 THEN 'TERMINATED'
        ELSE CAST(e.status AS VARCHAR(10))
    END                             AS status_text,
    e.exit_code,
    e.event_time                    AS failure_time,
    a.alarm_txt                     AS error_string,
    a.alarm_time,
    j.job_type,
    j.machine                       AS run_machine,
    j.owner                         AS job_owner
FROM
    event e
    INNER JOIN job j
        ON e.joid = j.joid
    LEFT JOIN alarm a
        ON  a.joid       = e.joid
        AND CAST(a.alarm_time AS DATE) = CAST(e.event_time AS DATE)
WHERE
    e.status IN (7, CASE WHEN @IncludeTerminated = 1 THEN 8 ELSE NULL END)
    AND CAST(e.event_time AS DATE) = @TargetDate
ORDER BY
    e.event_time DESC;
*/
