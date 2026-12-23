import csv, random
from pathlib import Path
from datetime import date,timedelta
r=random.Random(42); root=Path(__file__).parent/'data'
for b,n in [(1,20000),(2,1000),(3,1000)]:
 d=root/f'batch_{b:02}'; d.mkdir(parents=True,exist_ok=True); day=date(2026,1,b).isoformat(); batch=f'B{b:02}'
 def write(name,cols,rows):
  with (d/(name+'.csv')).open('w',newline='') as f:
   w=csv.writer(f); w.writerow(['BatchID']+cols.split(',')); w.writerows([[batch]+list(x) for x in rows])
 write('Customers','CustomerID,CustomerName,Email,City,Segment',[(f'C{i:04}',f'Customer {i}',f'c{i}@example.com','London','Premium' if i==1 and b>=2 else 'Standard') for i in (range(1,1001) if b==1 else [1])])
 write('Products','ProductID,ProductName,Category,UnitPrice',[(f'P{i:03}',('Corrected product' if b>=2 and i==1 else f'Product {i}'),'Home',10+i) for i in (range(1,101) if b==1 else [1])])
 write('Stores','StoreID,StoreName,Region',[(f'S{i:02}',f'Store {i}','South East' if i==1 and b>=2 else 'London') for i in (range(1,11) if b==1 else [1])])
 rows=[]
 for i in range(n):
  c,p,s=r.randint(1,1000),r.randint(1,100),r.randint(1,10)
  rows.append((f'{batch}-{i:05}',f'C{c:04}',f'P{p:03}',f'S{s:02}',day,r.randint(1,5),10+p))
 if b==3:
  rows[0]=(*rows[0][:5],-1,rows[0][6]); rows[1]=(rows[1][0],'UNKNOWN',*rows[1][2:]); rows[2]=(*rows[2][:6],-5)
 write('Sales','SalesID,CustomerID,ProductID,StoreID,SalesDate,Quantity,UnitPrice',rows)
