-- Connect to: master
CREATE LOGIN deploy_user
    WITH PASSWORD = 'noBlowup1!';

-- Connect to: <DEV>/TEST
CREATE USER deploy_user FOR LOGIN deploy_user;

-- Grant permissions to publish schemas, tables, views, etc.
ALTER ROLE db_owner ADD MEMBER deploy_user;

-- Connect specifically to css-dwh-synthetic
CREATE USER [df-css-ana-dev-neu] FOR EXTERNAL PROVIDER;

-- Gives permission to CREATE SCHEMA and CREATE TABLE
ALTER ROLE db_ddladmin ADD MEMBER [df-css-ana-dev-neu];

-- Gives permission to INSERT and TRUNCATE data
ALTER ROLE db_datawriter ADD MEMBER [df-css-ana-dev-neu];