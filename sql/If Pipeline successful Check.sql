SELECT * FROM audit.LoadLog WHERE BatchID='B01';
SELECT COUNT(*) AS SalesRows FROM fact.Sales;
SELECT CheckID,FailedRecords,CheckStatus
FROM audit.DQResults WHERE BatchID='B01' ORDER BY CheckID;
SELECT * FROM dim.Product WHERE ProductID='P001';