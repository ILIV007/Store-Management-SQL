
--- فاکتور

SELECT * FROM Invoices;
SELECT * FROM InvoiceItems;






---گزارش گردش کالا کامل (ورود و خروج)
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






---قیمت ها
SELECT * FROM CurrentItemPrices;






--- خروج یک کالا
EXEC dbo.ProcessItemOutLIFO
    @ItemId = 1,
    @WarehouseId = 2,
    @CustomerId = 5,
    @Quantity = 3,
    @InvoiceId = 8







-- ورود کالا (StockTransactions - IN)
INSERT INTO dbo.StockTransactions (item_id, warehouse_id, transaction_type, quantity, price_per_unit, transaction_date, supplier_id) VALUES
(1, 1, 'IN', 100, 5000, GETDATE(), 1),  -- 100 کیلو شکر با قیمت 5000 تومان
(2, 1, 'IN', 10, 15000000, GETDATE(), 2), -- 10 عدد یخچال با قیمت 15 میلیون تومان
(3, 2, 'IN', 5, 8000000, GETDATE(), 1);   -- 5 عدد تلویزیون در انبار شمال







--- جایجایی ها
DECLARE @ItemId INT = 1;
SELECT * FROM StockTransactions WHERE item_id = @ItemId;






---همه کالا ها
WITH LatestPricePerItemWarehouse AS (
    SELECT 
        st.item_id,
        st.warehouse_id,
        st.price_per_unit,
        st.transaction_date,
        ROW_NUMBER() OVER (PARTITION BY st.item_id, st.warehouse_id ORDER BY st.transaction_date DESC) AS rn
    FROM dbo.StockTransactions st
    WHERE st.transaction_type = 'IN' AND st.price_per_unit IS NOT NULL
)
SELECT
    w.warehouse_id,
    w.name AS warehouse_name,
    i.item_id,
    i.name AS item_name,
    ISNULL(SUM(CASE WHEN st.transaction_type = 'IN' THEN st.quantity ELSE 0 END), 0) -
    ISNULL(SUM(CASE WHEN st.transaction_type = 'OUT' THEN st.quantity ELSE 0 END), 0) AS current_stock,
    lp.price_per_unit AS last_price,
    lp.transaction_date AS last_price_date
FROM
    dbo.Warehouses w
    CROSS JOIN dbo.Items i
    LEFT JOIN dbo.StockTransactions st
        ON st.warehouse_id = w.warehouse_id
        AND st.item_id = i.item_id
LEFT JOIN LatestPricePerItemWarehouse lp
    ON lp.item_id = i.item_id
    AND lp.warehouse_id = w.warehouse_id
    AND lp.rn = 1
GROUP BY
    w.warehouse_id,
    w.name,
    i.item_id,
    i.name,
    lp.price_per_unit,
    lp.transaction_date
HAVING
    ISNULL(SUM(CASE WHEN st.transaction_type = 'IN' THEN st.quantity ELSE 0 END), 0) -
    ISNULL(SUM(CASE WHEN st.transaction_type = 'OUT' THEN st.quantity ELSE 0 END), 0) > 0
ORDER BY
    w.name,
    i.name;






---فاکتور


DECLARE @InvoiceId INT = 7;

SELECT 
    i.invoice_id AS [شماره فاکتور],
    c.name AS [نام مشتری],
    i.invoice_date AS [تاریخ فاکتور],
    i.total_amount AS [جمع کل]
FROM Invoices i
JOIN Customers c ON i.customer_id = c.customer_id
WHERE i.invoice_id = @InvoiceId;

-- جزئیات کالاها
SELECT 
    it.name AS [نام کالا],          
    ii.quantity AS [تعداد],
    ii.price_per_unit AS [قیمت واحد],
    ii.quantity * ii.price_per_unit AS [جمع کل]
FROM InvoiceItems ii
JOIN Items it ON ii.item_id = it.item_id
WHERE ii.invoice_id = @InvoiceId;
