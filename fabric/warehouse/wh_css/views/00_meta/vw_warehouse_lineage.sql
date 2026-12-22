CREATE VIEW --OR ALTER
[meta].[vw_warehouse_lineage]
AS
WITH   deps
AS     (SELECT DISTINCT d.referencing_id,
                        LOWER(COALESCE (d.referenced_schema_name, 'dbo')) AS referenced_schema,
                        d.referenced_entity_name AS referenced_object
        FROM   sys.sql_expression_dependencies AS d
        WHERE  d.referenced_entity_name IS NOT NULL),
       proc_defs
AS     (SELECT object_id,
               REPLACE(REPLACE(REPLACE(LOWER(definition), CHAR(13), ' '), CHAR(10), ' '), CHAR(9), ' ') AS clean_def
        FROM   sys.sql_modules)
SELECT LOWER(s.name) AS object_schema,
       o.name AS object_name,
       CASE o.type WHEN 'U' THEN 'table' WHEN 'V' THEN 'view' WHEN 'P' THEN 'procedure' END AS object_type,
       deps.referenced_schema,
       deps.referenced_object,
       CAST (CASE WHEN o.type = 'P'
                       AND deps.referenced_schema <> 'meta'
                       AND (CHARINDEX('insert into [' + LOWER(deps.referenced_schema) + '].[' + LOWER(deps.referenced_object) + ']', p.clean_def) > 0
                            OR CHARINDEX('insert into ' + LOWER(deps.referenced_schema) + '.' + LOWER(deps.referenced_object) + ' ', p.clean_def) > 0
                            OR CHARINDEX('insert into ' + LOWER(deps.referenced_schema) + '.' + LOWER(deps.referenced_object) + '(', p.clean_def) > 0
                            OR CHARINDEX('merge into [' + LOWER(deps.referenced_schema) + '].[' + LOWER(deps.referenced_object) + ']', p.clean_def) > 0
                            OR CHARINDEX('merge into ' + LOWER(deps.referenced_schema) + '.' + LOWER(deps.referenced_object) + ' ', p.clean_def) > 0
                            OR CHARINDEX('merge [' + LOWER(deps.referenced_schema) + '].[' + LOWER(deps.referenced_object) + ']', p.clean_def) > 0
                            OR CHARINDEX('merge ' + LOWER(deps.referenced_schema) + '.' + LOWER(deps.referenced_object) + ' ', p.clean_def) > 0
                            OR CHARINDEX('truncate table [' + LOWER(deps.referenced_schema) + '].[' + LOWER(deps.referenced_object) + ']', p.clean_def) > 0
                            OR CHARINDEX('truncate table ' + LOWER(deps.referenced_schema) + '.' + LOWER(deps.referenced_object), p.clean_def) > 0) THEN 1 ELSE 0 END AS BIT) AS is_write_target
FROM   sys.objects AS o
       INNER JOIN
       sys.schemas AS s
       ON s.schema_id = o.schema_id
       LEFT OUTER JOIN
       deps
       ON deps.referencing_id = o.object_id
       LEFT OUTER JOIN
       proc_defs AS p
       ON p.object_id = o.object_id
          AND o.type = 'P'
WHERE  o.type IN ('U', 'V', 'P')
       AND o.is_ms_shipped = 0
       AND NOT (s.name = 'meta'
                AND o.name = 'vw_warehouse_lineage');