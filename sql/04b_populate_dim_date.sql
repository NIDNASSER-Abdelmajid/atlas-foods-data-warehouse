/*
    Project: Atlas Foods Data Warehouse
    Author: Abdelmajid NIDNASSER
    Description: Generate calendar dimension
*/
USE [AtlasFoods_DW];


GO
-----
DECLARE @StartDate AS DATE = '20240101';

DECLARE @EndDate DATE = '20251231';

SET LANGUAGE us_english;

WITH     DateSeries
AS       (SELECT @StartDate AS FullDate
          UNION ALL
          SELECT DATEADD(DAY, 1, FullDate)
          FROM   DateSeries
          WHERE  FullDate < @EndDate)
INSERT INTO [dw].[DimDate] (
    DateKey,
    FullDate,
    DayNumber,
    MonthNumber,
    MonthName,
    QuarterNumber,
    YearNumber
)
SELECT   CAST (CONVERT (CHAR (8), FullDate, 112) AS INT) AS DateKey,
         FullDate,
         DAY(FullDate) AS DayNumber,
         MONTH(FullDate) AS MonthNumber,
         DATENAME(MONTH, FullDate) AS MonthName,
         DATEPART(QUARTER, FullDate) AS QuarterNumber,
         YEAR(FullDate) AS YearNumber
FROM     DateSeries ds
WHERE NOT EXISTS (
SELECT 1
FROM dw.DimDate dd
WHERE ds.FullDate = dd.FullDate
)
OPTION (
    MAXRECURSION 1000
);


GO
-----