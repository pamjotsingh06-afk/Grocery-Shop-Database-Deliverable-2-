-- Re-create the database so this script can run from a clean SQL Server instance.
USE master;
GO
IF DB_ID(N'GroceryShopDB') IS NOT NULL
BEGIN
    ALTER DATABASE GroceryShopDB SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE GroceryShopDB;
END;
GO
CREATE DATABASE GroceryShopDB;
GO
USE GroceryShopDB;
GO

-- CATEGORY stores the highest-level product grouping.
CREATE TABLE dbo.Category (
    category_id INT IDENTITY(1,1) CONSTRAINT PK_Category PRIMARY KEY,
    category_name VARCHAR(100) NOT NULL CONSTRAINT UQ_Category_Name UNIQUE
);
GO
-- SUBCATEGORY belongs to exactly one category.
CREATE TABLE dbo.Subcategory (
    subcategory_id INT IDENTITY(1,1) CONSTRAINT PK_Subcategory PRIMARY KEY,
    subcategory_name VARCHAR(100) NOT NULL,
    category_id INT NOT NULL,
    CONSTRAINT FK_Subcategory_Category FOREIGN KEY (category_id) REFERENCES dbo.Category(category_id),
    CONSTRAINT UQ_Subcategory_Category_Name UNIQUE (category_id, subcategory_name)
);
GO
-- BRAND stores reusable manufacturer or product-brand names.
CREATE TABLE dbo.Brand (
    brand_id INT IDENTITY(1,1) CONSTRAINT PK_Brand PRIMARY KEY,
    brand_name VARCHAR(100) NOT NULL CONSTRAINT UQ_Brand_Name UNIQUE
);
GO
-- UNIT_OF_MEASURE defines how product quantities are measured.
CREATE TABLE dbo.Unit_Of_Measure (
    unit_id INT IDENTITY(1,1) CONSTRAINT PK_Unit_Of_Measure PRIMARY KEY,
    unit_name VARCHAR(50) NOT NULL CONSTRAINT UQ_Unit_Name UNIQUE,
    unit_symbol VARCHAR(10) NOT NULL
);
GO
-- COUNTRY stores standardized product-origin countries.
CREATE TABLE dbo.Country (
    country_id INT IDENTITY(1,1) CONSTRAINT PK_Country PRIMARY KEY,
    country_name VARCHAR(100) NOT NULL CONSTRAINT UQ_Country_Name UNIQUE,
    iso_code CHAR(2) NOT NULL CONSTRAINT UQ_Country_ISO UNIQUE
);
GO
-- ORGANIC_CERTIFICATION stores certification-body and validity information.
CREATE TABLE dbo.Organic_Certification (
    certification_id INT IDENTITY(1,1) CONSTRAINT PK_Organic_Certification PRIMARY KEY,
    certifying_body VARCHAR(100) NOT NULL,
    certificate_number VARCHAR(50) NOT NULL CONSTRAINT UQ_Certification_Number UNIQUE,
    issue_date DATE NOT NULL,
    expiry_date DATE NOT NULL,
    CONSTRAINT CK_Certification_Dates CHECK (expiry_date >= issue_date)
);
GO
-- PRODUCT stores each grocery item and its optional brand/certification.
CREATE TABLE dbo.Product (
    product_id INT IDENTITY(1,1) CONSTRAINT PK_Product PRIMARY KEY,
    product_name VARCHAR(150) NOT NULL,
    sku VARCHAR(30) NOT NULL CONSTRAINT UQ_Product_SKU UNIQUE,
    is_organic BIT NOT NULL CONSTRAINT DF_Product_Organic DEFAULT (0),
    is_active BIT NOT NULL CONSTRAINT DF_Product_Active DEFAULT (1),
    subcategory_id INT NOT NULL,
    unit_id INT NOT NULL,
    country_id INT NOT NULL,
    brand_id INT NULL,
    certification_id INT NULL,
    CONSTRAINT FK_Product_Subcategory FOREIGN KEY (subcategory_id) REFERENCES dbo.Subcategory(subcategory_id),
    CONSTRAINT FK_Product_Unit FOREIGN KEY (unit_id) REFERENCES dbo.Unit_Of_Measure(unit_id),
    CONSTRAINT FK_Product_Country FOREIGN KEY (country_id) REFERENCES dbo.Country(country_id),
    CONSTRAINT FK_Product_Brand FOREIGN KEY (brand_id) REFERENCES dbo.Brand(brand_id),
    CONSTRAINT FK_Product_Certification FOREIGN KEY (certification_id) REFERENCES dbo.Organic_Certification(certification_id)
);
GO
-- SUPPLIER stores companies that provide products.
CREATE TABLE dbo.Supplier (
    supplier_id INT IDENTITY(1,1) CONSTRAINT PK_Supplier PRIMARY KEY,
    supplier_name VARCHAR(150) NOT NULL CONSTRAINT UQ_Supplier_Name UNIQUE,
    contact_email VARCHAR(150) NULL,
    phone VARCHAR(30) NULL,
    is_active BIT NOT NULL CONSTRAINT DF_Supplier_Active DEFAULT (1)
);
GO
-- SUPPLIER_PRODUCT resolves the many-to-many relationship and stores supplier-specific terms.
CREATE TABLE dbo.Supplier_Product (
    supplier_id INT NOT NULL,
    product_id INT NOT NULL,
    supplier_sku VARCHAR(50) NOT NULL,
    supplier_price DECIMAL(10,2) NOT NULL,
    lead_time_days INT NOT NULL,
    min_order_qty INT NOT NULL,
    CONSTRAINT PK_Supplier_Product PRIMARY KEY (supplier_id, product_id),
    CONSTRAINT FK_Supplier_Product_Supplier FOREIGN KEY (supplier_id) REFERENCES dbo.Supplier(supplier_id),
    CONSTRAINT FK_Supplier_Product_Product FOREIGN KEY (product_id) REFERENCES dbo.Product(product_id),
    CONSTRAINT CK_Supplier_Product_Price CHECK (supplier_price > 0),
    CONSTRAINT CK_Supplier_Product_Lead_Time CHECK (lead_time_days >= 0),
    CONSTRAINT CK_Supplier_Product_Min_Qty CHECK (min_order_qty > 0)
);
GO
-- PROMOTION stores a time-limited discount campaign.
CREATE TABLE dbo.Promotion (
    promotion_id INT IDENTITY(1,1) CONSTRAINT PK_Promotion PRIMARY KEY,
    promotion_name VARCHAR(100) NOT NULL,
    discount_type VARCHAR(20) NOT NULL,
    discount_value DECIMAL(10,2) NOT NULL,
    start_date DATE NOT NULL,
    end_date DATE NOT NULL,
    CONSTRAINT CK_Promotion_Type CHECK (discount_type IN ('PERCENT','AMOUNT')),
    CONSTRAINT CK_Promotion_Value CHECK (discount_value > 0),
    CONSTRAINT CK_Promotion_Dates CHECK (end_date >= start_date)
);
GO
-- PRODUCT_PROMOTION resolves which products participate in each promotion.
CREATE TABLE dbo.Product_Promotion (
    promotion_id INT NOT NULL,
    product_id INT NOT NULL,
    CONSTRAINT PK_Product_Promotion PRIMARY KEY (promotion_id, product_id),
    CONSTRAINT FK_Product_Promotion_Promotion FOREIGN KEY (promotion_id) REFERENCES dbo.Promotion(promotion_id),
    CONSTRAINT FK_Product_Promotion_Product FOREIGN KEY (product_id) REFERENCES dbo.Product(product_id)
);
GO
-- CUSTOMER stores customer contact details.
CREATE TABLE dbo.Customer (
    customer_id INT IDENTITY(1,1) CONSTRAINT PK_Customer PRIMARY KEY,
    first_name VARCHAR(50) NOT NULL,
    last_name VARCHAR(50) NOT NULL,
    email VARCHAR(150) NOT NULL CONSTRAINT UQ_Customer_Email UNIQUE,
    phone VARCHAR(30) NULL
);
GO
-- CUSTOMER_ADDRESS stores multiple addresses for each customer.
CREATE TABLE dbo.Customer_Address (
    address_id INT IDENTITY(1,1) CONSTRAINT PK_Customer_Address PRIMARY KEY,
    customer_id INT NOT NULL,
    address_type VARCHAR(20) NOT NULL,
    street VARCHAR(150) NOT NULL,
    city VARCHAR(80) NOT NULL,
    province VARCHAR(50) NOT NULL,
    postal_code VARCHAR(10) NOT NULL,
    is_default BIT NOT NULL CONSTRAINT DF_Address_Default DEFAULT (0),
    CONSTRAINT FK_Customer_Address_Customer FOREIGN KEY (customer_id) REFERENCES dbo.Customer(customer_id),
    CONSTRAINT CK_Address_Type CHECK (address_type IN ('Home','Work','Other'))
);
GO
-- CUSTOMER_ORDER records a customer's order and its shipping address.
CREATE TABLE dbo.Customer_Order (
    order_id INT IDENTITY(1,1) CONSTRAINT PK_Customer_Order PRIMARY KEY,
    customer_id INT NOT NULL,
    shipping_address_id INT NOT NULL,
    order_date DATETIME2 NOT NULL CONSTRAINT DF_Order_Date DEFAULT (SYSDATETIME()),
    order_status VARCHAR(20) NOT NULL,
    total_amount DECIMAL(10,2) NOT NULL,
    CONSTRAINT FK_Order_Customer FOREIGN KEY (customer_id) REFERENCES dbo.Customer(customer_id),
    CONSTRAINT FK_Order_Address FOREIGN KEY (shipping_address_id) REFERENCES dbo.Customer_Address(address_id),
    CONSTRAINT CK_Order_Status CHECK (order_status IN ('Pending','Completed','Cancelled','Unpaid')),
    CONSTRAINT CK_Order_Total CHECK (total_amount >= 0)
);
GO
-- PAYMENT_METHOD defines accepted payment methods.
CREATE TABLE dbo.Payment_Method (
    payment_method_id INT IDENTITY(1,1) CONSTRAINT PK_Payment_Method PRIMARY KEY,
    method_name VARCHAR(50) NOT NULL CONSTRAINT UQ_Payment_Method_Name UNIQUE
);
GO
-- PAYMENT stores payment transactions without full card numbers or security codes.
CREATE TABLE dbo.Payment (
    payment_id INT IDENTITY(1,1) CONSTRAINT PK_Payment PRIMARY KEY,
    order_id INT NOT NULL,
    payment_method_id INT NOT NULL,
    amount DECIMAL(10,2) NOT NULL,
    payment_date DATETIME2 NOT NULL,
    payment_status VARCHAR(20) NOT NULL,
    gateway_token VARCHAR(100) NULL,
    card_brand VARCHAR(30) NULL,
    card_last_four CHAR(4) NULL,
    CONSTRAINT FK_Payment_Order FOREIGN KEY (order_id) REFERENCES dbo.Customer_Order(order_id),
    CONSTRAINT FK_Payment_Method FOREIGN KEY (payment_method_id) REFERENCES dbo.Payment_Method(payment_method_id),
    CONSTRAINT CK_Payment_Amount CHECK (amount > 0),
    CONSTRAINT CK_Payment_Status CHECK (payment_status IN ('Pending','Accepted','Rejected','Refunded'))
);
GO
-- ORDER_ITEM uses a composite key because each order can contain multiple numbered lines.
CREATE TABLE dbo.Order_Item (
    order_id INT NOT NULL,
    line_number INT NOT NULL,
    product_id INT NOT NULL,
    quantity INT NOT NULL,
    unit_price DECIMAL(10,2) NOT NULL,
    line_discount DECIMAL(10,2) NOT NULL CONSTRAINT DF_Order_Item_Discount DEFAULT (0),
    promotion_id INT NULL,
    CONSTRAINT PK_Order_Item PRIMARY KEY (order_id, line_number),
    CONSTRAINT FK_Order_Item_Order FOREIGN KEY (order_id) REFERENCES dbo.Customer_Order(order_id),
    CONSTRAINT FK_Order_Item_Product FOREIGN KEY (product_id) REFERENCES dbo.Product(product_id),
    CONSTRAINT FK_Order_Item_Promotion FOREIGN KEY (promotion_id) REFERENCES dbo.Promotion(promotion_id),
    CONSTRAINT CK_Order_Item_Quantity CHECK (quantity > 0),
    CONSTRAINT CK_Order_Item_Unit_Price CHECK (unit_price > 0),
    CONSTRAINT CK_Order_Item_Discount CHECK (line_discount >= 0)
);
GO
-- PRODUCT_PRICE_HISTORY stores selling prices over time for each product.
CREATE TABLE dbo.Product_Price_History (
    product_id INT NOT NULL,
    effective_from DATE NOT NULL,
    selling_price DECIMAL(10,2) NOT NULL,
    effective_to DATE NULL,
    CONSTRAINT PK_Product_Price_History PRIMARY KEY (product_id, effective_from),
    CONSTRAINT FK_Price_History_Product FOREIGN KEY (product_id) REFERENCES dbo.Product(product_id),
    CONSTRAINT CK_Price_History_Price CHECK (selling_price > 0),
    CONSTRAINT CK_Price_History_Dates CHECK (effective_to IS NULL OR effective_to >= effective_from)
);
GO
-- INVENTORY stores current stock and the supplier used for replenishment.
CREATE TABLE dbo.Inventory (
    product_id INT CONSTRAINT PK_Inventory PRIMARY KEY,
    quantity_on_hand INT NOT NULL,
    reorder_level INT NOT NULL,
    reorder_quantity INT NOT NULL,
    last_restock_date DATE NULL,
    preferred_supplier_id INT NULL,
    last_supplier_id INT NULL,
    CONSTRAINT FK_Inventory_Product FOREIGN KEY (product_id) REFERENCES dbo.Product(product_id),
    CONSTRAINT FK_Inventory_Preferred_Supplier FOREIGN KEY (preferred_supplier_id) REFERENCES dbo.Supplier(supplier_id),
    CONSTRAINT FK_Inventory_Last_Supplier FOREIGN KEY (last_supplier_id) REFERENCES dbo.Supplier(supplier_id),
    CONSTRAINT CK_Inventory_Quantity CHECK (quantity_on_hand >= 0),
    CONSTRAINT CK_Inventory_Reorder_Level CHECK (reorder_level >= 0),
    CONSTRAINT CK_Inventory_Reorder_Qty CHECK (reorder_quantity > 0)
);
GO

-- Six views provide product, pricing, inventory, sales and management information.
CREATE VIEW dbo.vw_ProductDetails AS
SELECT p.product_id,p.product_name,p.sku,p.is_organic,p.is_active,
       sc.subcategory_name,c.category_name,b.brand_name,u.unit_name,co.country_name
FROM dbo.Product AS p
JOIN dbo.Subcategory AS sc ON sc.subcategory_id=p.subcategory_id
JOIN dbo.Category AS c ON c.category_id=sc.category_id
LEFT JOIN dbo.Brand AS b ON b.brand_id=p.brand_id
JOIN dbo.Unit_Of_Measure AS u ON u.unit_id=p.unit_id
JOIN dbo.Country AS co ON co.country_id=p.country_id;
GO
CREATE VIEW dbo.vw_CurrentProductPrice AS
SELECT p.product_id,p.product_name,ph.selling_price AS current_price,
       ph.selling_price*1.14975 AS price_with_tax_estimate
FROM dbo.Product AS p
JOIN dbo.Product_Price_History AS ph ON ph.product_id=p.product_id
WHERE ph.effective_to IS NULL;
GO
CREATE VIEW dbo.vw_ActiveProducts AS
SELECT product_id,product_name,sku,is_organic,subcategory_id
FROM dbo.Product WHERE is_active=1;
GO
CREATE VIEW dbo.vw_CategorySales AS
SELECT c.category_id,c.category_name,
       COUNT(DISTINCT o.order_id) AS completed_order_count,
       SUM(oi.quantity) AS units_sold,
       SUM(oi.quantity*oi.unit_price-oi.line_discount) AS sales_revenue
FROM dbo.Category AS c
JOIN dbo.Subcategory AS sc ON sc.category_id=c.category_id
JOIN dbo.Product AS p ON p.subcategory_id=sc.subcategory_id
JOIN dbo.Order_Item AS oi ON oi.product_id=p.product_id
JOIN dbo.Customer_Order AS o ON o.order_id=oi.order_id
WHERE o.order_status='Completed'
GROUP BY c.category_id,c.category_name;
GO
CREATE VIEW dbo.vw_ManagementReorderReport AS
SELECT p.product_id,p.product_name,b.brand_name,c.category_name,
       ph.selling_price AS current_price,i.quantity_on_hand,i.reorder_level
FROM dbo.Product AS p
LEFT JOIN dbo.Brand AS b ON b.brand_id=p.brand_id
JOIN dbo.Subcategory AS sc ON sc.subcategory_id=p.subcategory_id
JOIN dbo.Category AS c ON c.category_id=sc.category_id
JOIN dbo.Product_Price_History AS ph ON ph.product_id=p.product_id AND ph.effective_to IS NULL
JOIN dbo.Inventory AS i ON i.product_id=p.product_id
WHERE p.is_active=1;
GO
CREATE VIEW dbo.vw_OrganicCategoryA AS
SELECT p.product_id,p.product_name,p.is_organic,p.is_active,p.subcategory_id
FROM dbo.Product AS p
JOIN dbo.Subcategory AS sc ON sc.subcategory_id=p.subcategory_id
JOIN dbo.Category AS c ON c.category_id=sc.category_id
WHERE p.is_active=1 AND p.is_organic=1 AND c.category_name= /*CHALLENGE CATEGORY A*/
WITH CHECK OPTION;
GO

-- Six justified nonclustered indexes support common joins and filters.
CREATE NONCLUSTERED INDEX IX_Product_Subcategory_Active ON dbo.Product(subcategory_id,is_active);
CREATE NONCLUSTERED INDEX IX_SupplierProduct_Product_Supplier ON dbo.Supplier_Product(product_id,supplier_id);
CREATE NONCLUSTERED INDEX IX_Order_Customer_Status_Date ON dbo.Customer_Order(customer_id,order_status,order_date);
CREATE NONCLUSTERED INDEX IX_OrderItem_Product_Order ON dbo.Order_Item(product_id,order_id);
CREATE NONCLUSTERED INDEX IX_PriceHistory_Current ON dbo.Product_Price_History(product_id,effective_to);
CREATE NONCLUSTERED INDEX IX_Inventory_Reorder ON dbo.Inventory(quantity_on_hand,reorder_level);
GO
-- Demonstrate dropping and recreating the composite order index.
DROP INDEX IX_Order_Customer_Status_Date ON dbo.Customer_Order;
CREATE NONCLUSTERED INDEX IX_Order_Customer_Status_Date ON dbo.Customer_Order(customer_id,order_status,order_date);
GO
-- A sequence generates meaningful order reference numbers for a separate audit/reference use.
CREATE SEQUENCE dbo.OrderReferenceSequence AS INT START WITH 10001 INCREMENT BY 1;
GO
