/*
    Project: Atlas Foods Data Warehouse
    Author: Abdelmajid NIDNASSER
    Description: Create staging tables for raw data ingestion
*/

USE [AtlasFoods_DW];


GO
-----
IF OBJECT_ID('stg.Customers', 'U') IS NUlL
BEGIN
	CREATE TABLE [stg].[Customers] (
		CustomerID VARCHAR(4) NULL,
		CustomerName NVARCHAR(100) NULL,
		CustomerType NVARCHAR(30) NULL,
		City NVARCHAR(60) NULL,
		Region NVARCHAR(80) NULL,
		LoadDate DATETIME2(0) NOT NULL 
			CONSTRAINT DF_stg_Customers_LoadDate DEFAULT SYSDATETIME()
	);
END;


GO
-----
IF OBJECT_ID('stg.Products', 'U') IS NULL
BEGIN
	CREATE TABLE [stg].[Products] (
		ProductID VARCHAR(4) NULL,
		ProductName NVARCHAR(150) NULL,
		Category NVARCHAR(50) NULL,
		Brand NVARCHAR(50) NULL,
		UnitCost DECIMAL(10,2) NULL,
		LoadDate DATETIME2(0) NOT NULL
			CONSTRAINT DF_stg_Products_LoadDate DEFAULT SYSDATETIME()
	);
END;


GO
-----
IF OBJECT_ID('stg.Sales', 'U') IS NULL
BEGIN
	CREATE TABLE [stg].[Sales] (
		SalesLineID INT NULL,
		OrderID VARCHAR(20) NULL,
		OrderDate DATE NULL,
		ProductID VARCHAR(4) NULL,
		CustomerID VARCHAR(4) NULL,
		Quantity INT NULL,
		UnitPrice DECIMAL(10,2) NULL,
		LoadDate DATETIME2(0) NOT NULL
			CONSTRAINT DF_stg_Sales_LoadDate DEFAULT SYSDATETIME()
	);
END;


GO
-----