SET NOCOUNT ON;

DECLARE @t0 AS DATETIME2 (3) = SYSDATETIME();

EXECUTE [int].[usp_load_web_product_integrated] ;

SELECT DATEDIFF(ms, @t0, SYSDATETIME()) AS duration_ms;


GO
SELECT TOP 100 *
FROM   [int].[web_product_integrated];