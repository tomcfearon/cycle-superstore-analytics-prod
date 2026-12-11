-- Shows requests running now in the current database so an active warehouse loader can be identified.
SELECT
    r.session_id,
    r.status,
    r.command,
    r.start_time,
    r.total_elapsed_time AS elapsed_time_ms,
    r.cpu_time AS cpu_time_ms,
    r.reads,
    r.writes,
    r.logical_reads,
    r.wait_type,
    r.wait_time AS wait_time_ms,
    r.blocking_session_id,
    DB_NAME(r.database_id) AS database_name,
    OBJECT_SCHEMA_NAME(sql_text.objectid, sql_text.dbid) AS executing_schema,
    OBJECT_NAME(sql_text.objectid, sql_text.dbid) AS executing_object,
    SUBSTRING(
        sql_text.text,
        (r.statement_start_offset / 2) + 1,
        (
            (
                CASE r.statement_end_offset
                    WHEN -1 THEN DATALENGTH(sql_text.text)
                    ELSE r.statement_end_offset
                END - r.statement_start_offset
            ) / 2
        ) + 1
    ) AS running_statement
FROM sys.dm_exec_requests AS r
CROSS APPLY sys.dm_exec_sql_text(r.sql_handle) AS sql_text
WHERE r.database_id = DB_ID()
  AND r.session_id <> @@SPID
ORDER BY r.total_elapsed_time DESC;
