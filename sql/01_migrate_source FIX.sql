-- Existing warehouse only. Stop copy jobs first.
-- This deliberately refuses to discard raw data. Export or clear it explicitly first.
IF EXISTS (SELECT 1 FROM src.Products) OR EXISTS (SELECT 1 FROM src.Sales)
    THROW 50010, 'Source tables are not empty. Back up and clear them before migration.', 1;
DROP TABLE src.Products;
DROP TABLE src.Sales;
CREATE TABLE src.Products (BatchID varchar(20), ProductID varchar(20), ProductName varchar(100), Category varchar(100), UnitPrice varchar(8000));
CREATE TABLE src.Sales (BatchID varchar(20), SalesID varchar(50), CustomerID varchar(20), ProductID varchar(20), StoreID varchar(20), SalesDate varchar(8000), Quantity varchar(8000), UnitPrice varchar(8000));
