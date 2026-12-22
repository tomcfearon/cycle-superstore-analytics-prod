CREATE VIEW -- OR ALTER
[stg].[employees]
AS
WITH   employee_source
AS     (SELECT au.UserID AS employee_key,
               au.UserName AS employee_name,
               au.[Password] AS password,
               au.Active AS is_active,
               au.Bonus AS bonus,
               au.Note AS note,
               au.StartDate AS start_date,
               au.SwipeCard AS swipe_card,
               au.SaleTarget AS sale_target,
               NULLIF (TRIM(au.CustomerCode), '') AS customer_code,
               CASE WHEN au.Engineer IS NULL THEN 0 WHEN TRY_CAST (au.Engineer AS INT) = 0 THEN 0 ELSE 1 END AS is_engineer,
               NULLIF (TRIM(au.EmpRefNo), '') AS employee_reference_number,
               ROUND(au.BonusCollected, 2) AS bonus_from_collections,
               au.UseAllStockLocations AS use_all_stock_locations
        FROM   ( -- lh_bronze is case-sensitive: text columns converted to the warehouse's case-insensitive collation
            SELECT [UserID],
            [UserName] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [UserName],
            [Password] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [Password],
            [Active],
            [Bonus],
            [Note] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [Note],
            [StartDate],
            [SwipeCard] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [SwipeCard],
            [SaleTarget],
            [CustomerCode] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [CustomerCode],
            [Engineer],
            [EmpRefNo] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [EmpRefNo],
            [BonusCollected],
            [UseAllStockLocations]
            FROM [lh_bronze].[raw_ccdata].[AdminUsers]) AS au),
       ranked_employee_source
AS     (SELECT employee_source.*,
               -- Order duplicate references so only the highest employee key is retained.
               ROW_NUMBER() OVER (PARTITION BY employee_reference_number ORDER BY employee_key DESC) AS employee_reference_rank
        FROM   employee_source)
SELECT employee_key,
       employee_name,
       password,
       is_active,
       bonus,
       note,
       start_date,
       swipe_card,
       sale_target,
       customer_code,
       is_engineer,
       -- Preserve the reference on the highest-key row; null it on lower-key duplicates.
       CASE WHEN employee_reference_number IS NOT NULL
                 AND employee_reference_rank > 1 THEN NULL ELSE employee_reference_number END AS employee_reference_number,
       bonus_from_collections,
       use_all_stock_locations
FROM   ranked_employee_source;


/*
;WITH employee_references AS
(
    SELECT au.UserID AS employee_key,
           NULLIF(TRIM(au.EmpRefNo), '') AS employee_reference_number
    FROM [raw_ccdata].[AdminUsers] AS au
),
duplicate_references AS
(
    SELECT employee_reference_number,
           COUNT(*) AS duplicate_count
    FROM employee_references
    WHERE employee_reference_number IS NOT NULL
    GROUP BY employee_reference_number
    HAVING COUNT(*) > 1
)
SELECT e.employee_key,
       e.employee_reference_number,
       d.duplicate_count
FROM employee_references AS e
INNER JOIN duplicate_references AS d
    ON e.employee_reference_number = d.employee_reference_number
ORDER BY e.employee_reference_number,
         e.employee_key DESC;
*/