USE [Pulse_Retail_DW];
SET NOCOUNT ON;

SELECT TABLE_SCHEMA, TABLE_NAME
FROM INFORMATION_SCHEMA.TABLES
WHERE TABLE_TYPE = 'BASE TABLE'
ORDER BY TABLE_NAME;

SELECT N'Dim Customer' AS [Table Name], COUNT(*) AS [Rows] FROM dbo.[Dim Customer]
UNION ALL SELECT N'Dim Date', COUNT(*) FROM dbo.[Dim Date]
UNION ALL SELECT N'Dim Geography', COUNT(*) FROM dbo.[Dim Geography]
UNION ALL SELECT N'Dim Product', COUNT(*) FROM dbo.[Dim Product]
UNION ALL SELECT N'Dim Segment', COUNT(*) FROM dbo.[Dim Segment]
UNION ALL SELECT N'Dim Ship Mode', COUNT(*) FROM dbo.[Dim Ship Mode]
UNION ALL SELECT N'Fact Sales', COUNT(*) FROM dbo.[Fact Sales];

SELECT [Segment ID], [Customer Segment]
FROM dbo.[Dim Segment]
ORDER BY [Segment ID];

SELECT [Ship Mode ID], [Ship Mode]
FROM dbo.[Dim Ship Mode]
ORDER BY [Ship Mode ID];

SELECT COUNT(*) AS [Total Records],
       COUNT(s.[Segment ID]) AS [Matched Segments],
       COUNT(m.[Ship Mode ID]) AS [Matched Ship Modes],
       COUNT(*) - COUNT(s.[Segment ID]) AS [Unmatched Segments],
       COUNT(*) - COUNT(m.[Ship Mode ID]) AS [Unmatched Ship Modes],
       SUM(CASE WHEN f.[Segment ID] = s.[Segment ID] THEN 0 ELSE 1 END) AS [Segment Mapping Errors],
       SUM(CASE WHEN f.[Ship Mode ID] = m.[Ship Mode ID] THEN 0 ELSE 1 END) AS [Ship Mode Mapping Errors]
FROM dbo.[Fact Sales] AS f
LEFT JOIN dbo.[Dim Customer] AS c ON f.[Customer ID] = c.[Customer ID]
LEFT JOIN dbo.[Dim Segment] AS s ON c.[Customer Segment] = s.[Customer Segment]
LEFT JOIN dbo.[Dim Ship Mode] AS m ON f.[Ship Mode] = m.[Ship Mode];

SELECT fk.name AS [Foreign Key],
       OBJECT_NAME(fk.parent_object_id) AS [Fact Table],
       COL_NAME(fkc.parent_object_id, fkc.parent_column_id) AS [Foreign Key Column],
       OBJECT_NAME(fk.referenced_object_id) AS [Dimension Table],
       COL_NAME(fkc.referenced_object_id, fkc.referenced_column_id) AS [Primary Key Column],
       fk.is_disabled AS [Is Disabled],
       fk.is_not_trusted AS [Is Not Trusted]
FROM sys.foreign_keys AS fk
JOIN sys.foreign_key_columns AS fkc ON fk.object_id = fkc.constraint_object_id
WHERE fk.parent_object_id = OBJECT_ID(N'dbo.[Fact Sales]')
ORDER BY fk.name;

SELECT COUNT(*) AS [Total Records],
       COUNT(DISTINCT [Order ID]) AS [Total Orders],
       COUNT(DISTINCT [Customer ID]) AS [Total Customers],
       COUNT(DISTINCT [Product Key]) AS [Total Products],
       COUNT(DISTINCT [Segment ID]) AS [Total Segments],
       COUNT(DISTINCT [Ship Mode ID]) AS [Total Ship Modes],
       SUM([Sales]) AS [Total Sales]
FROM dbo.[Fact Sales];

SELECT [Order ID],
       COUNT(DISTINCT [Order Date Final]) AS [Order Dates],
       COUNT(DISTINCT [Ship Date Final]) AS [Ship Dates],
       COUNT(DISTINCT [Ship Mode ID]) AS [Ship Modes]
FROM dbo.[Fact Sales]
GROUP BY [Order ID]
HAVING COUNT(DISTINCT [Order Date Final]) <> 1
    OR COUNT(DISTINCT [Ship Date Final]) <> 1
    OR COUNT(DISTINCT [Ship Mode ID]) <> 1
    OR COUNT(*) <> COUNT([Order Date Final])
    OR COUNT(*) <> COUNT([Ship Date Final])
    OR COUNT(*) <> COUNT([Ship Mode ID]);

;WITH ShippingOrders AS (
    SELECT [Order ID], MAX([Ship Mode ID]) AS ShipModeID,
           MAX(DATEDIFF(DAY, [Order Date Final], [Ship Date Final])) AS ShippingDays
    FROM dbo.[Fact Sales]
    GROUP BY [Order ID]
)
SELECT COUNT(*) AS [Total Orders],
       MIN(ShippingDays) AS [Minimum Shipping Days],
       MAX(ShippingDays) AS [Maximum Shipping Days],
       CAST(AVG(CAST(ShippingDays AS DECIMAL(19,6))) AS DECIMAL(19,2)) AS [Average Shipping Days],
       SUM(CASE WHEN ShipModeID = 2 THEN 1 ELSE 0 END) AS [Same Day Orders],
       SUM(CASE WHEN ShipModeID = 2 AND ShippingDays > 0 THEN 1 ELSE 0 END) AS [Same Day Exceptions],
       CAST(100.0 * SUM(CASE WHEN ShipModeID = 2 AND ShippingDays > 0 THEN 1 ELSE 0 END)
           / NULLIF(SUM(CASE WHEN ShipModeID = 2 THEN 1 ELSE 0 END), 0)
           AS DECIMAL(9,2)) AS [Same Day Exception Rate %]
FROM ShippingOrders;

SELECT COUNT(*) AS [Sales Records],
       COUNT(DISTINCT [Order ID]) AS [Total Orders],
       COUNT(DISTINCT [Customer ID]) AS [Total Customers],
       COUNT(DISTINCT [Product Key]) AS [Total Products],
       SUM([Sales]) AS [Total Sales],
       CAST(SUM([Sales]) / NULLIF(COUNT(DISTINCT [Order ID]), 0) AS decimal(19,2)) AS [Average Order Value]
FROM dbo.[Fact Sales];

;WITH Annual AS (
    SELECT d.[Year], SUM(f.[Sales]) AS Sales,
           COUNT(DISTINCT f.[Order ID]) AS Orders,
           CAST(SUM(f.[Sales]) / NULLIF(COUNT(DISTINCT f.[Order ID]), 0) AS decimal(19,6)) AS AOV
    FROM dbo.[Fact Sales] AS f
    JOIN dbo.[Dim Date] AS d ON f.[Order Date Final] = d.[Date]
    GROUP BY d.[Year]
), Previous AS (
    SELECT *, LAG([Year]) OVER (ORDER BY [Year]) AS PreviousYear,
           LAG(Sales) OVER (ORDER BY [Year]) AS PreviousSales,
           LAG(AOV) OVER (ORDER BY [Year]) AS PreviousAOV
    FROM Annual
)
SELECT [Year], Sales AS [Total Sales], Orders AS [Total Orders],
       CAST(AOV AS decimal(19,2)) AS [Average Order Value],
       CASE WHEN PreviousYear = [Year] - 1 THEN
           CAST(100.0 * (Sales - PreviousSales) / NULLIF(PreviousSales, 0) AS decimal(9,2)) END AS [Sales YoY Growth %],
       CASE WHEN PreviousYear = [Year] - 1 THEN
           CAST(100.0 * (AOV - PreviousAOV) / NULLIF(PreviousAOV, 0) AS decimal(9,2)) END AS [AOV YoY Growth %]
FROM Previous
ORDER BY [Year];

;WITH CategorySales AS (
    SELECT p.[Category], SUM(f.[Sales]) AS Sales,
           COUNT(DISTINCT f.[Order ID]) AS Orders,
           COUNT(DISTINCT f.[Customer ID]) AS Customers,
           COUNT(DISTINCT f.[Product Key]) AS Products
    FROM dbo.[Fact Sales] AS f
    JOIN dbo.[Dim Product] AS p ON f.[Product Key] = p.[Product Key]
    GROUP BY p.[Category]
)
SELECT [Category], Sales AS [Total Sales], Orders AS [Total Orders],
       Customers AS [Total Customers], Products AS [Total Products],
       CAST(100.0 * Sales / NULLIF(SUM(Sales) OVER (), 0) AS decimal(9,2)) AS [Sales Contribution %],
       CAST(Sales / NULLIF(Orders, 0) AS decimal(19,2)) AS [Average Order Value]
FROM CategorySales
ORDER BY Sales DESC;

;WITH AnnualCategory AS (
    SELECT d.[Year], p.[Category], SUM(f.[Sales]) AS Sales
    FROM dbo.[Fact Sales] AS f
    JOIN dbo.[Dim Date] AS d ON f.[Order Date Final] = d.[Date]
    JOIN dbo.[Dim Product] AS p ON f.[Product Key] = p.[Product Key]
    GROUP BY d.[Year], p.[Category]
), Previous AS (
    SELECT *, LAG([Year]) OVER (PARTITION BY [Category] ORDER BY [Year]) AS PreviousYear,
           LAG(Sales) OVER (PARTITION BY [Category] ORDER BY [Year]) AS PreviousSales
    FROM AnnualCategory
)
SELECT [Year], [Category], Sales AS [Total Sales],
       CASE WHEN PreviousYear = [Year] - 1 THEN
           Sales - PreviousSales END AS [Sales YoY Change],
       CASE WHEN PreviousYear = [Year] - 1 THEN
           CAST(100.0 * (Sales - PreviousSales) / NULLIF(PreviousSales, 0) AS decimal(9,2)) END AS [Sales YoY Growth %]
FROM Previous
ORDER BY [Year], [Sales YoY Growth %] DESC, [Category];

SELECT p.[Category], p.[Sub-Category], SUM(f.[Sales]) AS [Total Sales],
       COUNT(DISTINCT f.[Order ID]) AS [Total Orders],
       CAST(SUM(f.[Sales]) / NULLIF(COUNT(DISTINCT f.[Order ID]), 0) AS decimal(19,2)) AS [Average Order Value]
FROM dbo.[Fact Sales] AS f
JOIN dbo.[Dim Product] AS p ON f.[Product Key] = p.[Product Key]
GROUP BY p.[Category], p.[Sub-Category]
ORDER BY [Total Sales] DESC;

SELECT TOP (10) p.[Product Key], p.[Product Name], p.[Category],
       SUM(f.[Sales]) AS [Total Sales], COUNT(DISTINCT f.[Order ID]) AS [Total Orders]
FROM dbo.[Fact Sales] AS f
JOIN dbo.[Dim Product] AS p ON f.[Product Key] = p.[Product Key]
GROUP BY p.[Product Key], p.[Product Name], p.[Category]
ORDER BY [Total Sales] DESC, p.[Product Key];

;WITH AnnualTables AS (
    SELECT d.[Year], SUM(f.[Sales]) AS Sales,
           COUNT(DISTINCT f.[Order ID]) AS Orders,
           CAST(SUM(f.[Sales]) / NULLIF(COUNT(DISTINCT f.[Order ID]), 0) AS decimal(19,6)) AS AOV
    FROM dbo.[Fact Sales] AS f
    JOIN dbo.[Dim Product] AS p ON f.[Product Key] = p.[Product Key]
    JOIN dbo.[Dim Date] AS d ON f.[Order Date Final] = d.[Date]
    WHERE p.[Category] = 'Furniture' AND p.[Sub-Category] = 'Tables'
    GROUP BY d.[Year]
), Previous AS (
    SELECT *, LAG([Year]) OVER (ORDER BY [Year]) AS PreviousYear,
           LAG(Sales) OVER (ORDER BY [Year]) AS PreviousSales,
           LAG(AOV) OVER (ORDER BY [Year]) AS PreviousAOV
    FROM AnnualTables
)
SELECT [Year], Sales AS [Tables Sales], Orders AS [Total Orders],
       CAST(AOV AS decimal(19,2)) AS [Average Order Value],
       CASE WHEN PreviousYear = [Year] - 1 THEN
           CAST(100.0 * (Sales - PreviousSales) / NULLIF(PreviousSales, 0) AS decimal(9,2)) END AS [Sales YoY Growth %],
       CASE WHEN PreviousYear = [Year] - 1 THEN
           CAST(100.0 * (AOV - PreviousAOV) / NULLIF(PreviousAOV, 0) AS decimal(9,2)) END AS [AOV YoY Growth %]
FROM Previous
ORDER BY [Year];

SELECT s.[Customer Segment], SUM(f.[Sales]) AS [Total Sales],
       COUNT(DISTINCT f.[Order ID]) AS [Total Orders],
       COUNT(DISTINCT f.[Customer ID]) AS [Total Customers],
       CAST(SUM(f.[Sales]) / NULLIF(COUNT(DISTINCT f.[Order ID]), 0) AS decimal(19,2)) AS [Average Order Value]
FROM dbo.[Fact Sales] AS f
JOIN dbo.[Dim Segment] AS s ON f.[Segment ID] = s.[Segment ID]
GROUP BY s.[Customer Segment]
ORDER BY [Total Sales] DESC;

SELECT g.[Region], SUM(f.[Sales]) AS [Total Sales],
       COUNT(DISTINCT f.[Order ID]) AS [Total Orders],
       COUNT(DISTINCT f.[Customer ID]) AS [Total Customers],
       CAST(SUM(f.[Sales]) / NULLIF(COUNT(DISTINCT f.[Order ID]), 0) AS decimal(19,2)) AS [Average Order Value]
FROM dbo.[Fact Sales] AS f
JOIN dbo.[Dim Geography] AS g ON f.[Geography Key] = g.[Geography Key]
GROUP BY g.[Region]
ORDER BY [Total Sales] DESC;

;WITH RepeatCustomers AS (
    SELECT [Customer ID]
    FROM dbo.[Fact Sales]
    GROUP BY [Customer ID]
    HAVING COUNT(DISTINCT [Order ID]) > 1
), CustomerCounts AS (
    SELECT (SELECT COUNT(*) FROM RepeatCustomers) AS RepeatCount,
           COUNT(DISTINCT [Customer ID]) AS CustomerCount
    FROM dbo.[Fact Sales]
)
SELECT CustomerCount AS [Total Customers], RepeatCount AS [Repeat Customers],
       CAST(100.0 * RepeatCount / NULLIF(CustomerCount, 0) AS decimal(9,2)) AS [Repeat Customer Rate %]
FROM CustomerCounts;

;WITH OrderDates AS (
    SELECT [Order ID], MIN([Order Date Final]) AS OrderDate, MAX([Ship Date Final]) AS ShipDate
    FROM dbo.[Fact Sales]
    GROUP BY [Order ID]
)
SELECT COUNT(*) AS [Total Orders],
       CAST(AVG(CAST(DATEDIFF(day, OrderDate, ShipDate) AS decimal(19,6))) AS decimal(19,2)) AS [Average Shipping Days]
FROM OrderDates;

;WITH ShippingOrders AS (
    SELECT m.[Ship Mode], f.[Order ID], SUM(f.[Sales]) AS Sales,
           DATEDIFF(day, MIN(f.[Order Date Final]), MAX(f.[Ship Date Final])) AS ShippingDays
    FROM dbo.[Fact Sales] AS f
    JOIN dbo.[Dim Ship Mode] AS m ON f.[Ship Mode ID] = m.[Ship Mode ID]
    GROUP BY m.[Ship Mode], f.[Order ID]
)
SELECT [Ship Mode], COUNT(*) AS [Total Orders], SUM(Sales) AS [Total Sales],
       CAST(AVG(CAST(ShippingDays AS decimal(19,6))) AS decimal(19,2)) AS [Average Shipping Days],
       CASE WHEN [Ship Mode] = 'Same Day' THEN SUM(CASE WHEN ShippingDays > 0 THEN 1 ELSE 0 END) END AS [Same Day Exceptions],
       CASE WHEN [Ship Mode] = 'Same Day' THEN
           CAST(100.0 * SUM(CASE WHEN ShippingDays > 0 THEN 1 ELSE 0 END) / NULLIF(COUNT(*), 0) AS decimal(9,2)) END AS [Same Day Exception Rate %]
FROM ShippingOrders
GROUP BY [Ship Mode]
ORDER BY [Total Orders] DESC;

;WITH SameDayOrders AS (
    SELECT g.[Region], f.[Order ID],
           DATEDIFF(day, MIN(f.[Order Date Final]), MAX(f.[Ship Date Final])) AS ShippingDays
    FROM dbo.[Fact Sales] AS f
    JOIN dbo.[Dim Geography] AS g ON f.[Geography Key] = g.[Geography Key]
    JOIN dbo.[Dim Ship Mode] AS m ON f.[Ship Mode ID] = m.[Ship Mode ID]
    WHERE m.[Ship Mode] = N'Same Day'
    GROUP BY g.[Region], f.[Order ID]
)
SELECT [Region], COUNT(*) AS [Same Day Orders],
       SUM(CASE WHEN ShippingDays > 0 THEN 1 ELSE 0 END) AS [Same Day Exceptions],
       CAST(100.0 * SUM(CASE WHEN ShippingDays > 0 THEN 1 ELSE 0 END) / NULLIF(COUNT(*), 0) AS decimal(9,2)) AS [Same Day Exception Rate %]
FROM SameDayOrders
GROUP BY [Region]
ORDER BY [Same Day Exceptions] DESC, [Region];

SELECT f.[Row ID], f.[Order Date Final], f.[Ship Date Final],
       f.[Order ID], f.[Ship Mode], f.[Customer ID], f.[Sales],
       f.[Product Key], f.[Geography Key], f.[Ship Mode ID], f.[Segment ID],
       DATEDIFF(DAY, f.[Order Date Final], f.[Ship Date Final]) AS [Shipping Days],
       CASE WHEN m.[Ship Mode] = N'Same Day'
                 AND f.[Ship Date Final] > f.[Order Date Final]
            THEN 1 ELSE 0 END AS [Same Day Exception Flag]
FROM dbo.[Fact Sales] AS f
JOIN dbo.[Dim Ship Mode] AS m ON f.[Ship Mode ID] = m.[Ship Mode ID];
