
-- فایل کامل SQL پروژه انبارداری با روش قیمت‌گذاری LIFO

-- 1. دسته‌بندی‌ها
CREATE TABLE Categories (
    category_id INT IDENTITY(1,1) PRIMARY KEY,
    name NVARCHAR(100) NOT NULL
);

-- 2. انبارها
CREATE TABLE Warehouses (
    warehouse_id INT IDENTITY(1,1) PRIMARY KEY,
    name NVARCHAR(100) NOT NULL,
    location NVARCHAR(255)
);

-- 3. کالاها
CREATE TABLE Items (
    item_id INT IDENTITY(1,1) PRIMARY KEY,
    name NVARCHAR(100) NOT NULL,
    category_id INT NOT NULL,
    FOREIGN KEY (category_id) REFERENCES Categories(category_id)
);

-- 4. تامین‌کننده‌ها
CREATE TABLE Suppliers (
    supplier_id INT IDENTITY(1,1) PRIMARY KEY,
    name NVARCHAR(100) NOT NULL,
    contact_info NVARCHAR(255)
);

-- 5. مشتری‌ها
CREATE TABLE Customers (
    customer_id INT IDENTITY(1,1) PRIMARY KEY,
    name NVARCHAR(100) NOT NULL,
    contact_info NVARCHAR(255)
);

-- 6. فاکتورها
CREATE TABLE Invoices (
    invoice_id INT IDENTITY(1,1) PRIMARY KEY,
    customer_id INT NOT NULL,
    invoice_date DATETIME DEFAULT GETDATE(),
    total_amount DECIMAL(12,2),
    FOREIGN KEY (customer_id) REFERENCES Customers(customer_id)
);

-- 7. تراکنش ورود و خروج کالا
CREATE TABLE StockTransactions (
    transaction_id INT IDENTITY(1,1) PRIMARY KEY,
    item_id INT NOT NULL,
    warehouse_id INT NOT NULL,
    transaction_type NVARCHAR(3) NOT NULL,
    quantity INT NOT NULL,
    price_per_unit DECIMAL(10,2),
    transaction_date DATETIME DEFAULT GETDATE(),
    supplier_id INT NULL,
    customer_id INT NULL,
    invoice_id INT NULL,
    FOREIGN KEY (item_id) REFERENCES Items(item_id),
    FOREIGN KEY (warehouse_id) REFERENCES Warehouses(warehouse_id),
    FOREIGN KEY (supplier_id) REFERENCES Suppliers(supplier_id),
    FOREIGN KEY (customer_id) REFERENCES Customers(customer_id),
    FOREIGN KEY (invoice_id) REFERENCES Invoices(invoice_id)
);

-- 8. اقلام فاکتور
CREATE TABLE InvoiceItems (
    invoice_item_id INT IDENTITY(1,1) PRIMARY KEY,
    invoice_id INT,
    item_id INT,
    quantity INT,
    price_per_unit DECIMAL(10,2),
    FOREIGN KEY (invoice_id) REFERENCES Invoices(invoice_id),
    FOREIGN KEY (item_id) REFERENCES Items(item_id)
);

-- 9. نمای موجودی
CREATE VIEW InventoryView AS
SELECT 
    item_id,
    warehouse_id,
    SUM(CASE WHEN transaction_type = 'IN' THEN quantity ELSE -quantity END) AS current_quantity
FROM StockTransactions
GROUP BY item_id, warehouse_id;

-- 10. Procedure: محاسبه قیمت با LIFO
CREATE PROCEDURE CalculateLIFOPrice
    @ItemId INT,
    @Qty INT,
    @TotalCost DECIMAL(18,2) OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Remaining INT = @Qty;
    DECLARE @Cost DECIMAL(18,2) = 0;
    DECLARE @CurrentQty INT;
    DECLARE @PricePerUnit DECIMAL(18,2);
    DECLARE @TransactionId INT;

    DECLARE trx_cursor CURSOR FOR
    SELECT transaction_id, quantity, price_per_unit
    FROM StockTransactions
    WHERE item_id = @ItemId AND transaction_type = 'IN'
    ORDER BY transaction_date DESC;

    OPEN trx_cursor;

    FETCH NEXT FROM trx_cursor INTO @TransactionId, @CurrentQty, @PricePerUnit;

    WHILE @@FETCH_STATUS = 0 AND @Remaining > 0
    BEGIN
        IF @CurrentQty >= @Remaining
        BEGIN
            SET @Cost = @Cost + (@Remaining * @PricePerUnit);
            SET @Remaining = 0;
        END
        ELSE
        BEGIN
            SET @Cost = @Cost + (@CurrentQty * @PricePerUnit);
            SET @Remaining = @Remaining - @CurrentQty;
        END

        FETCH NEXT FROM trx_cursor INTO @TransactionId, @CurrentQty, @PricePerUnit;
    END

    CLOSE trx_cursor;
    DEALLOCATE trx_cursor;

    SET @TotalCost = @Cost;
END;

-- 11. Procedure: خروج کالا و ایجاد فاکتور
CREATE PROCEDURE ProcessItemSale_LIFO
    @ItemId INT,
    @WarehouseId INT,
    @CustomerId INT,
    @Quantity INT
AS
BEGIN
    DECLARE @TotalCost DECIMAL(18,2);
    DECLARE @PricePerUnit DECIMAL(10,2);

    EXEC CalculateLIFOPrice @ItemId, @Quantity, @TotalCost OUTPUT;

    IF @TotalCost IS NULL OR @TotalCost = 0
    BEGIN
        RAISERROR(N'مقدار کافی از کالا برای فروش وجود ندارد یا ورودی اشتباه است.', 16, 1);
        RETURN;
    END

    SET @PricePerUnit = @TotalCost / NULLIF(@Quantity, 0);

    INSERT INTO Invoices (customer_id, invoice_date, total_amount)
    VALUES (@CustomerId, GETDATE(), @TotalCost);

    DECLARE @InvoiceId INT = SCOPE_IDENTITY();

    INSERT INTO StockTransactions (
        item_id, warehouse_id, transaction_type,
        quantity, price_per_unit, transaction_date,
        customer_id, invoice_id
    )
    VALUES (
        @ItemId, @WarehouseId, 'OUT',
        @Quantity, @PricePerUnit, GETDATE(),
        @CustomerId, @InvoiceId
    );

    INSERT INTO InvoiceItems (invoice_id, item_id, quantity, price_per_unit)
    VALUES (@InvoiceId, @ItemId, @Quantity, @PricePerUnit);
END;
