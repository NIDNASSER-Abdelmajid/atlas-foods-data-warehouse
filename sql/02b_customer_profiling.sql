/*
    Project: Atlas Foods Data Warehouse
    Author: Abdelmajid NIDNASSER
    Description: Customer source data profiling
*/
USE [AtlasFoods_DW];


GO
-----
SELECT   TOP (20) *
FROM     [AtlasFoods_DW].[src].[Customers]
ORDER BY CustomerID;


GO
-----
SELECT COUNT(*) AS TotalRows,
       COUNT(DISTINCT CustomerID) AS UniqueCustomers,
       COUNT(*) - COUNT(DISTINCT CustomerID) AS DuplicateRows
FROM   [AtlasFoods_DW].[src].[Customers];


GO
-----
SELECT   CustomerID,
         COUNT(*) AS Occurences
FROM     [AtlasFoods_DW].[src].[Customers]
GROUP BY CustomerID
HAVING   COUNT(*) > 1;


GO
-----
SELECT COUNT(*) AS TotalRows,
       COUNT(*) - COUNT (
                      NULLIF (TRIM (CustomerID), '')
                  ) AS MissingCustomerID,
       COUNT(*) - COUNT (
                      NULLIF (TRIM (CustomerName), '')
                  ) AS MissingCustomerName,
       COUNT(*) - COUNT (
                      NULLIF (TRIM (CustomerType), '')
                  ) AS MissingCustomerType,
       COUNT(*) - COUNT (
                      NULLIF (TRIM (City), '')
                  ) AS MissingCity,
       COUNT(*) - COUNT (
                      NULLIF (TRIM (Region), '')
                  ) AS MissingRegion
FROM   [src].[Customers];


GO
-----
SELECT   CustomerType,
         COUNT(*) AS CustomerCount,
         CAST ((COUNT(*) * 100.0) / (SUM (
                                         COUNT (*)
                                     ) OVER ()) AS DECIMAL (5, 2)) AS Percentage
FROM     [src].[Customers]
GROUP BY CustomerType
ORDER BY CustomerCount DESC;


GO
-----
SELECT   UPPER (
             TRIM (City)
         ) AS StandardizedCity,
         COUNT(*) AS CustomerCount,
         CAST (COUNT(*) * 100.0 / SUM (
                                      COUNT (*)
                                  ) OVER () AS DECIMAL (5, 2)) AS Percentage
FROM     src.Customers
GROUP BY UPPER (
             TRIM (City)
         )
ORDER BY CustomerCount DESC;


GO
-----
SELECT
    CustomerID,
    CustomerName,
    City AS OriginalCity,
    UPPER(TRIM(City)) AS CleanCity,
    DATALENGTH(City) AS OriginalBytes,
    DATALENGTH(TRIM(City)) AS CleanBytes,
    DATALENGTH(City) - DATALENGTH(TRIM(City)) AS RemovedBytes
FROM src.Customers
WHERE DATALENGTH(City) <> DATALENGTH(TRIM(City));


GO
-----