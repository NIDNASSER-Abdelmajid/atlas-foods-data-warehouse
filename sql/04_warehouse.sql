/*
    Project: Atlas Foods Data Warehouse
    Author: Abdelmajid NIDNASSER
    Description: Create dimensional data warehouse
*/

USE [AtlasFoods_DW];


GO
-----
IF OBJECT_ID('dw.DimCustomer', 'U') IS NULL
BEGIN
	CREATE TABLE [dw].[DimCustomer] (
		CustomerKey INT IDENTITY(1,1) NOT NULL,
		CustomerID VARCHAR(4) NOT NULL,
		CustomerName NVARCHAR(100) NOT NULL,
		CustomerType NVARCHAR(30) NOT NULL,
		City NVARCHAR(60) NOT NULL,
		Region NVARCHAR(80) NOT NULL,

		CONSTRAINT PK_DimCustomer PRIMARY KEY (CustomerKey),
		CONSTRAINT UQ_DimCustomer_CustomerID UNIQUE (CustomerID)
	);
END;


GO
-----
IF OBJECT_ID('dw.DimProduct', 'U') IS NULL
BEGIN
	CREATE TABLE [dw].[DimProduct] (
		ProductKey INT IDENTITY(1,1) NOT NULL,
		ProductID VARCHAR(4) NOT NULL,
		ProductName NVARCHAR(150) NOT NULL,
		Category NVARCHAR(50) NOT NULL,
		Brand NVARCHAR(50) NOT NULL,
		UnitCost DECIMAL(10,2) NOT NULL,

		CONSTRAINT PK_DimProduct PRIMARY KEY (ProductKey),
		CONSTRAINT UQ_DimProduct_ProductID UNIQUE (ProductID),
		CONSTRAINT CK_DimProduct_UnitCost CHECK (UnitCost >= 0)
	);
END;


GO
-----
IF OBJECT_ID('dw.DimDate', 'U') IS NULL
BEGIN
	CREATE TABLE [dw].[DimDate] (
		DateKey INT NOT NULL,
		FullDate DATE NOT NULL,
		DayNumber TINYINT NOT NULL,
		MonthNumber TINYINT NOT NULL,
		MonthName NVARCHAR(15) NOT NULL,
		QuarterNumber TINYINT NOT NULL,
		YearNumber SMALLINT NOT NULL,

		CONSTRAINT PK_DimDate PRIMARY KEY (DateKey),
		CONSTRAINT UQ_DimDate_FullDate UNIQUE (FullDate)
	);
END;


GO
-----
IF OBJECT_ID('dw.FactSales', 'U') IS NULL
BEGIN
	CREATE TABLE [dw].[FactSales] (
		SalesKey INT IDENTITY(1,1) NOT NULL,
		SalesLineID INT NOT NULL,
		OrderID VARCHAR(20) NOT NULL,
		CustomerKey INT NOT NULL,
		ProductKey INT NOT NULL,
		DateKey INT NOT NULL,
		Quantity INT NOT NULL,
		UnitPrice DECIMAL(10,2) NOT NULL,
		SalesAmount DECIMAL(18,2) NOT NULL,
		TotalCost DECIMAL(18,2) NOT NULL,
		Profit DECIMAL(18,2) NOT NULL,


		CONSTRAINT PK_FactSales PRIMARY KEY (SalesKey),

		CONSTRAINT FK_FactSales_DimCustomer FOREIGN KEY (CustomerKey)
			REFERENCES [dw].[DimCustomer] (CustomerKey),
		CONSTRAINT FK_FactSales_DimProduct FOREIGN KEY (ProductKey)
			REFERENCES [dw].[DimProduct] (ProductKey),
		CONSTRAINT FK_FactSales_DimDate FOREIGN KEY (DateKey)
			REFERENCES [dw].[DimDate] (DateKey),

		CONSTRAINT UQ_FactSales_SalesLineID UNIQUE (SalesLineID),

		CONSTRAINT CK_FactSales_Quantity CHECK (Quantity > 0),
		CONSTRAINT CK_FactSales_UnitPrice CHECK (UnitPrice >= 0)
	);
END;


GO
-----