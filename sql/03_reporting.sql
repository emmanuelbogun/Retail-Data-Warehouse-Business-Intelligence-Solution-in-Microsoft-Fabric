CREATE VIEW rpt.vw_MonthlySales AS SELECT d.Year,d.MonthNumber,p.Category,SUM(f.SalesAmount) AS Revenue,COUNT_BIG(*) AS Transactions FROM fact.Sales f JOIN dim.Date d ON d.DateKey=f.DateKey JOIN dim.Product p ON p.ProductKey=f.ProductKey GROUP BY d.Year,d.MonthNumber,p.Category;
GO
CREATE VIEW rpt.vw_DataQuality AS SELECT BatchID,CheckID,CheckStatus,FailedRecords FROM audit.DQResults;
