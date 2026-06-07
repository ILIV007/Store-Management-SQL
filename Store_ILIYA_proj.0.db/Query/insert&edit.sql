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
















SELECT transaction_id, item_id, quantity
FROM StockTransactions
WHERE transaction_type = 'OUT' AND price_per_unit IS NULL;















DECLARE @ItemId INT, @Qty INT, @TotalCost DECIMAL(12,2), @UnitPrice DECIMAL(10,2), @TransactionId INT;

DECLARE fix_cursor CURSOR FOR
    SELECT transaction_id, item_id, quantity
    FROM StockTransactions
    WHERE transaction_type = 'OUT' AND price_per_unit IS NULL;

OPEN fix_cursor;

FETCH NEXT FROM fix_cursor INTO @TransactionId, @ItemId, @Qty;

WHILE @@FETCH_STATUS = 0
BEGIN
    -- اجرای تابع LIFO برای این کالا و تعداد
    EXEC CalculateLIFOPrice @ItemId = @ItemId, @Qty = @Qty, @TotalCost = @TotalCost OUTPUT;

    -- محاسبه قیمت واحد
    SET @UnitPrice = @TotalCost / @Qty;

    -- بروزرسانی تراکنش
    UPDATE StockTransactions
    SET price_per_unit = @UnitPrice
    WHERE transaction_id = @TransactionId;

    FETCH NEXT FROM fix_cursor INTO @TransactionId, @ItemId, @Qty;
END;

CLOSE fix_cursor;
DEALLOCATE fix_cursor;














SELECT * 
FROM StockTransactions
WHERE transaction_type = 'OUT' AND price_per_unit IS NULL;












INSERT INTO Items (name, category_id) VALUES
(N'روغن نباتی 1 لیتری', 1),
(N'شکر 1 کیلویی', 1),
(N'برنج هندی 10 کیلویی', 1),
(N'یخچال فریزر سامسونگ', 2),
(N'تلویزیون LED 55 اینچ', 2),
(N'ماشین لباسشویی ال‌جی', 2),
(N'کاغذ A4 بسته 500 عددی', 3),
(N'پرینتر HP 107a', 3),
(N'ماوس بی‌سیم Logitech', 3),
(N'هدفون بلوتوثی JBL', 4),
(N'کیبورد مکانیکی XP', 4),
(N'مایع دستشویی 2 لیتری', 5),
(N'شامپو کلیر مردانه', 5),
(N'پودر لباسشویی 10 کیلویی', 5),
(N'محافظ برق سه‌خانه', 4);








INSERT INTO ItemPrices (item_id, price) VALUES
(1, 82.0),     -- روغن نباتی
(2, 40.0),     -- شکر
(3, 135.0),    -- برنج
(4, 14500000), -- یخچال فریزر
(5, 17200000), -- تلویزیون
(6, 19800000), -- لباسشویی
(7, 55.0),     -- کاغذ A4
(8, 2400.0),   -- پرینتر
(9, 370.0),    -- ماوس
(10, 850.0),   -- هدفون JBL
(11, 610.0),   -- کیبورد XP
(12, 20.0),    -- مایع دستشویی
(13, 39.0),    -- شامپو کلیر
(14, 112.0),   -- پودر لباسشویی
(15, 980.0);   -- محافظ برق






-- افزایش قیمت همه کالاها به صورت تصادفی بین 3 تا 10 درصد
INSERT INTO ItemPrices (item_id, price, effective_date)
SELECT 
    item_id,
    CAST(price * (1 + (RAND(CHECKSUM(NEWID())) * 0.07 + 0.03)) AS DECIMAL(10,2)),  -- افزایش بین 3% تا 10%
    GETDATE()
FROM (
    SELECT item_id, MAX(price) AS price
    FROM ItemPrices
    GROUP BY item_id
) AS latest_prices;









CREATE OR ALTER VIEW LastPurchasePrice AS
SELECT st.item_id, st.price_per_unit AS last_price
FROM StockTransactions st
JOIN (
    SELECT item_id, MAX(transaction_date) AS max_date
    FROM StockTransactions
    WHERE transaction_type = 'IN'
    GROUP BY item_id
) latest
ON st.item_id = latest.item_id AND st.transaction_date = latest.max_date
WHERE st.transaction_type = 'IN';











DECLARE @ItemId INT = 1;            -- شناسه کالا (مثلاً 1 برای روغن نباتی)
DECLARE @WarehouseId INT = 1;       -- شناسه انبار
DECLARE @Qty INT = 10;              -- تعداد خروجی
DECLARE @CustomerId INT = 2;        -- شناسه مشتری
DECLARE @InvoiceId INT = 1;         -- شناسه فاکتور
DECLARE @last_price DECIMAL(10,2);  -- قیمت آخرین خرید

-- گرفتن آخرین قیمت خرید برای این کالا
SELECT @last_price = last_price
FROM LastPurchasePrice
WHERE item_id = @ItemId;

-- ثبت تراکنش خروجی
INSERT INTO StockTransactions (
    item_id, warehouse_id, transaction_type, quantity, price_per_unit,
    transaction_date, customer_id, invoice_id
)
VALUES (
    @ItemId, @WarehouseId, 'OUT', @Qty, @last_price,
    GETDATE(), @CustomerId, @InvoiceId
);











-- دریافت قیمت آخرین خرید
DECLARE @last_price DECIMAL(10,2);

SELECT @last_price = last_price
FROM LastPurchasePrice
WHERE item_id = @ItemId;

-- ثبت خروج کالا
INSERT INTO StockTransactions (
    item_id, warehouse_id, transaction_type, quantity, price_per_unit,
    transaction_date, customer_id, invoice_id
)
VALUES (
    @ItemId, @WarehouseId, 'OUT', @Qty, @last_price,
    GETDATE(), @CustomerId, @InvoiceId
);






ALTER TABLE StockTransactions
ADD CONSTRAINT chk_transaction_type CHECK (transaction_type IN ('IN', 'OUT'));




CREATE VIEW InventoryView AS
SELECT
    s.item_id,
    i.name AS item_name,
    s.warehouse_id,
    w.name AS warehouse_name,
    SUM(CASE WHEN s.transaction_type = 'IN' THEN s.quantity
             WHEN s.transaction_type = 'OUT' THEN -s.quantity
             ELSE 0 END) AS current_stock
FROM StockTransactions s
JOIN Items i ON i.item_id = s.item_id
JOIN Warehouses w ON w.warehouse_id = s.warehouse_id
GROUP BY s.item_id, i.name, s.warehouse_id, w.name
HAVING SUM(CASE WHEN s.transaction_type = 'IN' THEN s.quantity
                WHEN s.transaction_type = 'OUT' THEN -s.quantity
                ELSE 0 END) > 0;






                CREATE PROCEDURE ProcessItemOutLIFO
    @ItemId INT,
    @WarehouseId INT,
    @CustomerId INT,
    @Quantity INT,
    @InvoiceId INT
AS
BEGIN
    DECLARE @RemainingQty INT = @Quantity;
    DECLARE @TransactionId INT;
    DECLARE @UnitPrice DECIMAL(10,2);
    DECLARE @BatchQty INT;
    DECLARE @BatchId INT;

    -- انتخاب ورودی‌های موجود با LIFO (آخرین ورودی‌ها اول)
    DECLARE cursor_LIFO CURSOR FOR
    SELECT transaction_id, quantity, price_per_unit
    FROM StockTransactions
    WHERE item_id = @ItemId AND warehouse_id = @WarehouseId AND transaction_type = 'IN'
    ORDER BY transaction_date DESC, transaction_id DESC;

    OPEN cursor_LIFO;
    FETCH NEXT FROM cursor_LIFO INTO @TransactionId, @BatchQty, @UnitPrice;

    WHILE @@FETCH_STATUS = 0 AND @RemainingQty > 0
    BEGIN
        DECLARE @UseQty INT = CASE WHEN @RemainingQty >= @BatchQty THEN @BatchQty ELSE @RemainingQty END;

        -- ثبت خروج
        INSERT INTO StockTransactions (item_id, warehouse_id, transaction_type, quantity, price_per_unit, transaction_date, customer_id, invoice_id)
        VALUES (@ItemId, @WarehouseId, 'OUT', @UseQty, @UnitPrice, GETDATE(), @CustomerId, @InvoiceId);

        SET @RemainingQty = @RemainingQty - @UseQty;

        FETCH NEXT FROM cursor_LIFO INTO @TransactionId, @BatchQty, @UnitPrice;
    END

    CLOSE cursor_LIFO;
    DEALLOCATE cursor_LIFO;

    IF @RemainingQty > 0
    BEGIN
        RAISERROR('Not enough stock to process this request.', 16, 1);
        ROLLBACK TRANSACTION;
    END
END;




















CREATE TRIGGER trg_UpdateInvoicePrice
ON InvoiceItems
AFTER INSERT
AS
BEGIN
    UPDATE ii
    SET ii.price_per_unit = (
        SELECT TOP 1 st.price_per_unit
        FROM StockTransactions st
        WHERE st.invoice_id = ii.invoice_id AND st.item_id = ii.item_id AND st.transaction_type = 'OUT'
        ORDER BY st.transaction_date DESC, st.transaction_id DESC
    )
    FROM InvoiceItems ii
    JOIN inserted ins ON ins.invoice_item_id = ii.invoice_item_id;
END;



















-- فرض: کالا با item_id = 1، انبار با warehouse_id = 1، تأمین‌کننده با supplier_id = 1
INSERT INTO StockTransactions (item_id, warehouse_id, transaction_type, quantity, price_per_unit, transaction_date, supplier_id)
VALUES 
(1, 1, 'IN', 100, 10.00, '2025-06-20', 1),  -- قدیمی‌تر
(1, 1, 'IN', 50, 12.00, '2025-06-25', 1);   -- جدیدتر






-- فرض: مشتری با customer_id = 1
INSERT INTO Invoices (customer_id, invoice_date, total_amount)
VALUES (1, GETDATE(), 0);

-- گرفتن ID آخرین فاکتور ایجاد شده
DECLARE @InvoiceId INT = SCOPE_IDENTITY();

-- وارد کردن ردیف فاکتور (بدون قیمت هنوز)
INSERT INTO InvoiceItems (invoice_id, item_id, quantity, price_per_unit)
VALUES (@InvoiceId, 1, 120, NULL);











-- اجرای SP برای خروج 120 عدد کالا با LIFO از انبار 1
EXEC ProcessItemOutLIFO
    @ItemId = 1,
    @WarehouseId = 1,
    @CustomerId = 1,
    @Quantity = 120,
    @InvoiceId = @InvoiceId;







    DECLARE @InvoiceId INT;

-- ایجاد فاکتور فروش
INSERT INTO Invoices (customer_id, invoice_date, total_amount)
VALUES (1, GETDATE(), 0);

-- گرفتن شماره فاکتور
SET @InvoiceId = SCOPE_IDENTITY();

-- افزودن ردیف فاکتور
INSERT INTO InvoiceItems (invoice_id, item_id, quantity, price_per_unit)
VALUES (@InvoiceId, 1, 120, NULL);

-- اجرای خروج کالا با LIFO
EXEC ProcessItemOutLIFO
    @ItemId = 1,
    @WarehouseId = 1,
    @CustomerId = 1,
    @Quantity = 120,
    @InvoiceId = @InvoiceId;


    ---چک کردن کالا
    SELECT * FROM InventoryView WHERE item_id = 1;


    SELECT *
FROM StockTransactions
WHERE item_id = 1 AND warehouse_id = 1
ORDER BY transaction_date;





EXEC CalculateLIFOPrice @ItemId, @Qty, @TotalCost OUTPUT;















-- دسته‌بندی‌ها (Categories)
INSERT INTO dbo.Categories (name) VALUES
('مواد غذایی'), ('لوازم خانگی'), ('الکترونیک');

-- انبارها (Warehouses)
INSERT INTO dbo.Warehouses (name, location) VALUES
('انبار مرکزی', 'تهران'), ('انبار شمال', 'تهران');

-- تامین‌کنندگان (Suppliers)
INSERT INTO dbo.Suppliers (name, contact_info) VALUES
('شرکت تامین‌کننده A', '09123456789'), ('شرکت تامین‌کننده B', '09351234567');

-- کالاها (Items)
INSERT INTO dbo.Items (name, category_id) VALUES
('شکر', 1), ('یخچال', 2), ('تلویزیون', 3);

-- مشتریان (Customers)
INSERT INTO dbo.Customers (name, contact_info) VALUES
('علی رضایی', 'ali@example.com'), ('مینا احمدی', 'mina@example.com');

-- ورود کالا (StockTransactions - IN)
INSERT INTO dbo.StockTransactions (item_id, warehouse_id, transaction_type, quantity, price_per_unit, transaction_date, supplier_id) VALUES
(1, 1, 'IN', 100, 5000, GETDATE(), 1),  -- 100 کیلو شکر با قیمت 5000 تومان
(2, 1, 'IN', 10, 15000000, GETDATE(), 2), -- 10 عدد یخچال با قیمت 15 میلیون تومان
(3, 2, 'IN', 5, 8000000, GETDATE(), 1);   -- 5 عدد تلویزیون در انبار شمال

-- خروج کالا (StockTransactions - OUT) — فرضی، ممکن بعداً ایجاد کنیم
-- برای شروع مقدار موجودی داریم و می‌تونیم عملیات خروج رو تست کنیم
