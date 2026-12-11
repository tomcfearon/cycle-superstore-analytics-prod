CREATE USER [func-css-ingest-dev-neu] FOR EXTERNAL PROVIDER;

ALTER ROLE db_datareader ADD MEMBER [func-css-ingest-dev-neu];

ALTER ROLE db_datawriter ADD MEMBER [func-css-ingest-dev-neu];