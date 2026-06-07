
# 📦 Store Management & LIFO Inventory System

[![SQL Server](https://img.shields.io/badge/SQL%20Server-2022-CC2927?style=for-the-badge&logo=microsoftsqlserver&logoColor=white)](https://www.microsoft.com/en-us/sql-server)
[![T-SQL](https://img.shields.io/badge/Language-T--SQL-blue?style=for-the-badge)]()
[![License](https://img.shields.io/badge/License-MIT-green?style=for-the-badge)]()

A robust, normalized relational database system designed for comprehensive store, inventory, and sales management. Built for **Microsoft SQL Server**, this project features advanced **LIFO (Last-In, First-Out)** inventory valuation, automated transaction processing, and real-time stock tracking.

---

## ✨ Key Features

- **Normalized Schema:** Fully normalized database design with strict Foreign Key constraints to ensure data integrity.
- **Advanced LIFO Valuation:** Custom Stored Procedures that accurately calculate the cost of goods sold (COGS) and process inventory deductions using the LIFO method, handling partial batch deductions seamlessly.
- **Real-time Inventory Views:** Pre-built views to instantly query current stock levels, latest purchase prices, and active item pricing.
- **Automated Defaults:** Automatic timestamping (`GETDATE()`) for invoices, price updates, and stock transactions.
- **Data Integrity:** Check constraints (e.g., enforcing `transaction_type` to be strictly 'IN' or 'OUT') and comprehensive error handling with `TRY...CATCH` blocks in stored procedures.
- **Performance Optimized:** Query Store enabled and optimized index configurations for high-performance querying.

---

## 🗄️ Database Schema

### Master Data Tables
| Table Name | Description |
| :--- | :--- |
| `Categories` | Product categorization. |
| `Warehouses` | Storage locations and facility details. |
| `Items` | Core product catalog linked to categories. |
| `Suppliers` | Vendor information and contact details. |
| `Customers` | Client information and contact details. |
| `ItemPrices` | Historical and current pricing with effective dates. |

### Transactional Tables
| Table Name | Description |
| :--- | :--- |
| `Invoices` | Header-level sales records linked to customers. |
| `InvoiceItems` | Line-level details of items sold within an invoice. |
| `StockTransactions` | The core ledger for all inventory movements ('IN' for purchases, 'OUT' for sales), tracking quantity, unit price, and associated entities. |

---

## ⚙️ Views & Business Logic

### 📊 Views
- **`InventoryView`**: Aggregates `StockTransactions` to show the real-time, calculated current stock level per item, per warehouse (`SUM(IN) - SUM(OUT)`).
- **`CurrentItemPrices`**: Retrieves the most recent active price for each item based on `effective_date`.
- **`LastPurchasePrice`**: Fetches the unit price of the most recent 'IN' transaction for any given item.
- **`View_1`**: A comprehensive reporting view joining transactions with items, categories, warehouses, customers, and suppliers.

### ⚙️ Stored Procedures
- **`CalculateLIFOPrice`**: Calculates the total cost of a requested quantity of an item using LIFO logic by traversing recent 'IN' transactions via a cursor.
- **`ProcessItemOutLIFO`**: The core inventory engine. Deducts stock by creating multiple 'OUT' transactions against the most recent 'IN' batches. Includes robust stock-level validation and transaction rollbacks if inventory is insufficient.
- **`ProcessItemSale_LIFO`**: An orchestrator procedure that executes a full sale cycle: calculates LIFO cost, generates an `Invoice`, records the `StockTransactions` (OUT), and populates `InvoiceItems`.
- **`GetCustomerInvoices`**: Retrieves a filtered list of invoices for a specific customer within a given date range.

---

## 🚀 Installation & Setup

### Prerequisites
- Microsoft SQL Server 2022 (Compatibility Level 160) or later.
- SQL Server Management Studio (SSMS) or Azure Data Studio.

### Deployment Steps
1. Open **SQL Server Management Studio (SSMS)** and connect to your database engine.
. Open a **New Query** window.
3. Copy the entire contents of the `Store_ILIYA_Iravani_proj_v4.sql` file.
4. Execute the script (`F5` or `Execute`). 
   > *Note: The script will automatically create the database `Store_ILIYA_Iravani_proj`, configure compatibility levels, enable Query Store, create all tables, constraints, views, and stored procedures.*
5. Refresh your Object Explorer to see the newly created database and its objects.

---

## 💡 Usage Examples

### 1. Process a Complete Sale (LIFO)
This single procedure handles cost calculation, invoice creation, and inventory deduction.

```sql
EXEC [dbo].[ProcessItemSale_LIFO] 
    @ItemId = 1, 
    @WarehouseId = 1, 
    @CustomerId = 5, 
    @Quantity = 15;
```

### 2. Check Current Inventory Levels
Query the pre-built view to see stock across all warehouses.

```sql
SELECT item_name, warehouse_name, current_stock
FROM [dbo].[InventoryView]
ORDER BY item_name;
```

### 3. Get Latest Purchase Price for an Item
```sql
SELECT item_id, last_price 
FROM [dbo].[LastPurchasePrice] 
WHERE item_id = 1;
```

### 4. Retrieve Customer Invoice History
```sql
EXEC [dbo].[GetCustomerInvoices] 
    @CustomerId = 5, 
    @FromDate = '2023-01-01', 
    @ToDate = '2024-12-31';
```

---

## 🛡️ Data Integrity & Security

- **Referential Integrity:** All child tables (`Items`, `StockTransactions`, `InvoiceItems`) enforce Foreign Key constraints to prevent orphaned records.
- **Transaction Safety:** The `ProcessItemOutLIFO` procedure utilizes `BEGIN TRY...BEGIN CATCH` and `ROLLBACK TRANSACTION` to ensure that partial failures do not corrupt inventory data.
- **Validation:** A `CHECK` constraint (`chk_transaction_type`) ensures that no invalid transaction types can be inserted into the `StockTransactions` table.

---

## 📝 Future Enhancements (Roadmap)
- [ ] Implement FIFO (First-In, First-Out) and Weighted Average cost calculation procedures.
- [ ] Add database triggers for automatic audit logging of price changes.
- [ ] Create an SSRS or Power BI dashboard connecting to `View_1` for visual reporting.
- [ ] Implement soft deletes for master data (Categories, Items) instead of hard deletes.

---

## 📜 License

This project is open-source and available under the [MIT License](LICENSE).

---

> **Author:** ILIV007
> **Project Version:** v4  
> **Database Compatibility:** SQL Server 2022
```
