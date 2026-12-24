/*
    Project: Atlas Foods Data Warehouse
    Author: Abdelmajid NIDNASSER
    Description: ETL data quality and validation checks
*/
USE [AtlasFoods_DW];


GO
-----
WITH   SourceData
AS     (SELECT COUNT(*) AS SourceCount
        FROM   src.Customers),
       StagingData
AS     (SELECT COUNT(*) AS StagingCount
        FROM   stg.Customers)
SELECT s.SourceCount,
       st.StagingCount,
       s.SourceCount - st.StagingCount AS Difference
FROM   SourceData AS s
       CROSS JOIN StagingData AS st;


GO
-----
SELECT COUNT(*) AS TotalRows,
       COUNT(*) - COUNT(LoadDate) AS MissingLoadDate,
       MIN(LoadDate) AS FirstLoadDate,
       MAX(LoadDate) AS LastLoadDate
FROM   stg.Customers;


GO
-----
SELECT COUNT(*) AS WhitespaceAnomalies
FROM   stg.Customers
WHERE  DATALENGTH(City) <> DATALENGTH (
                               TRIM (City)
                           );


GO
-----
SELECT CustomerID,
       CustomerName,
       CustomerType,
       City,
       Region
FROM   src.Customers
EXCEPT
SELECT CustomerID,
       CustomerName,
       CustomerType,
       City,
       Region
FROM   stg.Customers;


GO
-----
SELECT CustomerID,
       CustomerName,
       CustomerType,
       City,
       Region
FROM   stg.Customers
EXCEPT
SELECT CustomerID,
       CustomerName,
       CustomerType,
       City,
       Region
FROM   src.Customers;


GO
-----
WITH   SourceMetrics
AS     (SELECT COUNT(*) AS SourceCount,
               COUNT (
                   CASE WHEN DATALENGTH (City) <> DATALENGTH (
                                 TRIM (City)
                             ) THEN 1 END
               ) AS SourceAnomalies
        FROM   src.Customers),
       StagingMetrics
AS     (SELECT COUNT(*) AS StagingCount,
               COUNT(DISTINCT CustomerID) AS UniqueCustomers,
               COUNT(*) - COUNT(LoadDate) AS MissingLoadDate,
               COUNT (
                   CASE WHEN DATALENGTH (City) <> DATALENGTH (
                                 TRIM (City)
                             ) THEN 1 END
               ) AS StagingAnomalies
        FROM   stg.Customers)
SELECT s.SourceCount,
       st.StagingCount,
       st.UniqueCustomers,
       st.MissingLoadDate,
       s.SourceAnomalies,
       st.StagingAnomalies,
       CASE WHEN s.SourceCount = st.StagingCount
                 AND s.SourceCount > 0 THEN 'PASS' ELSE 'FAIL' END AS VolumeCheck,
       CASE WHEN st.StagingCount = st.UniqueCustomers THEN 'PASS' ELSE 'FAIL' END AS UniquenessCheck,
       CASE WHEN st.MissingLoadDate = 0 THEN 'PASS' ELSE 'FAIL' END AS LoadDateCheck,
       CASE WHEN s.SourceAnomalies = st.StagingAnomalies THEN 'PASS' ELSE 'FAIL' END AS AnomalyCheck
FROM   SourceMetrics AS s
       CROSS JOIN StagingMetrics AS st;


GO
-----
SELECT COUNT(*) AS TotalProducts,
       COUNT(DISTINCT ProductID) AS UniqueProducts,
       COUNT(ProductID) - COUNT(DISTINCT ProductID) AS DuplicateRows,
       COUNT(*) - COUNT(ProductID) AS MissingProductID
FROM   stg.Products;


GO
-----
SELECT COUNT(*) AS TotalProducts,
       COUNT(*) - COUNT (
                      NULLIF (TRIM (ProductID), '')
                  ) AS MissingProductID,
       COUNT(*) - COUNT (
                      NULLIF (TRIM (ProductName), '')
                  ) AS MissingProductName,
       COUNT(*) - COUNT (
                      NULLIF (TRIM (Category), '')
                  ) AS MissingCategory,
       COUNT(*) - COUNT (
                      NULLIF (TRIM (Brand), '')
                  ) AS MissingBrand,
       COUNT(*) - COUNT(UnitCost) AS MissingUnitCost,
       COUNT(*) - COUNT(LoadDate) AS MissingLoadDate
FROM   stg.Products;


GO
-----
SELECT COUNT(*) AS TotalProducts,
       MIN(UnitCost) AS MinUnitCost,
       MAX(UnitCost) AS MaxUnitCost,
       CAST (AVG(UnitCost) AS DECIMAL (10, 2)) AS AverageUnitCost,
       SUM(CASE WHEN UnitCost < 0 THEN 1 ELSE 0 END) AS NegativeUnitCosts,
       SUM(CASE WHEN UnitCost = 0 THEN 1 ELSE 0 END) AS ZeroUnitCosts,
       SUM(CASE WHEN UnitCost > 0 THEN 1 ELSE 0 END) AS PositiveUnitCosts
FROM   stg.Products;


GO
-----
SELECT   Category,
         COUNT(*) AS ProductCount,
         COUNT(DISTINCT Brand) AS BrandCount,
         CAST (AVG(UnitCost) AS DECIMAL (10, 2)) AS AverageUnitCost,
         MIN(UnitCost) AS MinUnitCost,
         MAX(UnitCost) AS MaxUnitCost,
         CAST (COUNT(*) * 100.0 / SUM (
                                      COUNT (*)
                                  ) OVER () AS DECIMAL (5, 2)) AS Percentage
FROM     stg.Products
GROUP BY Category
ORDER BY ProductCount DESC,
         AverageUnitCost DESC;


GO
-----
DECLARE @ExpectedProductCount AS INT = 100;

WITH   ProductMetrics
AS     (SELECT COUNT(*) AS TotalProducts,
               COUNT(DISTINCT NULLIF (TRIM(ProductID), '')) AS UniqueProducts,
               COUNT(*) - COUNT (
                              NULLIF (TRIM (ProductID), '')
                          ) AS MissingProductID,
               COUNT (
                   CASE WHEN NULLIF (TRIM (ProductID), '') IS NULL
                             OR NULLIF (TRIM (ProductName), '') IS NULL
                             OR NULLIF (TRIM (Category), '') IS NULL
                             OR NULLIF (TRIM (Brand), '') IS NULL
                             OR UnitCost IS NULL THEN 1 END
               ) AS MissingAttributes,
               COUNT(CASE WHEN UnitCost < 0
                               OR UnitCost IS NULL THEN 1 END) AS InvalidUnitCosts,
               COUNT(*) - COUNT(LoadDate) AS MissingLoadDates
        FROM   stg.Products),
       QualityChecks
AS     (SELECT TotalProducts,
               UniqueProducts,
               MissingProductID,
               MissingAttributes,
               InvalidUnitCosts,
               MissingLoadDates,
               CASE WHEN TotalProducts = @ExpectedProductCount THEN 'PASS' ELSE 'FAIL' END AS VolumeCheck,
               CASE WHEN TotalProducts = UniqueProducts
                         AND MissingProductID = 0 THEN 'PASS' ELSE 'FAIL' END AS UniquenessCheck,
               CASE WHEN MissingAttributes = 0 THEN 'PASS' ELSE 'FAIL' END AS CompletenessCheck,
               CASE WHEN InvalidUnitCosts = 0 THEN 'PASS' ELSE 'FAIL' END AS UnitCostCheck,
               CASE WHEN MissingLoadDates = 0 THEN 'PASS' ELSE 'FAIL' END AS LoadDateCheck
        FROM   ProductMetrics)
SELECT TotalProducts,
       UniqueProducts,
       MissingProductID,
       MissingAttributes,
       InvalidUnitCosts,
       MissingLoadDates,
       VolumeCheck,
       UniquenessCheck,
       CompletenessCheck,
       UnitCostCheck,
       LoadDateCheck,
       CASE WHEN VolumeCheck = 'PASS'
                 AND UniquenessCheck = 'PASS'
                 AND CompletenessCheck = 'PASS'
                 AND UnitCostCheck = 'PASS'
                 AND LoadDateCheck = 'PASS' THEN 'PASS' ELSE 'FAIL' END AS OverallStatus
FROM   QualityChecks;


GO
-----
SELECT   TOP (5) ProductID,
                 ProductName,
                 Category,
                 Brand,
                 UnitCost
FROM     stg.Products
ORDER BY ProductID;


GO
-----
SELECT COUNT(*) AS TotalSalesLines,
       COUNT(DISTINCT SalesLineID) AS UniqueSalesLines,
       COUNT(SalesLineID) - COUNT(DISTINCT SalesLineID) AS DuplicateRows,
       COUNT(DISTINCT OrderID) AS DistinctOrders
FROM   stg.Sales;


GO
-----
SELECT   SalesLineID,
         COUNT(*) AS Occurrences
FROM     stg.Sales
GROUP BY SalesLineID
HAVING   COUNT(*) > 1
ORDER BY SalesLineID;


GO
-----
WITH     RankedSales
AS       (SELECT SalesLineID,
                 OrderID,
                 OrderDate,
                 ProductID,
                 CustomerID,
                 Quantity,
                 UnitPrice,
                 LoadDate,
                 ROW_NUMBER() OVER (PARTITION BY SalesLineID ORDER BY LoadDate) AS RowNum
          FROM   stg.Sales)
SELECT   *
FROM     RankedSales
WHERE    RowNum > 1
ORDER BY SalesLineID;


GO
-----
SELECT COUNT(*) AS TotalRows,
       COUNT(*) - COUNT(Quantity) AS MissingQuantity,
       SUM(CASE WHEN Quantity < 0 THEN 1 ELSE 0 END) AS NegativeQuantity,
       SUM(CASE WHEN Quantity = 0 THEN 1 ELSE 0 END) AS ZeroQuantity,
       SUM(CASE WHEN Quantity > 0 THEN 1 ELSE 0 END) AS PositiveQuantity
FROM   stg.Sales;


GO
-----
SELECT   SalesLineID,
         OrderID,
         OrderDate,
         ProductID,
         CustomerID,
         Quantity,
         UnitPrice,
         CASE WHEN Quantity IS NULL THEN 'Missing Quantity' WHEN Quantity < 0 THEN 'Negative Quantity' WHEN Quantity = 0 THEN 'Zero Quantity' END AS RejectionReason
FROM     stg.Sales
WHERE    Quantity IS NULL
         OR Quantity <= 0
ORDER BY SalesLineID;


GO
-----
SELECT   s.SalesLineID,
         s.OrderID,
         s.OrderDate,
         s.ProductID,
         s.Quantity,
         s.UnitPrice
FROM     stg.Sales AS s
         LEFT OUTER JOIN
         stg.Products AS p
         ON s.ProductID = p.ProductID
WHERE    p.ProductID IS NULL
ORDER BY s.SalesLineID;


GO
-----
SELECT   s.SalesLineID,
         s.OrderID,
         s.OrderDate,
         s.CustomerID,
         s.Quantity,
         s.UnitPrice
FROM     stg.Sales AS s
         LEFT OUTER JOIN
         stg.Customers AS c
         ON s.CustomerID = c.CustomerID
WHERE    c.CustomerID IS NULL
ORDER BY s.SalesLineID;


GO
-----
SELECT   s.SalesLineID,
         s.OrderID,
         s.OrderDate
FROM     stg.Sales AS s
         LEFT OUTER JOIN
         dw.DimDate AS d
         ON s.OrderDate = d.FullDate
WHERE    d.DateKey IS NULL
ORDER BY s.SalesLineID;


GO
-----
WITH   RankedSales
AS     (SELECT SalesLineID,
               OrderID,
               OrderDate,
               ProductID,
               CustomerID,
               Quantity,
               UnitPrice,
               ROW_NUMBER() OVER (PARTITION BY SalesLineID ORDER BY LoadDate) AS RowNum
        FROM   stg.Sales),
       SalesValidation
AS     (SELECT s.*,
               CASE WHEN s.SalesLineID IS NOT NULL
                         AND s.RowNum > 1 THEN 1 ELSE 0 END AS IsDuplicate,
               CASE WHEN s.SalesLineID IS NULL
                         OR NULLIF (TRIM(s.OrderID), '') IS NULL THEN 1 ELSE 0 END AS IsMissingIdentifier,
               CASE WHEN s.Quantity IS NULL THEN 1 ELSE 0 END AS IsMissingQuantity,
               CASE WHEN s.Quantity < 0 THEN 1 ELSE 0 END AS IsNegativeQuantity,
               CASE WHEN s.Quantity = 0 THEN 1 ELSE 0 END AS IsZeroQuantity,
               CASE WHEN s.UnitPrice IS NULL
                         OR s.UnitPrice < 0 THEN 1 ELSE 0 END AS IsInvalidPrice,
               CASE WHEN NOT EXISTS (SELECT 1
                                     FROM   stg.Products AS p
                                     WHERE  p.ProductID = s.ProductID) THEN 1 ELSE 0 END AS IsUnknownProduct,
               CASE WHEN NOT EXISTS (SELECT 1
                                     FROM   stg.Customers AS c
                                     WHERE  c.CustomerID = s.CustomerID) THEN 1 ELSE 0 END AS IsUnknownCustomer,
               CASE WHEN NOT EXISTS (SELECT 1
                                     FROM   dw.DimDate AS d
                                     WHERE  d.FullDate = s.OrderDate) THEN 1 ELSE 0 END AS IsInvalidDate
        FROM   RankedSales AS s),
       SalesClassification
AS     (SELECT *,
               CASE WHEN IsDuplicate = 1
                         OR IsMissingIdentifier = 1
                         OR IsMissingQuantity = 1
                         OR IsNegativeQuantity = 1
                         OR IsZeroQuantity = 1
                         OR IsInvalidPrice = 1
                         OR IsUnknownProduct = 1
                         OR IsUnknownCustomer = 1
                         OR IsInvalidDate = 1 THEN 1 ELSE 0 END AS IsInvalid
        FROM   SalesValidation),
       QualityMetrics
AS     (SELECT COUNT(*) AS TotalRows,
               COALESCE (SUM(IsDuplicate), 0) AS DuplicateRows,
               COALESCE (SUM(IsMissingIdentifier), 0) AS MissingIdentifiers,
               COALESCE (SUM(IsMissingQuantity), 0) AS MissingQuantities,
               COALESCE (SUM(IsNegativeQuantity), 0) AS NegativeQuantities,
               COALESCE (SUM(IsZeroQuantity), 0) AS ZeroQuantities,
               COALESCE (SUM(IsInvalidPrice), 0) AS InvalidPrices,
               COALESCE (SUM(IsUnknownProduct), 0) AS UnknownProducts,
               COALESCE (SUM(IsUnknownCustomer), 0) AS UnknownCustomers,
               COALESCE (SUM(IsInvalidDate), 0) AS InvalidDates,
               COALESCE (SUM(IsInvalid), 0) AS TotalInvalidRows
        FROM   SalesClassification)
SELECT TotalRows,
       DuplicateRows,
       MissingIdentifiers,
       MissingQuantities,
       NegativeQuantities,
       ZeroQuantities,
       InvalidPrices,
       UnknownProducts,
       UnknownCustomers,
       InvalidDates,
       TotalInvalidRows,
       TotalRows - TotalInvalidRows AS TotalValidRows,
       CAST ((TotalRows - TotalInvalidRows) * 100.0 / NULLIF (TotalRows, 0) AS DECIMAL (5, 2)) AS DataQualityPercentage
FROM   QualityMetrics;


GO
-----
WITH     StagingMetrics
AS       (SELECT 'Customers' AS SourceName,
                 300 AS ExpectedRows,
                 COUNT(*) AS ActualRows
          FROM   stg.Customers
          UNION ALL
          SELECT 'Products',
                 100,
                 COUNT(*)
          FROM   stg.Products
          UNION ALL
          SELECT 'Sales',
                 15000,
                 COUNT(*)
          FROM   stg.Sales)
SELECT   SourceName,
         ExpectedRows,
         ActualRows,
         ActualRows - ExpectedRows AS Difference,
         CASE WHEN ActualRows = ExpectedRows THEN 'PASS' ELSE 'FAIL' END AS ValidationStatus
FROM     StagingMetrics
ORDER BY SourceName;


GO
-----
WITH   SourceMetrics
AS     (SELECT COUNT(*) AS SourceCount
        FROM   src.Customers),
       StagingMetrics
AS     (SELECT COUNT(*) AS StagingCount
        FROM   stg.Customers),
       WarehouseMetrics
AS     (SELECT COUNT(*) AS WarehouseCount
        FROM   dw.DimCustomer)
SELECT s.SourceCount,
       st.StagingCount,
       d.WarehouseCount,
       s.SourceCount - d.WarehouseCount AS Difference,
       CASE WHEN s.SourceCount = st.StagingCount
                 AND st.StagingCount = d.WarehouseCount
                 AND s.SourceCount > 0 THEN 'PASS' ELSE 'FAIL' END AS ValidationStatus
FROM   SourceMetrics AS s
       CROSS JOIN StagingMetrics AS st
       CROSS JOIN WarehouseMetrics AS d;


GO
-----
SELECT COUNT(*) AS TotalCustomers,
       COUNT(DISTINCT CustomerKey) AS UniqueCustomerKeys,
       COUNT(DISTINCT CustomerID) AS UniqueCustomerIDs,
       COUNT(CustomerID) - COUNT(DISTINCT CustomerID) AS DuplicateBusinessKeys,
       COUNT(*) - COUNT (
                      NULLIF (TRIM (CustomerID), '')
                  ) AS MissingBusinessKeys
FROM   dw.DimCustomer;


GO
-----
SELECT 'Source' AS DataLayer,
       COUNT(*) AS WhitespaceAnomalies
FROM   src.Customers
WHERE  DATALENGTH(City) <> DATALENGTH (
                               TRIM (City)
                           )
UNION ALL
SELECT 'Staging',
       COUNT(*)
FROM   stg.Customers
WHERE  DATALENGTH(City) <> DATALENGTH (
                               TRIM (City)
                           )
UNION ALL
SELECT 'Warehouse',
       COUNT(*)
FROM   dw.DimCustomer
WHERE  DATALENGTH(City) <> DATALENGTH (
                               TRIM (City)
                           );


GO
-----
SELECT CustomerKey,
       CustomerID,
       CustomerName,
       City AS CurrentCity,
       UPPER(City) AS ExpectedCity
FROM   dw.DimCustomer
WHERE  City COLLATE Latin1_General_100_CS_AS <> UPPER(City);


GO
-----
SELECT   City,
         COUNT(*) AS CustomerCount,
         CAST (COUNT(*) * 100.0 / SUM (
                                      COUNT (*)
                                  ) OVER () AS DECIMAL (5, 2)) AS Percentage
FROM     dw.DimCustomer
GROUP BY City
ORDER BY CustomerCount DESC;


GO
-----
SELECT UPPER (
           TRIM (CustomerID)
       ) AS CustomerID,
       TRIM(CustomerName) AS CustomerName,
       TRIM(CustomerType) AS CustomerType,
       UPPER (
           TRIM (City)
       ) AS City,
       TRIM(Region) AS Region
FROM   stg.Customers
EXCEPT
SELECT CustomerID,
       CustomerName,
       CustomerType,
       City,
       Region
FROM   dw.DimCustomer;


GO
-----
WITH   StagingMetrics
AS     (SELECT COUNT(*) AS StagingCount
        FROM   stg.Products),
       WarehouseMetrics
AS     (SELECT COUNT(*) AS WarehouseCount
        FROM   dw.DimProduct)
SELECT s.StagingCount,
       w.WarehouseCount,
       s.StagingCount - w.WarehouseCount AS Difference,
       CASE WHEN s.StagingCount = w.WarehouseCount
                 AND s.StagingCount = 100 THEN 'PASS' ELSE 'FAIL' END AS ValidationStatus
FROM   StagingMetrics AS s
       CROSS JOIN WarehouseMetrics AS w;


GO
-----
SELECT COUNT(*) AS TotalProducts,
       COUNT(DISTINCT ProductKey) AS UniqueProductKeys,
       COUNT(DISTINCT ProductID) AS UniqueProductIDs,
       COUNT(ProductID) - COUNT(DISTINCT ProductID) AS DuplicateBusinessKeys,
       COUNT(*) - COUNT (
                      NULLIF (TRIM (ProductID), '')
                  ) AS MissingBusinessKeys
FROM   dw.DimProduct;


GO
-----
SELECT COUNT(*) AS TotalProducts,
       COUNT(*) - COUNT (
                      NULLIF (TRIM (ProductID), '')
                  ) AS MissingProductID,
       COUNT(*) - COUNT (
                      NULLIF (TRIM (ProductName), '')
                  ) AS MissingProductName,
       COUNT(*) - COUNT (
                      NULLIF (TRIM (Category), '')
                  ) AS MissingCategory,
       COUNT(*) - COUNT (
                      NULLIF (TRIM (Brand), '')
                  ) AS MissingBrand,
       COUNT(*) - COUNT(UnitCost) AS MissingUnitCost,
       COUNT(CASE WHEN UnitCost < 0 THEN 1 END) AS NegativeUnitCosts
FROM   dw.DimProduct;


GO
-----
SELECT ProductKey,
       ProductID,
       ProductName,
       Category,
       Brand,
       UnitCost
FROM   dw.DimProduct
WHERE  DATALENGTH(ProductID) <> DATALENGTH (
                                    TRIM (ProductID)
                                )
       OR DATALENGTH(ProductName) <> DATALENGTH (
                                         TRIM (ProductName)
                                     )
       OR DATALENGTH(Category) <> DATALENGTH (
                                      TRIM (Category)
                                  )
       OR DATALENGTH(Brand) <> DATALENGTH (
                                   TRIM (Brand)
                               )
       OR ProductID COLLATE Latin1_General_100_CS_AS <> UPPER(ProductID)
       OR Category COLLATE Latin1_General_100_CS_AS <> UPPER(Category);


GO
-----
SELECT s.ProductID,
       s.ProductName,
       s.UnitCost AS SourceUnitCost,
       d.UnitCost AS WarehouseUnitCost,
       d.UnitCost - s.UnitCost AS CostDifference
FROM   stg.Products AS s
       INNER JOIN
       dw.DimProduct AS d
       ON UPPER (
              TRIM (s.ProductID)
          ) = d.ProductID
WHERE  s.UnitCost <> d.UnitCost
       OR s.UnitCost IS NULL;


GO
-----
WITH ExpectedProducts AS (

    SELECT
        UPPER(TRIM(ProductID))
            COLLATE Latin1_General_100_CS_AS AS ProductID,

        TRIM(ProductName)
            COLLATE Latin1_General_100_CS_AS AS ProductName,

        UPPER(TRIM(Category))
            COLLATE Latin1_General_100_CS_AS AS Category,

        TRIM(Brand)
            COLLATE Latin1_General_100_CS_AS AS Brand,

        UnitCost

    FROM stg.Products
),

ActualProducts AS (

    SELECT
        ProductID COLLATE Latin1_General_100_CS_AS AS ProductID,
        ProductName COLLATE Latin1_General_100_CS_AS AS ProductName,
        Category COLLATE Latin1_General_100_CS_AS AS Category,
        Brand COLLATE Latin1_General_100_CS_AS AS Brand,
        UnitCost
    FROM dw.DimProduct
),

MissingProducts AS (

    SELECT * FROM ExpectedProducts

    EXCEPT

    SELECT * FROM ActualProducts
),

UnexpectedProducts AS (

    SELECT * FROM ActualProducts

    EXCEPT

    SELECT * FROM ExpectedProducts
)

SELECT
    'Missing or modified' AS IssueType,
    *
FROM MissingProducts

UNION ALL

SELECT
    'Unexpected or modified' AS IssueType,
    *
FROM UnexpectedProducts;


GO
-----
SELECT
    Category,

    COUNT(*) AS ProductCount,

    COUNT(DISTINCT Brand) AS BrandCount,

    MIN(UnitCost) AS MinimumCost,

    MAX(UnitCost) AS MaximumCost,

    CAST(
        AVG(UnitCost) AS DECIMAL(10, 2)
    ) AS AverageCost,

    CAST(
        COUNT(*) * 100.0 /
        SUM(COUNT(*)) OVER ()
        AS DECIMAL(5, 2)
    ) AS Percentage

FROM dw.DimProduct

GROUP BY Category

ORDER BY AverageCost DESC;


GO
-----
WITH DimensionMetrics AS (

    SELECT
        'DimCustomer' AS DimensionName,
        300 AS ExpectedRows,
        COUNT(*) AS ActualRows
    FROM dw.DimCustomer

    UNION ALL

    SELECT
        'DimProduct',
        100,
        COUNT(*)
    FROM dw.DimProduct

    UNION ALL

    SELECT
        'DimDate',
        731,
        COUNT(*)
    FROM dw.DimDate
)

SELECT
    DimensionName,
    ExpectedRows,
    ActualRows,
    ActualRows - ExpectedRows AS Difference,

    CASE
        WHEN ActualRows = ExpectedRows
        THEN 'PASS'
        ELSE 'FAIL'
    END AS ValidationStatus

FROM DimensionMetrics

ORDER BY DimensionName;


GO
-----
WITH StagingMetrics AS (
    SELECT COUNT(*) AS StagingRows
    FROM stg.Sales
),

WarehouseMetrics AS (
    SELECT COUNT(*) AS WarehouseRows
    FROM dw.FactSales
)

SELECT
    s.StagingRows,
    w.WarehouseRows,

    s.StagingRows - w.WarehouseRows
        AS UnloadedRows,

    CAST(
        w.WarehouseRows * 100.0 /
        NULLIF(s.StagingRows, 0)
        AS DECIMAL(5, 2)
    ) AS LoadPercentage,

    CASE
        WHEN s.StagingRows = 15000
         AND w.WarehouseRows = 14940
        THEN 'PASS'
        ELSE 'FAIL'
    END AS ValidationStatus

FROM StagingMetrics AS s
CROSS JOIN WarehouseMetrics AS w;


GO
-----
SELECT
    COUNT(*) AS TotalSales,

    COUNT(DISTINCT SalesKey)
        AS UniqueSalesKeys,

    COUNT(DISTINCT SalesLineID)
        AS UniqueSalesLines,

    COUNT(*) - COUNT(DISTINCT SalesLineID)
        AS DuplicateSales,

    COUNT(DISTINCT OrderID)
        AS TotalOrders,

    COUNT(*) - COUNT(CustomerKey)
        AS MissingCustomerKeys,

    COUNT(*) - COUNT(ProductKey)
        AS MissingProductKeys,

    COUNT(*) - COUNT(DateKey)
        AS MissingDateKeys

FROM dw.FactSales;


GO
-----
SELECT
    f.SalesLineID,
    f.OrderID,
    f.CustomerKey,
    f.ProductKey,
    f.DateKey

FROM dw.FactSales AS f

LEFT JOIN dw.DimCustomer AS c
    ON f.CustomerKey = c.CustomerKey

LEFT JOIN dw.DimProduct AS p
    ON f.ProductKey = p.ProductKey

LEFT JOIN dw.DimDate AS d
    ON f.DateKey = d.DateKey

WHERE c.CustomerKey IS NULL
   OR p.ProductKey IS NULL
   OR d.DateKey IS NULL;


   GO
   -----
SELECT
    f.SalesLineID,
    f.Quantity,
    f.UnitPrice,
    p.UnitCost,

    f.SalesAmount AS StoredSalesAmount,
    f.Quantity * f.UnitPrice AS ExpectedSalesAmount,

    f.TotalCost AS StoredTotalCost,
    f.Quantity * p.UnitCost AS ExpectedTotalCost,

    f.Profit AS StoredProfit,

    f.Quantity * (f.UnitPrice - p.UnitCost)
        AS ExpectedProfit

FROM dw.FactSales AS f

INNER JOIN dw.DimProduct AS p
    ON f.ProductKey = p.ProductKey

WHERE f.SalesAmount <> f.Quantity * f.UnitPrice

   OR f.TotalCost <> f.Quantity * p.UnitCost

   OR f.Profit <> f.Quantity * (f.UnitPrice - p.UnitCost);


GO
-----
SELECT
    COUNT(*) AS TotalSalesLines,

    COUNT(DISTINCT OrderID) AS TotalOrders,

    COUNT(DISTINCT CustomerKey) AS ActiveCustomers,

    COUNT(DISTINCT ProductKey) AS ActiveProducts,

    SUM(Quantity) AS TotalQuantity,

    SUM(SalesAmount) AS TotalRevenue,

    SUM(TotalCost) AS TotalCost,

    SUM(Profit) AS GrossProfit,

    CAST(
        SUM(Profit) * 100.0 /
        NULLIF(SUM(SalesAmount), 0)
        AS DECIMAL(10, 2)
    ) AS GrossMarginPercentage,

    CAST(
        SUM(SalesAmount) /
        NULLIF(COUNT(DISTINCT OrderID), 0)
        AS DECIMAL(18, 2)
    ) AS AverageOrderValue

FROM dw.FactSales;


GO
-----
SELECT
    d.YearNumber,

    COUNT(DISTINCT f.OrderID)
        AS TotalOrders,

    SUM(f.Quantity)
        AS TotalQuantity,

    SUM(f.SalesAmount)
        AS TotalRevenue,

    SUM(f.TotalCost)
        AS TotalCost,

    SUM(f.Profit)
        AS GrossProfit,

    CAST(
        SUM(f.Profit) * 100.0 /
        NULLIF(SUM(f.SalesAmount), 0)
        AS DECIMAL(10, 2)
    ) AS GrossMarginPercentage

FROM dw.FactSales AS f

INNER JOIN dw.DimDate AS d
    ON f.DateKey = d.DateKey

GROUP BY d.YearNumber

ORDER BY d.YearNumber;


GO
-----
WITH WarehouseMetrics AS (

    SELECT
        'DimCustomer' AS TableName,
        300 AS ExpectedRows,
        COUNT(*) AS ActualRows
    FROM dw.DimCustomer

    UNION ALL

    SELECT
        'DimProduct',
        100,
        COUNT(*)
    FROM dw.DimProduct

    UNION ALL

    SELECT
        'DimDate',
        731,
        COUNT(*)
    FROM dw.DimDate

    UNION ALL

    SELECT
        'FactSales',
        14940,
        COUNT(*)
    FROM dw.FactSales
)

SELECT
    TableName,
    ExpectedRows,
    ActualRows,
    ActualRows - ExpectedRows AS Difference,

    CASE
        WHEN ActualRows = ExpectedRows
        THEN 'PASS'
        ELSE 'FAIL'
    END AS ValidationStatus

FROM WarehouseMetrics

ORDER BY TableName;


GO
-----