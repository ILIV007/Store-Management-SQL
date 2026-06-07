DECLARE @Result DECIMAL(18,2);
EXEC CalculateLIFOPrice @ItemId = 1, @Qty = 150, @TotalCost = @Result OUTPUT;
SELECT @Result AS LIFO_Total_Price;

-- دسته‌بندی کالاها
CREATE TABLE Categories (
    category_id INT IDENTITY(1,1) PRIMARY KEY,
    name NVARCHAR(100) NOT NULL
);

-- انبارها
CREATE TABLE Warehouses (
    warehouse_id INT IDENTITY(1,1) PRIMARY KEY,
    name NVARCHAR(100) NOT NULL,
    location NVARCHAR(255)
);

-- کالاها
CREATE TABLE Items (
    item_id INT IDENTITY(1,1) PRIMARY KEY,
    name NVARCHAR(100) NOT NULL,
    category_id INT FOREIGN KEY REFERENCES Categories(category_id)
);

-- تامین‌کننده‌ها
CREATE TABLE Suppliers (
    supplier_id INT IDENTITY(1,1) PRIMARY KEY,
    name NVARCHAR(100) NOT NULL,
    contact_info NVARCHAR(255)
);

-- مشتری‌ها
CREATE TABLE Customers (
    customer_id INT IDENTITY(1,1) PRIMARY KEY,
    name NVARCHAR(100) NOT NULL,
    contact_info NVARCHAR(255)
);

-- فاکتورها
CREATE TABLE Invoices (
    invoice_id INT IDENTITY(1,1) PRIMARY KEY,
    customer_id INT FOREIGN KEY REFERENCES Customers(customer_id),
    invoice_date DATETIME DEFAULT GETDATE(),
    total_amount DECIMAL(12,2)
);

-- تراکنش‌های ورود و خروج کالا
CREATE TABLE StockTransactions (
    transaction_id INT IDENTITY(1,1) PRIMARY KEY,
    item_id INT FOREIGN KEY REFERENCES Items(item_id),
    warehouse_id INT FOREIGN KEY REFERENCES Warehouses(warehouse_id),
    transaction_type NVARCHAR(3) NOT NULL, -- 'IN' یا 'OUT'
    quantity INT NOT NULL,
    price_per_unit DECIMAL(10,2),
    transaction_date DATETIME DEFAULT GETDATE(),
    supplier_id INT FOREIGN KEY REFERENCES Suppliers(supplier_id),
    customer_id INT FOREIGN KEY REFERENCES Customers(customer_id),
    invoice_id INT FOREIGN KEY REFERENCES Invoices(invoice_id)
);

-- اقلام داخل فاکتور
CREATE TABLE InvoiceItems (
    invoice_item_id INT IDENTITY(1,1) PRIMARY KEY,
    invoice_id INT FOREIGN KEY REFERENCES Invoices(invoice_id),
    item_id INT FOREIGN KEY REFERENCES Items(item_id),
    quantity INT,
    price_per_unit DECIMAL(10,2)
);

-- دستور ساخت VIEW را باید جداگانه اجرا کنید
GO
CREATE VIEW InventoryView AS
SELECT 
    item_id,
    warehouse_id,
    SUM(CASE WHEN transaction_type = 'IN' THEN quantity ELSE -quantity END) AS current_quantity
FROM StockTransactions
GROUP BY item_id, warehouse_id;




















CREATE TABLE ItemPriceHistory (
    price_id INT IDENTITY PRIMARY KEY,
    item_id INT,
    price DECIMAL(10,2),
    effective_date DATETIME DEFAULT GETDATE(),
    FOREIGN KEY (item_id) REFERENCES Items(item_id)
);


CREATE PROCEDURE GetCustomerInvoices
    @CustomerId INT,
    @FromDate DATETIME,
    @ToDate DATETIME
AS
BEGIN
    SELECT * FROM Invoices
    WHERE customer_id = @CustomerId
      AND invoice_date BETWEEN @FromDate AND @ToDate
END;


CREATE TRIGGER trg_LogStockTransaction
ON StockTransactions
AFTER INSERT
AS
BEGIN
    INSERT INTO Logs (user_id, action, table_name, record_id, log_message)
    SELECT 
        1,  -- فرضی: کاربر جاری
        'INSERT',
        'StockTransactions',
        i.transaction_id,
        CONCAT('ورود/خروج کالا با شناسه ', i.item_id)
    FROM INSERTED i;
END;















DROP TABLE IF EXISTS ItemPriceHistory;
