CREATE OR ALTER PROCEDURE rpt.usp_LoadWarehouse @BatchID varchar(20), @RunID varchar(50), @EffectiveDate date AS
BEGIN
SET NOCOUNT ON;
IF EXISTS (SELECT 1 FROM audit.LoadLog WHERE BatchID=@BatchID AND Status='SUCCESS')
BEGIN
 INSERT INTO audit.LoadLog VALUES (@RunID,@BatchID,'SKIPPED',SYSUTCDATETIME(),'Already committed'); RETURN;
END;
INSERT INTO audit.LoadLog VALUES (@RunID,@BatchID,'STARTED',SYSUTCDATETIME(),NULL);
BEGIN TRY
DELETE FROM stg.Customers WHERE BatchID=@BatchID;
INSERT INTO stg.Customers SELECT * FROM src.Customers WHERE BatchID=@BatchID;
DELETE FROM stg.Products WHERE BatchID=@BatchID;
-- Convert raw text explicitly; blanks and malformed prices become NULL.
INSERT INTO stg.Products (BatchID,ProductID,ProductName,Category,UnitPrice)
SELECT BatchID,ProductID,ProductName,Category,
       TRY_CAST(NULLIF(TRIM(UnitPrice),'') AS decimal(18,2))
FROM src.Products WHERE BatchID=@BatchID;
DELETE FROM stg.Stores WHERE BatchID=@BatchID;
INSERT INTO stg.Stores SELECT * FROM src.Stores WHERE BatchID=@BatchID;
DELETE FROM stg.Sales WHERE BatchID=@BatchID;
INSERT INTO stg.Sales (BatchID,SalesID,CustomerID,ProductID,StoreID,SalesDate,Quantity,UnitPrice)
SELECT BatchID,SalesID,CustomerID,ProductID,StoreID,
       TRY_CONVERT(date,NULLIF(TRIM(SalesDate),''),23),
       TRY_CAST(NULLIF(TRIM(Quantity),'') AS int),
       TRY_CAST(NULLIF(TRIM(UnitPrice),'') AS decimal(18,2))
FROM src.Sales WHERE BatchID=@BatchID;
INSERT INTO audit.DQResults SELECT @RunID,@BatchID,'DQ01',COUNT_BIG(*),CASE WHEN COUNT_BIG(*)=0 THEN 'PASS' ELSE 'FAIL' END FROM stg.Customers s WHERE BatchID=@BatchID AND (CustomerID IS NULL OR CustomerID = '');
INSERT INTO audit.DQResults SELECT @RunID,@BatchID,'DQ02',COUNT_BIG(*),CASE WHEN COUNT_BIG(*)=0 THEN 'PASS' ELSE 'FAIL' END FROM stg.Products s WHERE BatchID=@BatchID AND (ProductID IS NULL OR ProductID = '');
INSERT INTO audit.DQResults SELECT @RunID,@BatchID,'DQ03',COUNT_BIG(*),CASE WHEN COUNT_BIG(*)=0 THEN 'PASS' ELSE 'FAIL' END FROM stg.Stores s WHERE BatchID=@BatchID AND (StoreID IS NULL OR StoreID = '');
INSERT INTO audit.DQResults SELECT @RunID,@BatchID,'DQ04',COUNT_BIG(*),CASE WHEN COUNT_BIG(*)=0 THEN 'PASS' ELSE 'FAIL' END FROM stg.Sales s WHERE BatchID=@BatchID AND (SalesID IS NULL OR SalesID = '');
INSERT INTO audit.DQResults SELECT @RunID,@BatchID,'DQ05',COUNT_BIG(*),CASE WHEN COUNT_BIG(*)=0 THEN 'PASS' ELSE 'FAIL' END FROM stg.Customers s WHERE BatchID=@BatchID AND (CustomerID IN (SELECT CustomerID FROM stg.Customers WHERE BatchID=@BatchID GROUP BY CustomerID HAVING COUNT(*)>1));
INSERT INTO audit.DQResults SELECT @RunID,@BatchID,'DQ06',COUNT_BIG(*),CASE WHEN COUNT_BIG(*)=0 THEN 'PASS' ELSE 'FAIL' END FROM stg.Products s WHERE BatchID=@BatchID AND (ProductID IN (SELECT ProductID FROM stg.Products WHERE BatchID=@BatchID GROUP BY ProductID HAVING COUNT(*)>1));
INSERT INTO audit.DQResults SELECT @RunID,@BatchID,'DQ07',COUNT_BIG(*),CASE WHEN COUNT_BIG(*)=0 THEN 'PASS' ELSE 'FAIL' END FROM stg.Stores s WHERE BatchID=@BatchID AND (StoreID IN (SELECT StoreID FROM stg.Stores WHERE BatchID=@BatchID GROUP BY StoreID HAVING COUNT(*)>1));
INSERT INTO audit.DQResults SELECT @RunID,@BatchID,'DQ08',COUNT_BIG(*),CASE WHEN COUNT_BIG(*)=0 THEN 'PASS' ELSE 'FAIL' END FROM stg.Sales s WHERE BatchID=@BatchID AND (SalesID IN (SELECT SalesID FROM stg.Sales WHERE BatchID=@BatchID GROUP BY SalesID HAVING COUNT(*)>1));
INSERT INTO audit.DQResults SELECT @RunID,@BatchID,'DQ09',COUNT_BIG(*),CASE WHEN COUNT_BIG(*)=0 THEN 'PASS' ELSE 'FAIL' END FROM stg.Sales s WHERE BatchID=@BatchID AND (Quantity IS NULL OR Quantity<=0);
INSERT INTO audit.DQResults SELECT @RunID,@BatchID,'DQ10',COUNT_BIG(*),CASE WHEN COUNT_BIG(*)=0 THEN 'PASS' ELSE 'FAIL' END FROM stg.Sales s WHERE BatchID=@BatchID AND (UnitPrice IS NULL OR UnitPrice<0);
INSERT INTO audit.DQResults SELECT @RunID,@BatchID,'DQ11',COUNT_BIG(*),CASE WHEN COUNT_BIG(*)=0 THEN 'PASS' ELSE 'FAIL' END FROM stg.Sales s WHERE BatchID=@BatchID AND (SalesDate IS NULL OR SalesDate>@EffectiveDate OR SalesDate<'2026-01-01');
INSERT INTO audit.DQResults SELECT @RunID,@BatchID,'DQ12',COUNT_BIG(*),CASE WHEN COUNT_BIG(*)=0 THEN 'PASS' ELSE 'FAIL' END FROM stg.Customers s WHERE BatchID=@BatchID AND (Email IS NULL OR Email NOT LIKE '%_@_%._%');
INSERT INTO audit.DQResults SELECT @RunID,@BatchID,'DQ13',COUNT_BIG(*),CASE WHEN COUNT_BIG(*)=0 THEN 'PASS' ELSE 'FAIL' END FROM stg.Customers s WHERE BatchID=@BatchID AND (Segment IS NULL OR Segment NOT IN ('Standard','Premium'));
INSERT INTO audit.DQResults SELECT @RunID,@BatchID,'DQ14',COUNT_BIG(*),CASE WHEN COUNT_BIG(*)=0 THEN 'PASS' ELSE 'FAIL' END FROM stg.Products s WHERE BatchID=@BatchID AND (Category IS NULL OR TRIM(Category)='' OR UnitPrice IS NULL OR UnitPrice<0); -- DQ14: product category and price validity
IF EXISTS (SELECT 1 FROM audit.DQResults WHERE RunID=@RunID AND CheckStatus='FAIL' AND CheckID IN ('DQ01','DQ02','DQ03','DQ05','DQ06','DQ07','DQ12','DQ13','DQ14')) THROW 50001,'Invalid dimension batch',1;
BEGIN TRANSACTION;
UPDATE d SET ProductName=s.ProductName,Category=s.Category,UnitPrice=s.UnitPrice FROM dim.Product d JOIN stg.Products s ON d.ProductID=s.ProductID WHERE s.BatchID=@BatchID;
INSERT INTO dim.Product (ProductID,ProductName,Category,UnitPrice) SELECT ProductID,ProductName,Category,UnitPrice FROM stg.Products s WHERE BatchID=@BatchID AND NOT EXISTS (SELECT 1 FROM dim.Product d WHERE d.ProductID=s.ProductID);
UPDATE d SET EffectiveTo=@EffectiveDate,IsCurrent=0 FROM dim.Store d JOIN stg.Stores s ON d.StoreID=s.StoreID WHERE s.BatchID=@BatchID AND d.IsCurrent=1 AND (d.Region<>s.Region OR d.StoreName<>s.StoreName);
INSERT INTO dim.Store (StoreID,StoreName,Region,EffectiveFrom,EffectiveTo,IsCurrent) SELECT StoreID,StoreName,Region,@EffectiveDate,'9999-12-31',1 FROM stg.Stores s WHERE BatchID=@BatchID AND NOT EXISTS (SELECT 1 FROM dim.Store d WHERE d.StoreID=s.StoreID AND d.IsCurrent=1);
UPDATE d SET EffectiveTo=@EffectiveDate,IsCurrent=0 FROM dim.Customer d JOIN stg.Customers s ON d.CustomerID=s.CustomerID WHERE s.BatchID=@BatchID AND d.IsCurrent=1 AND d.HistoricalSegment<>s.Segment;
UPDATE d SET CurrentSegment=s.Segment,CustomerName=s.CustomerName,Email=s.Email,City=s.City FROM dim.Customer d JOIN stg.Customers s ON d.CustomerID=s.CustomerID WHERE s.BatchID=@BatchID;
INSERT INTO dim.Customer (CustomerID,CustomerName,Email,City,HistoricalSegment,CurrentSegment,EffectiveFrom,EffectiveTo,IsCurrent) SELECT CustomerID,CustomerName,Email,City,Segment,Segment,@EffectiveDate,'9999-12-31',1 FROM stg.Customers s WHERE BatchID=@BatchID AND NOT EXISTS (SELECT 1 FROM dim.Customer d WHERE d.CustomerID=s.CustomerID AND d.IsCurrent=1);
INSERT INTO audit.DQResults SELECT @RunID,@BatchID,'DQ15',COUNT_BIG(*),CASE WHEN COUNT_BIG(*)=0 THEN 'PASS' ELSE 'FAIL' END FROM stg.Sales s WHERE BatchID=@BatchID AND (s.SalesDate IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dim.Customer d WHERE d.CustomerID=s.CustomerID AND s.SalesDate>=d.EffectiveFrom AND s.SalesDate<d.EffectiveTo));
INSERT INTO audit.DQResults SELECT @RunID,@BatchID,'DQ16',COUNT_BIG(*),CASE WHEN COUNT_BIG(*)=0 THEN 'PASS' ELSE 'FAIL' END FROM stg.Sales s WHERE BatchID=@BatchID AND (NOT EXISTS (SELECT 1 FROM dim.Product d WHERE d.ProductID=s.ProductID));
INSERT INTO audit.DQResults SELECT @RunID,@BatchID,'DQ17',COUNT_BIG(*),CASE WHEN COUNT_BIG(*)=0 THEN 'PASS' ELSE 'FAIL' END FROM stg.Sales s WHERE BatchID=@BatchID AND (s.SalesDate IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dim.Store d WHERE d.StoreID=s.StoreID AND s.SalesDate>=d.EffectiveFrom AND s.SalesDate<d.EffectiveTo));
INSERT INTO audit.RejectedRecords SELECT @RunID,@BatchID,SalesID,'DQ04' FROM stg.Sales s WHERE BatchID=@BatchID AND (SalesID IS NULL OR SalesID = '');
INSERT INTO audit.RejectedRecords SELECT @RunID,@BatchID,SalesID,'DQ08' FROM stg.Sales s WHERE BatchID=@BatchID AND (SalesID IN (SELECT SalesID FROM stg.Sales WHERE BatchID=@BatchID GROUP BY SalesID HAVING COUNT(*)>1));
INSERT INTO audit.RejectedRecords SELECT @RunID,@BatchID,SalesID,'DQ09' FROM stg.Sales s WHERE BatchID=@BatchID AND (Quantity IS NULL OR Quantity<=0);
INSERT INTO audit.RejectedRecords SELECT @RunID,@BatchID,SalesID,'DQ10' FROM stg.Sales s WHERE BatchID=@BatchID AND (UnitPrice IS NULL OR UnitPrice<0);
INSERT INTO audit.RejectedRecords SELECT @RunID,@BatchID,SalesID,'DQ11' FROM stg.Sales s WHERE BatchID=@BatchID AND (SalesDate IS NULL OR SalesDate>@EffectiveDate OR SalesDate<'2026-01-01');
INSERT INTO audit.RejectedRecords SELECT @RunID,@BatchID,SalesID,'DQ15' FROM stg.Sales s WHERE BatchID=@BatchID AND (s.SalesDate IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dim.Customer d WHERE d.CustomerID=s.CustomerID AND s.SalesDate>=d.EffectiveFrom AND s.SalesDate<d.EffectiveTo));
INSERT INTO audit.RejectedRecords SELECT @RunID,@BatchID,SalesID,'DQ16' FROM stg.Sales s WHERE BatchID=@BatchID AND (NOT EXISTS (SELECT 1 FROM dim.Product d WHERE d.ProductID=s.ProductID));
INSERT INTO audit.RejectedRecords SELECT @RunID,@BatchID,SalesID,'DQ17' FROM stg.Sales s WHERE BatchID=@BatchID AND (s.SalesDate IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dim.Store d WHERE d.StoreID=s.StoreID AND s.SalesDate>=d.EffectiveFrom AND s.SalesDate<d.EffectiveTo));
INSERT INTO fact.Sales SELECT s.SalesID,c.CustomerKey,p.ProductKey,t.StoreKey,d.DateKey,s.Quantity,s.UnitPrice,s.Quantity*s.UnitPrice,@BatchID FROM stg.Sales s JOIN dim.Customer c ON c.CustomerID=s.CustomerID AND s.SalesDate>=c.EffectiveFrom AND s.SalesDate<c.EffectiveTo JOIN dim.Store t ON t.StoreID=s.StoreID AND s.SalesDate>=t.EffectiveFrom AND s.SalesDate<t.EffectiveTo JOIN dim.Product p ON p.ProductID=s.ProductID JOIN dim.Date d ON d.FullDate=s.SalesDate WHERE s.BatchID=@BatchID AND s.SalesID IS NOT NULL AND NOT EXISTS (SELECT 1 FROM audit.RejectedRecords r WHERE r.RunID=@RunID AND r.SalesID=s.SalesID) AND NOT EXISTS (SELECT 1 FROM fact.Sales f WHERE f.SalesID=s.SalesID);
DECLARE @bad bigint;
SET @bad=(SELECT COUNT(*) FROM (SELECT CustomerID FROM dim.Customer GROUP BY CustomerID HAVING SUM(CAST(IsCurrent AS int))<>1 UNION ALL SELECT StoreID FROM dim.Store GROUP BY StoreID HAVING SUM(CAST(IsCurrent AS int))<>1) q);
INSERT INTO audit.DQResults VALUES (@RunID,@BatchID,'DQ18',@bad,CASE WHEN @bad=0 THEN 'PASS' ELSE 'FAIL' END);
IF @bad>0 THROW 50002,'Critical DQ18 failure',1;
SET @bad=(SELECT COUNT(*) FROM dim.Customer a JOIN dim.Customer b ON a.CustomerID=b.CustomerID AND a.CustomerKey<b.CustomerKey AND a.EffectiveFrom<b.EffectiveTo AND b.EffectiveFrom<a.EffectiveTo)+(SELECT COUNT(*) FROM dim.Store a JOIN dim.Store b ON a.StoreID=b.StoreID AND a.StoreKey<b.StoreKey AND a.EffectiveFrom<b.EffectiveTo AND b.EffectiveFrom<a.EffectiveTo);
INSERT INTO audit.DQResults VALUES (@RunID,@BatchID,'DQ19',@bad,CASE WHEN @bad=0 THEN 'PASS' ELSE 'FAIL' END);
IF @bad>0 THROW 50002,'Critical DQ19 failure',1;
SET @bad=CASE WHEN (SELECT COUNT(*) FROM fact.Sales WHERE BatchID=@BatchID)=(SELECT COUNT(*) FROM stg.Sales s WHERE BatchID=@BatchID AND SalesID IS NOT NULL AND NOT EXISTS (SELECT 1 FROM audit.RejectedRecords r WHERE r.RunID=@RunID AND r.SalesID=s.SalesID)) AND COALESCE((SELECT SUM(SalesAmount) FROM fact.Sales WHERE BatchID=@BatchID),0)=COALESCE((SELECT SUM(Quantity*UnitPrice) FROM stg.Sales s WHERE BatchID=@BatchID AND SalesID IS NOT NULL AND NOT EXISTS (SELECT 1 FROM audit.RejectedRecords r WHERE r.RunID=@RunID AND r.SalesID=s.SalesID)),0) THEN 0 ELSE 1 END;
INSERT INTO audit.DQResults VALUES (@RunID,@BatchID,'DQ20',@bad,CASE WHEN @bad=0 THEN 'PASS' ELSE 'FAIL' END);
IF @bad>0 THROW 50002,'Critical DQ20 failure',1;
INSERT INTO audit.LoadLog VALUES (@RunID,@BatchID,'SUCCESS',SYSUTCDATETIME(),NULL);
COMMIT;
END TRY
BEGIN CATCH
IF @@TRANCOUNT>0 ROLLBACK;
INSERT INTO audit.LoadLog VALUES (@RunID,@BatchID,'FAILED',SYSUTCDATETIME(),ERROR_MESSAGE());
THROW;
END CATCH;
END;
