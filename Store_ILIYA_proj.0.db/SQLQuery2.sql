DROP PROCEDURE IF EXISTS ProcessItemSale_LIFO;
GO

CREATE PROCEDURE ProcessItemSale_LIFO
    @ItemId INT,
    @WarehouseId INT,
    @CustomerId INT,
    @Quantity INT
AS
BEGIN
    DECLARE @TotalCost DECIMAL(18,2);
    DECLARE @PricePerUnit DECIMAL(10,2);

    -- 1. محاسبه قیمت کل با LIFO
    EXEC CalculateLIFOPrice @ItemId, @Quantity, @TotalCost OUTPUT;

    IF @TotalCost IS NULL OR @TotalCost = 0
    BEGIN
        RAISERROR(N'مقدار کافی از کالا برای فروش وجود ندارد یا ورودی اشتباه است.', 16, 1);
        RETURN;
    END

    SET @PricePerUnit = @TotalCost / NULLIF(@Quantity, 0);

    -- 2. ایجاد فاکتور
    INSERT INTO Invoices (customer_id, invoice_date, total_amount)
    VALUES (@CustomerId, GETDATE(), @TotalCost);

    DECLARE @InvoiceId INT = SCOPE_IDENTITY();

    -- 3. ثبت تراکنش OUT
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

    -- 4. درج در InvoiceItems
    INSERT INTO InvoiceItems (invoice_id, item_id, quantity, price_per_unit)
    VALUES (@InvoiceId, @ItemId, @Quantity, @PricePerUnit);

    PRINT N'خروج کالا با موفقیت ثبت شد.';
END
GO









EXEC ProcessItemSale_LIFO @ItemId = 1, @WarehouseId = 1, @CustomerId = 1, @Quantity = 150;















SELECT 
    I.name AS ItemName,
    W.name AS WarehouseName,
    V.current_quantity
FROM InventoryView V
JOIN Items I ON V.item_id = I.item_id
JOIN Warehouses W ON V.warehouse_id = W.warehouse_id;















BACKUP DATABASE [Store_ILIYA_Iravani_proj]
TO DISK = 'C:\C.E\SQL'
WITH INIT, NAME = 'Warehouse DB LIFO Backup';













CREATE TABLE Users (
    user_id INT IDENTITY(1,1) PRIMARY KEY,
    username NVARCHAR(100) UNIQUE NOT NULL,
    password_hash NVARCHAR(255) NOT NULL,
    role NVARCHAR(50) CHECK (role IN ('Admin', 'WarehouseManager', 'User')),
    created_at DATETIME DEFAULT GETDATE()
);

CREATE TABLE ItemPrices (
    price_id INT IDENTITY(1,1) PRIMARY KEY,
    item_id INT NOT NULL,
    price DECIMAL(10,2) NOT NULL,
    effective_date DATETIME NOT NULL DEFAULT GETDATE(),
    FOREIGN KEY (item_id) REFERENCES Items(item_id)
);

CREATE TABLE Logs (
    log_id INT IDENTITY(1,1) PRIMARY KEY,
    user_id INT, -- از جدول Users
    action NVARCHAR(50) NOT NULL, -- مثل INSERT, UPDATE, DELETE, LOGIN, SALE, ...
    table_name NVARCHAR(100) NOT NULL,
    record_id INT NULL, -- شناسه رکورد موردنظر
    log_message NVARCHAR(500),
    log_time DATETIME DEFAULT GETDATE(),
    FOREIGN KEY (user_id) REFERENCES Users(user_id)
);





































-- مقداردهی دسته‌بندی‌ها
INSERT INTO Categories (name) VALUES
(N'مواد غذایی'),
(N'لوازم خانگی'),
(N'لوازم اداری'),
(N'لوازم الکترونیکی'),
(N'مواد بهداشتی');

-- مقداردهی انبارها
INSERT INTO Warehouses (name, location) VALUES
(N'انبار مرکزی', N'تهران - آزادی'),
(N'انبار غربی', N'کرج - گلشهر'),
(N'انبار جنوبی', N'اهواز - خرمشهر'),
(N'انبار شمالی', N'رشت - گلسار');

-- مقداردهی کالاها
INSERT INTO Items (name, category_id) VALUES
(N'روغن نباتی 1 لیتری', 1),
(N'شکر 1 کیلویی', 1),
(N'برنج پاکستانی 10 کیلویی', 1),
(N'یخچال فریزر سامسونگ', 2),
(N'تلویزیون LED 55 اینچ', 2),
(N'کاغذ A4 بسته 500 عددی', 3),
(N'پرینتر HP 107a', 3),
(N'هدفون بلوتوثی', 4),
(N'مایع دستشویی', 5),
(N'شامپو سر 750 میل', 5);

-- مقداردهی تأمین‌کننده‌ها
INSERT INTO Suppliers (name, contact_info) VALUES
(N'شرکت پخش آوا', N'021-22223333'),
(N'بازرگانی شرق', N'اهواز، بلوار دانشگاه'),
(N'واردات سام کالا', N'021-88990011'),
(N'تأمین‌گستر پارس', N'تهران - جردن');

-- مقداردهی مشتری‌ها
INSERT INTO Customers (name, contact_info) VALUES
(N'سوپرمارکت هما', N'09121234567'),
(N'جاما', N'09128889999'),
(N'هایپر مارکت باما', N'021-33445566'),
(N'  هایپر مارکت کوروش', N'013-44556677');

-- مقداردهی اولیه موجودی کالا در انبار (ورود کالاها)
INSERT INTO StockTransactions (item_id, warehouse_id, transaction_type, quantity, price_per_unit, transaction_date, supplier_id)
VALUES
(1, 1, 'IN', 200, 80.0, '2025-06-20', 1),
(1, 1, 'IN', 300, 82.0, '2025-06-23', 1),
(2, 2, 'IN', 400, 40.0, '2025-06-21', 2),
(3, 2, 'IN', 250, 110.0, '2025-06-22', 2),
(4, 1, 'IN', 20, 14500000.0, '2025-06-19', 3),
(5, 1, 'IN', 30, 17000000.0, '2025-06-23', 3),
(6, 3, 'IN', 500, 55.0, '2025-06-20', 4),
(7, 3, 'IN', 100, 2400.0, '2025-06-21', 4),
(8, 1, 'IN', 80, 850.0, '2025-06-24', 2),
(9, 4, 'IN', 600, 20.0, '2025-06-20', 1),
(10, 4, 'IN', 500, 22.0, '2025-06-25', 1);




INSERT INTO Users (username, password_hash, role) VALUES
('Aili', '123', 'Admin'),
('mohamad', 'pass123', 'WarehouseManager'),
('مشتری ثابت1', 'test123', 'User');


INSERT INTO Logs (user_id, action, table_name, record_id, log_message) VALUES
(1, 'LOGIN', 'Users', NULL, N'ورود موفق مدیر سیستم'),
(2, 'INSERT', 'StockTransactions', 5, N'ورود 200 عدد روغن نباتی'),
(3, 'INSERT', 'Invoices', 2, N'ثبت فاکتور فروش برای مشتری کوروش');

























-- مشتری 1
DECLARE @InvoiceId1 INT;
DECLARE @cost1 DECIMAL(12,2);

INSERT INTO Invoices (customer_id, invoice_date, total_amount)
VALUES (1, GETDATE(), 0);
SET @InvoiceId1 = SCOPE_IDENTITY();

EXEC CalculateLIFOPrice @ItemId = 1, @Qty = 50, @TotalCost = @cost1 OUTPUT;

INSERT INTO InvoiceItems (invoice_id, item_id, quantity, price_per_unit)
VALUES (@InvoiceId1, 1, 50, @cost1 / 50);

INSERT INTO StockTransactions (item_id, warehouse_id, transaction_type, quantity, price_per_unit, transaction_date, customer_id, invoice_id)
VALUES (1, 1, 'OUT', 50, @cost1 / 50, GETDATE(), 1, @InvoiceId1);

UPDATE Invoices SET total_amount = @cost1 WHERE invoice_id = @InvoiceId1;

------------------------------------------------------------

-- مشتری 2
DECLARE @InvoiceId2 INT;
DECLARE @cost2 DECIMAL(12,2);

INSERT INTO Invoices (customer_id, invoice_date, total_amount)
VALUES (2, GETDATE(), 0);
SET @InvoiceId2 = SCOPE_IDENTITY();

EXEC CalculateLIFOPrice @ItemId = 2, @Qty = 30, @TotalCost = @cost2 OUTPUT;

INSERT INTO InvoiceItems (invoice_id, item_id, quantity, price_per_unit)
VALUES (@InvoiceId2, 2, 30, @cost2 / 30);

INSERT INTO StockTransactions (item_id, warehouse_id, transaction_type, quantity, price_per_unit, transaction_date, customer_id, invoice_id)
VALUES (2, 2, 'OUT', 30, @cost2 / 30, GETDATE(), 2, @InvoiceId2);

UPDATE Invoices SET total_amount = @cost2 WHERE invoice_id = @InvoiceId2;



