SELECT BatchID,COUNT(*) AS SalesRows,SUM(SalesAmount) AS Revenue FROM fact.Sales GROUP BY BatchID;
SELECT * FROM dim.Customer WHERE CustomerID='C0001' ORDER BY EffectiveFrom;
SELECT * FROM dim.Store WHERE StoreID='S01' ORDER BY EffectiveFrom;
SELECT * FROM dim.Product WHERE ProductID='P001';
SELECT * FROM audit.DQResults WHERE CheckStatus='FAIL';
SELECT * FROM audit.LoadLog;
SELECT SalesID,COUNT(*) FROM fact.Sales GROUP BY SalesID HAVING COUNT(*)>1;
