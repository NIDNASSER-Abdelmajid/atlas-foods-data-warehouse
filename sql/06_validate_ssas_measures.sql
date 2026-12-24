/*
    Project: Atlas Foods Data Warehouse
    Author: Abdelmajid NIDNASSER
    Description: Validate SSAS financial and sales measures
*/

USE [AtlasFoods_DW];
GO

SELECT
    SUM(SalesAmount) AS TotalRevenue,

    SUM(TotalCost) AS TotalCost,

    SUM(Profit) AS TotalProfit,

    CAST(
        SUM(Profit) * 100.0
        / NULLIF(SUM(SalesAmount), 0)
        AS DECIMAL(10, 2)
    ) AS ProfitMarginPercentage,

    SUM(Quantity) AS TotalQuantity,

    COUNT(DISTINCT OrderID) AS TotalOrders,

    COUNT(DISTINCT CustomerKey) AS ActiveCustomers,

    CAST(
        SUM(SalesAmount)
        / NULLIF(COUNT(DISTINCT OrderID), 0)
        AS DECIMAL(18, 2)
    ) AS AverageOrderValue

FROM dw.FactSales;


GO
-----
USE [AtlasFoods_DW];
GO

WITH MonthlyRevenue AS (
    SELECT
        d.YearNumber,
        d.MonthNumber,
        d.MonthName,
        COALESCE(SUM(f.SalesAmount), 0) AS TotalRevenue
    FROM dw.DimDate d
    LEFT JOIN dw.FactSales f
        ON d.DateKey = f.DateKey
    GROUP BY
        d.YearNumber,
        d.MonthNumber,
        d.MonthName
),
RevenueAnalysis AS (
    SELECT
        YearNumber,
        MonthNumber,
        MonthName,
        TotalRevenue,

        SUM(TotalRevenue) OVER (
            PARTITION BY YearNumber
            ORDER BY MonthNumber
            ROWS BETWEEN UNBOUNDED PRECEDING
            AND CURRENT ROW
        ) AS RevenueYTD,

        LAG(TotalRevenue, 12) OVER (
            ORDER BY YearNumber, MonthNumber
        ) AS RevenuePreviousYear

    FROM MonthlyRevenue
)

SELECT
    YearNumber,
    MonthNumber,
    MonthName,
    TotalRevenue,
    RevenueYTD,
    RevenuePreviousYear,

    CAST(
        (TotalRevenue - RevenuePreviousYear) * 100.0
        / NULLIF(RevenuePreviousYear, 0)
        AS DECIMAL(10, 2)
    ) AS RevenueGrowthYoY

FROM RevenueAnalysis
ORDER BY
    YearNumber,
    MonthNumber;


GO
-----