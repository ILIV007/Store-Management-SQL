----خروجی lifo
SELECT 
    s.transaction_id,
    i.name AS item_name,
    w.name AS warehouse,
    s.quantity,
    s.price_per_unit,
    (s.quantity * s.price_per_unit) AS total_cost,
    s.transaction_date,
    c.name AS customer_name,
    s.invoice_id
FROM StockTransactions s
JOIN Items i ON s.item_id = i.item_id
JOIN Warehouses w ON s.warehouse_id = w.warehouse_id
LEFT JOIN Customers c ON s.customer_id = c.customer_id
WHERE s.transaction_type = 'OUT'
ORDER BY s.transaction_date DESC;







---فاکتورهای ثبت‌شده
SELECT 
    i.invoice_id,
    c.name AS customer_name,
    i.invoice_date,
    i.total_amount
FROM Invoices i
JOIN Customers c ON i.customer_id = c.customer_id
ORDER BY i.invoice_date DESC;



---اقلام داخل هر فاکتور
SELECT 
    ii.invoice_id,
    it.name AS item_name,
    ii.quantity,
    ii.price_per_unit,
    (ii.quantity * ii.price_per_unit) AS total_price
FROM InvoiceItems ii
JOIN Items it ON ii.item_id = it.item_id
ORDER BY ii.invoice_id;







---قیمت ها
SELECT * FROM CurrentItemPrices;






---زمان آخرین ورود و خروج هر کالا

SELECT 
    i.item_id,
    i.name AS item_name,
    
    -- آخرین ورود
    (SELECT MAX(transaction_date)
     FROM StockTransactions s1
     WHERE s1.item_id = i.item_id AND s1.transaction_type = 'IN') AS last_in_date,

    -- آخرین خروج
    (SELECT MAX(transaction_date)
     FROM StockTransactions s2
     WHERE s2.item_id = i.item_id AND s2.transaction_type = 'OUT') AS last_out_date

FROM Items i
ORDER BY i.name;





---گزارش گردش کالا (ورود و خروج)
SELECT 
    s.transaction_id,
    i.name AS item_name,
    w.name AS warehouse_name,
    s.transaction_type,
    s.quantity,
    s.price_per_unit,
    s.transaction_date,
    ISNULL(supplier.name, customer.name) AS partner
FROM StockTransactions s
JOIN Items i ON s.item_id = i.item_id
JOIN Warehouses w ON s.warehouse_id = w.warehouse_id
LEFT JOIN Suppliers supplier ON s.supplier_id = supplier.supplier_id
LEFT JOIN Customers customer ON s.customer_id = customer.customer_id
ORDER BY s.transaction_date DESC;



---ورود کالا به تفکیک تامین‌کننده
SELECT 
    sp.name AS supplier_name,
    i.name AS item_name,
    SUM(s.quantity) AS total_quantity,
    AVG(s.price_per_unit) AS avg_price
FROM StockTransactions s
JOIN Items i ON s.item_id = i.item_id
JOIN Suppliers sp ON s.supplier_id = sp.supplier_id
WHERE s.transaction_type = 'IN'
GROUP BY sp.name, i.name
ORDER BY sp.name;


    ---چک کردن کالا
    SELECT * FROM InventoryView WHERE item_id = 1;


    ---خروجی ها
SELECT * FROM StockTransactions WHERE transaction_type = 'OUT' ORDER BY transaction_date DESC;
