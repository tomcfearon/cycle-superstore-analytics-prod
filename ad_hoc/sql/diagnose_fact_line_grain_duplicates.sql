-- Checks whether (transaction_key, line_sequence_number) is actually unique today in the five
-- fact tables about to get a UNIQUE index on that grain. Any row returned here will make the
-- DACPAC publish fail with a uniqueness violation until the underlying duplicates are resolved.
SELECT 'marts.fct_service_orders' AS table_name, transaction_key, line_sequence_number, COUNT(*) AS row_count
FROM   [marts].[fct_service_orders]
GROUP BY transaction_key, line_sequence_number
HAVING COUNT(*) > 1

UNION ALL

SELECT 'marts.fct_order_invoices' AS table_name, transaction_key, line_sequence_number, COUNT(*) AS row_count
FROM   [marts].[fct_order_invoices]
GROUP BY transaction_key, line_sequence_number
HAVING COUNT(*) > 1

UNION ALL

SELECT 'marts.fct_till_invoices' AS table_name, transaction_key, line_sequence_number, COUNT(*) AS row_count
FROM   [marts].[fct_till_invoices]
GROUP BY transaction_key, line_sequence_number
HAVING COUNT(*) > 1

UNION ALL

SELECT 'marts.fct_till_credits' AS table_name, transaction_key, line_sequence_number, COUNT(*) AS row_count
FROM   [marts].[fct_till_credits]
GROUP BY transaction_key, line_sequence_number
HAVING COUNT(*) > 1

UNION ALL

SELECT 'marts.fct_order_credits' AS table_name, transaction_key, line_sequence_number, COUNT(*) AS row_count
FROM   [marts].[fct_order_credits]
GROUP BY transaction_key, line_sequence_number
HAVING COUNT(*) > 1

ORDER BY table_name, transaction_key, line_sequence_number;
