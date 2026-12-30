-- For a dedicated SQL Server sandbox. Never drop an existing database.
USE master;
GO
IF DB_ID(N'DataWarehouse') IS NULL
    EXEC(N'CREATE DATABASE DataWarehouse');
GO
USE DataWarehouse;
GO
IF SCHEMA_ID(N'bronze') IS NULL EXEC(N'CREATE SCHEMA bronze');
IF SCHEMA_ID(N'silver') IS NULL EXEC(N'CREATE SCHEMA silver');
IF SCHEMA_ID(N'gold') IS NULL EXEC(N'CREATE SCHEMA gold');
GO
