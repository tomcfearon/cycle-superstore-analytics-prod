IF NOT EXISTS (SELECT 1
               FROM   sys.database_principals
               WHERE  name = '$(FuncPrincipalName)')
    BEGIN
        CREATE USER [$(FuncPrincipalName)] FOR EXTERNAL PROVIDER;
    END


GO
ALTER ROLE db_datareader ADD MEMBER [$(FuncPrincipalName)];

ALTER ROLE db_datawriter ADD MEMBER [$(FuncPrincipalName)];

GRANT EXECUTE TO [$(FuncPrincipalName)];