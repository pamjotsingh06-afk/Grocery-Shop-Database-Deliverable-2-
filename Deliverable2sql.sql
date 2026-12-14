/*
Team name: VPN
Members: 
Quiblat, Vincent
Pannu, Pamjot Singh
Sabir, Nour Abderrahmane
*/
-- Re-create the database so this script can run from a clean SQL Server instance.
USE master; -- switch to master db
GO -- sends query to server
IF DB_ID(N'GroceryShopDB') IS NOT NULL -- check if the db already exists
BEGIN -- start of block that runs if it exists
    ALTER DATABASE GroceryShopDB SET SINGLE_USER WITH ROLLBACK IMMEDIATE; -- kick out other users so we can drop it
    DROP DATABASE GroceryShopDB; -- delete the old db
END; -- end of block
GO -- sends query to server
CREATE DATABASE GroceryShopDB; -- creates the db
GO -- sends query to server
USE GroceryShopDB; -- switch to our db
GO -- sends query to server

-- CATEGORY stores the highest-level product grouping.
CREATE TABLE dbo.Category (
    category_id INT IDENTITY(1,1) CONSTRAINT PK_Category PRIMARY KEY, -- auto number primary key
    category_name VARCHAR(100) NOT NULL CONSTRAINT UQ_Category_Name UNIQUE -- required and unique name
);
GO -- sends query to server
-- SUBCATEGORY belongs to exactly one category.
CREATE TABLE dbo.Subcategory (
    subcategory_id INT IDENTITY(1,1) CONSTRAINT PK_Subcategory PRIMARY KEY, -- auto number primary key
    subcategory_name VARCHAR(100) NOT NULL, -- required name
    category_id INT NOT NULL, -- required link to category
    CONSTRAINT FK_Subcategory_Category FOREIGN KEY (category_id) REFERENCES dbo.Category(category_id), -- fk to category
    CONSTRAINT UQ_Subcategory_Category_Name UNIQUE (category_id, subcategory_name) -- same name only once per category
);
GO -- sends query to server
-- BRAND stores reusable manufacturer or product-brand names.
CREATE TABLE dbo.Brand (
    brand_id INT IDENTITY(1,1) CONSTRAINT PK_Brand PRIMARY KEY, -- auto number primary key
    brand_name VARCHAR(100) NOT NULL CONSTRAINT UQ_Brand_Name UNIQUE -- required and unique name
);
GO -- sends query to server
-- UNIT_OF_MEASURE defines how product quantities are measured.
CREATE TABLE dbo.Unit_Of_Measure (
    unit_id INT IDENTITY(1,1) CONSTRAINT PK_Unit_Of_Measure PRIMARY KEY, -- auto number primary key
    unit_name VARCHAR(50) NOT NULL CONSTRAINT UQ_Unit_Name UNIQUE, -- required and unique unit name
    unit_symbol VARCHAR(10) NOT NULL -- required symbol like kg
);
GO -- sends query to server
-- COUNTRY stores standardized product-origin countries.
CREATE TABLE dbo.Country (
    country_id INT IDENTITY(1,1) CONSTRAINT PK_Country PRIMARY KEY, -- auto number primary key
    country_name VARCHAR(100) NOT NULL CONSTRAINT UQ_Country_Name UNIQUE, -- required and unique name
    iso_code CHAR(2) NOT NULL CONSTRAINT UQ_Country_ISO UNIQUE -- required unique 2 letter code
);
GO -- sends query to server
-- ORGANIC_CERTIFICATION stores certification-body and validity information.
CREATE TABLE dbo.Organic_Certification (
    certification_id INT IDENTITY(1,1) CONSTRAINT PK_Organic_Certification PRIMARY KEY, -- auto number primary key
    certifying_body VARCHAR(100) NOT NULL, -- who gave the certificate
    certificate_number VARCHAR(50) NOT NULL CONSTRAINT UQ_Certification_Number UNIQUE, -- required and unique number
    issue_date DATE NOT NULL, -- when it was issued
    expiry_date DATE NOT NULL, -- when it expires
    CONSTRAINT CK_Certification_Dates CHECK (expiry_date >= issue_date) -- expiry cant be before issue
);
GO -- sends query to server
-- PRODUCT stores each grocery item and its optional brand/certification.
CREATE TABLE dbo.Product (
    product_id INT IDENTITY(1,1) CONSTRAINT PK_Product PRIMARY KEY, -- auto number primary key
    product_name VARCHAR(150) NOT NULL, -- required name
    sku VARCHAR(30) NOT NULL CONSTRAINT UQ_Product_SKU UNIQUE, -- required and unique sku
    is_organic BIT NOT NULL CONSTRAINT DF_Product_Organic DEFAULT (0), -- organic flag, default not organic
    is_active BIT NOT NULL CONSTRAINT DF_Product_Active DEFAULT (1), -- active flag, default active
    subcategory_id INT NOT NULL, -- required link to subcategory
    unit_id INT NOT NULL, -- required link to unit
    country_id INT NOT NULL, -- required link to country of origin
    brand_id INT NULL, -- optional brand, null if unbranded
    certification_id INT NULL, -- optional organic certification
    CONSTRAINT FK_Product_Subcategory FOREIGN KEY (subcategory_id) REFERENCES dbo.Subcategory(subcategory_id), -- fk to subcategory
    CONSTRAINT FK_Product_Unit FOREIGN KEY (unit_id) REFERENCES dbo.Unit_Of_Measure(unit_id), -- fk to unit
    CONSTRAINT FK_Product_Country FOREIGN KEY (country_id) REFERENCES dbo.Country(country_id), -- fk to country
    CONSTRAINT FK_Product_Brand FOREIGN KEY (brand_id) REFERENCES dbo.Brand(brand_id), -- fk to brand
    CONSTRAINT FK_Product_Certification FOREIGN KEY (certification_id) REFERENCES dbo.Organic_Certification(certification_id) -- fk to certification
);
GO -- sends query to server
-- SUPPLIER stores companies that provide products.
CREATE TABLE dbo.Supplier (
    supplier_id INT IDENTITY(1,1) CONSTRAINT PK_Supplier PRIMARY KEY, -- auto number primary key
    supplier_name VARCHAR(150) NOT NULL CONSTRAINT UQ_Supplier_Name UNIQUE, -- required and unique name
    contact_email VARCHAR(150) NULL, -- optional email
    phone VARCHAR(30) NULL, -- optional phone
    is_active BIT NOT NULL CONSTRAINT DF_Supplier_Active DEFAULT (1) -- active flag, default active
);
GO -- sends query to server
-- SUPPLIER_PRODUCT resolves the many-to-many relationship and stores supplier-specific terms.
CREATE TABLE dbo.Supplier_Product (
    supplier_id INT NOT NULL, -- required link to supplier
    product_id INT NOT NULL, -- required link to product
    supplier_sku VARCHAR(50) NOT NULL, -- the suppliers own sku
    supplier_price DECIMAL(10,2) NOT NULL, -- price the supplier charges
    lead_time_days INT NOT NULL, -- days to deliver
    min_order_qty INT NOT NULL, -- smallest quantity we can order
    CONSTRAINT PK_Supplier_Product PRIMARY KEY (supplier_id, product_id), -- composite primary key
    CONSTRAINT FK_Supplier_Product_Supplier FOREIGN KEY (supplier_id) REFERENCES dbo.Supplier(supplier_id), -- fk to supplier
    CONSTRAINT FK_Supplier_Product_Product FOREIGN KEY (product_id) REFERENCES dbo.Product(product_id), -- fk to product
    CONSTRAINT CK_Supplier_Product_Price CHECK (supplier_price > 0), -- price must be above 0
    CONSTRAINT CK_Supplier_Product_Lead_Time CHECK (lead_time_days >= 0), -- lead time cant be negative
    CONSTRAINT CK_Supplier_Product_Min_Qty CHECK (min_order_qty > 0) -- min qty must be above 0
);
GO -- sends query to server
-- PROMOTION stores a time-limited discount campaign.
CREATE TABLE dbo.Promotion (
    promotion_id INT IDENTITY(1,1) CONSTRAINT PK_Promotion PRIMARY KEY, -- auto number primary key
    promotion_name VARCHAR(100) NOT NULL, -- required name
    discount_type VARCHAR(20) NOT NULL, -- percent or amount
    discount_value DECIMAL(10,2) NOT NULL, -- size of the discount
    start_date DATE NOT NULL, -- first day of promo
    end_date DATE NOT NULL, -- last day of promo
    CONSTRAINT CK_Promotion_Type CHECK (discount_type IN ('PERCENT','AMOUNT')), -- only these two types allowed
    CONSTRAINT CK_Promotion_Value CHECK (discount_value > 0), -- discount must be above 0
    CONSTRAINT CK_Promotion_Dates CHECK (end_date >= start_date) -- end cant be before start
);
GO -- sends query to server
-- PRODUCT_PROMOTION resolves which products participate in each promotion.
CREATE TABLE dbo.Product_Promotion (
    promotion_id INT NOT NULL, -- required link to promotion
    product_id INT NOT NULL, -- required link to product
    CONSTRAINT PK_Product_Promotion PRIMARY KEY (promotion_id, product_id), -- composite primary key
    CONSTRAINT FK_Product_Promotion_Promotion FOREIGN KEY (promotion_id) REFERENCES dbo.Promotion(promotion_id), -- fk to promotion
    CONSTRAINT FK_Product_Promotion_Product FOREIGN KEY (product_id) REFERENCES dbo.Product(product_id) -- fk to product
);
GO -- sends query to server
-- CUSTOMER stores customer contact details.
CREATE TABLE dbo.Customer (
    customer_id INT IDENTITY(1,1) CONSTRAINT PK_Customer PRIMARY KEY, -- auto number primary key
    first_name VARCHAR(50) NOT NULL, -- required first name
    last_name VARCHAR(50) NOT NULL, -- required last name
    email VARCHAR(150) NOT NULL CONSTRAINT UQ_Customer_Email UNIQUE, -- required and unique email
    phone VARCHAR(30) NULL -- optional phone
);
GO -- sends query to server
-- CUSTOMER_ADDRESS stores multiple addresses for each customer.
CREATE TABLE dbo.Customer_Address (
    address_id INT IDENTITY(1,1) CONSTRAINT PK_Customer_Address PRIMARY KEY, -- auto number primary key
    customer_id INT NOT NULL, -- required link to customer
    address_type VARCHAR(20) NOT NULL, -- home, work or other
    street VARCHAR(150) NOT NULL, -- required street
    city VARCHAR(80) NOT NULL, -- required city
    province VARCHAR(50) NOT NULL, -- required province
    postal_code VARCHAR(10) NOT NULL, -- required postal code
    is_default BIT NOT NULL CONSTRAINT DF_Address_Default DEFAULT (0), -- default address flag, default no
    CONSTRAINT FK_Customer_Address_Customer FOREIGN KEY (customer_id) REFERENCES dbo.Customer(customer_id), -- fk to customer
    CONSTRAINT CK_Address_Type CHECK (address_type IN ('Home','Work','Other')) -- only these types allowed
);
GO -- sends query to server
-- CUSTOMER_ORDER records a customer's order and its shipping address.
CREATE TABLE dbo.Customer_Order (
    order_id INT IDENTITY(1,1) CONSTRAINT PK_Customer_Order PRIMARY KEY, -- auto number primary key
    customer_id INT NOT NULL, -- required link to customer
    shipping_address_id INT NOT NULL, -- required link to shipping address
    order_date DATETIME2 NOT NULL CONSTRAINT DF_Order_Date DEFAULT (SYSDATETIME()), -- defaults to now
    order_status VARCHAR(20) NOT NULL, -- status of the order
    total_amount DECIMAL(10,2) NOT NULL, -- order total
    CONSTRAINT FK_Order_Customer FOREIGN KEY (customer_id) REFERENCES dbo.Customer(customer_id), -- fk to customer
    CONSTRAINT FK_Order_Address FOREIGN KEY (shipping_address_id) REFERENCES dbo.Customer_Address(address_id), -- fk to address
    CONSTRAINT CK_Order_Status CHECK (order_status IN ('Pending','Completed','Cancelled','Unpaid')), -- only these statuses allowed
    CONSTRAINT CK_Order_Total CHECK (total_amount >= 0) -- total cant be negative
);
GO -- sends query to server
-- PAYMENT_METHOD defines accepted payment methods.
CREATE TABLE dbo.Payment_Method (
    payment_method_id INT IDENTITY(1,1) CONSTRAINT PK_Payment_Method PRIMARY KEY, -- auto number primary key
    method_name VARCHAR(50) NOT NULL CONSTRAINT UQ_Payment_Method_Name UNIQUE -- required and unique name
);
GO -- sends query to server
-- PAYMENT stores payment transactions without full card numbers or security codes.
CREATE TABLE dbo.Payment (
    payment_id INT IDENTITY(1,1) CONSTRAINT PK_Payment PRIMARY KEY, -- auto number primary key
    order_id INT NOT NULL, -- required link to order
    payment_method_id INT NOT NULL, -- required link to payment method
    amount DECIMAL(10,2) NOT NULL, -- amount paid
    payment_date DATETIME2 NOT NULL, -- when it was paid
    payment_status VARCHAR(20) NOT NULL, -- status of the payment
    gateway_token VARCHAR(100) NULL, -- optional token from payment gateway
    card_brand VARCHAR(30) NULL, -- optional card brand
    card_last_four CHAR(4) NULL, -- only last 4 digits, never the full number
    CONSTRAINT FK_Payment_Order FOREIGN KEY (order_id) REFERENCES dbo.Customer_Order(order_id), -- fk to order
    CONSTRAINT FK_Payment_Method FOREIGN KEY (payment_method_id) REFERENCES dbo.Payment_Method(payment_method_id), -- fk to payment method
    CONSTRAINT CK_Payment_Amount CHECK (amount > 0), -- amount must be above 0
    CONSTRAINT CK_Payment_Status CHECK (payment_status IN ('Pending','Accepted','Rejected','Refunded')) -- only these statuses allowed
);
GO -- sends query to server
-- ORDER_ITEM uses a composite key because each order can contain multiple numbered lines.
CREATE TABLE dbo.Order_Item (
    order_id INT NOT NULL, -- required link to order
    line_number INT NOT NULL, -- line number inside the order
    product_id INT NOT NULL, -- required link to product
    quantity INT NOT NULL, -- how many bought
    unit_price DECIMAL(10,2) NOT NULL, -- price at time of purchase
    line_discount DECIMAL(10,2) NOT NULL CONSTRAINT DF_Order_Item_Discount DEFAULT (0), -- discount on the line, default 0
    promotion_id INT NULL, -- optional promo that was applied
    CONSTRAINT PK_Order_Item PRIMARY KEY (order_id, line_number), -- composite primary key
    CONSTRAINT FK_Order_Item_Order FOREIGN KEY (order_id) REFERENCES dbo.Customer_Order(order_id), -- fk to order
    CONSTRAINT FK_Order_Item_Product FOREIGN KEY (product_id) REFERENCES dbo.Product(product_id), -- fk to product
    CONSTRAINT FK_Order_Item_Promotion FOREIGN KEY (promotion_id) REFERENCES dbo.Promotion(promotion_id), -- fk to promotion
    CONSTRAINT CK_Order_Item_Quantity CHECK (quantity > 0), -- quantity must be above 0
    CONSTRAINT CK_Order_Item_Unit_Price CHECK (unit_price > 0), -- price must be above 0
    CONSTRAINT CK_Order_Item_Discount CHECK (line_discount >= 0) -- discount cant be negative
);
GO -- sends query to server
-- PRODUCT_PRICE_HISTORY stores selling prices over time for each product.
CREATE TABLE dbo.Product_Price_History (
    product_id INT NOT NULL, -- required link to product
    effective_from DATE NOT NULL, -- date the price starts
    selling_price DECIMAL(10,2) NOT NULL, -- the selling price
    effective_to DATE NULL, -- date the price ends, null means current
    CONSTRAINT PK_Product_Price_History PRIMARY KEY (product_id, effective_from), -- composite primary key
    CONSTRAINT FK_Price_History_Product FOREIGN KEY (product_id) REFERENCES dbo.Product(product_id), -- fk to product
    CONSTRAINT CK_Price_History_Price CHECK (selling_price > 0), -- price must be above 0
    CONSTRAINT CK_Price_History_Dates CHECK (effective_to IS NULL OR effective_to >= effective_from) -- end is empty or after start
);
GO -- sends query to server
-- INVENTORY stores current stock and the supplier used for replenishment.
CREATE TABLE dbo.Inventory (
    product_id INT CONSTRAINT PK_Inventory PRIMARY KEY, -- primary key and also the link to product
    quantity_on_hand INT NOT NULL, -- current stock
    reorder_level INT NOT NULL, -- reorder when stock reaches this
    reorder_quantity INT NOT NULL, -- how much to reorder
    last_restock_date DATE NULL, -- optional date of last restock
    preferred_supplier_id INT NULL, -- optional preferred supplier
    last_supplier_id INT NULL, -- optional last supplier used
    CONSTRAINT FK_Inventory_Product FOREIGN KEY (product_id) REFERENCES dbo.Product(product_id), -- fk to product
    CONSTRAINT FK_Inventory_Preferred_Supplier FOREIGN KEY (preferred_supplier_id) REFERENCES dbo.Supplier(supplier_id), -- fk to supplier (preferred)
    CONSTRAINT FK_Inventory_Last_Supplier FOREIGN KEY (last_supplier_id) REFERENCES dbo.Supplier(supplier_id), -- fk to supplier (last)
    CONSTRAINT CK_Inventory_Quantity CHECK (quantity_on_hand >= 0), -- stock cant be negative
    CONSTRAINT CK_Inventory_Reorder_Level CHECK (reorder_level >= 0), -- reorder level cant be negative
    CONSTRAINT CK_Inventory_Reorder_Qty CHECK (reorder_quantity > 0) -- reorder qty must be above 0
);
GO -- sends query to server

-- Six views provide product, pricing, inventory, sales and management information.
CREATE VIEW dbo.vw_ProductDetails AS -- creates the product details view
SELECT p.product_id,p.product_name,p.sku,p.is_organic,p.is_active, -- product columns
       sc.subcategory_name,c.category_name,b.brand_name,u.unit_name,co.country_name -- names from the other tables
FROM dbo.Product AS p -- start from product
JOIN dbo.Subcategory AS sc ON sc.subcategory_id=p.subcategory_id -- get the subcategory
JOIN dbo.Category AS c ON c.category_id=sc.category_id -- get the category
LEFT JOIN dbo.Brand AS b ON b.brand_id=p.brand_id -- left join so unbranded products stay
JOIN dbo.Unit_Of_Measure AS u ON u.unit_id=p.unit_id -- get the unit
JOIN dbo.Country AS co ON co.country_id=p.country_id; -- get the country
GO -- sends query to server
CREATE VIEW dbo.vw_CurrentProductPrice AS -- creates the current price view
SELECT p.product_id,p.product_name,ph.selling_price AS current_price, -- product and its current price
       ph.selling_price*1.14975 AS price_with_tax_estimate -- price with estimated tax
FROM dbo.Product AS p -- start from product
JOIN dbo.Product_Price_History AS ph ON ph.product_id=p.product_id -- get the price history
WHERE ph.effective_to IS NULL; -- only the current price
GO -- sends query to server
CREATE VIEW dbo.vw_ActiveProducts AS -- creates the active products view
SELECT product_id,product_name,sku,is_organic,subcategory_id -- main product columns
FROM dbo.Product WHERE is_active=1; -- only active products
GO -- sends query to server
CREATE VIEW dbo.vw_CategorySales AS -- creates the category sales view
SELECT c.category_id,c.category_name, -- category columns
       COUNT(DISTINCT o.order_id) AS completed_order_count, -- number of different completed orders
       SUM(oi.quantity) AS units_sold, -- total units sold
       SUM(oi.quantity*oi.unit_price-oi.line_discount) AS sales_revenue -- total revenue after discounts
FROM dbo.Category AS c -- start from category
JOIN dbo.Subcategory AS sc ON sc.category_id=c.category_id -- get the subcategories
JOIN dbo.Product AS p ON p.subcategory_id=sc.subcategory_id -- get the products
JOIN dbo.Order_Item AS oi ON oi.product_id=p.product_id -- get the order items
JOIN dbo.Customer_Order AS o ON o.order_id=oi.order_id -- get the orders
WHERE o.order_status='Completed' -- only completed orders
GROUP BY c.category_id,c.category_name; -- one row per category
GO -- sends query to server
CREATE VIEW dbo.vw_ManagementReorderReport AS -- creates the management reorder view
SELECT p.product_id,p.product_name,b.brand_name,c.category_name, -- product, brand and category
       ph.selling_price AS current_price,i.quantity_on_hand,i.reorder_level -- price and stock info
FROM dbo.Product AS p -- start from product
LEFT JOIN dbo.Brand AS b ON b.brand_id=p.brand_id -- left join so unbranded products stay
JOIN dbo.Subcategory AS sc ON sc.subcategory_id=p.subcategory_id -- get the subcategory
JOIN dbo.Category AS c ON c.category_id=sc.category_id -- get the category
JOIN dbo.Product_Price_History AS ph ON ph.product_id=p.product_id AND ph.effective_to IS NULL -- get only the current price
JOIN dbo.Inventory AS i ON i.product_id=p.product_id -- get the stock info
WHERE p.is_active=1; -- only active products
GO -- sends query to server
--NEED HELP WITH THIS PART :)
CREATE VIEW dbo.vw_OrganicCategoryA AS -- creates the updateable view for category a
SELECT p.product_id,p.product_name,p.is_organic,p.is_active,p.subcategory_id -- only product table columns so its updateable
FROM dbo.Product AS p -- start from product
JOIN dbo.Subcategory AS sc ON sc.subcategory_id=p.subcategory_id -- get the subcategory
JOIN dbo.Category AS c ON c.category_id=sc.category_id -- get the category
WHERE p.is_active=1 AND p.is_organic=1 AND c.category_name= /*CHALLENGE CATEGORY A*/ -- active organic products in category a (value still missing)
WITH CHECK OPTION; -- blocks changes that make a row leave the view
GO -- sends query to server

-- Six justified nonclustered indexes support common joins and filters.
CREATE NONCLUSTERED INDEX IX_Product_Subcategory_Active ON dbo.Product(subcategory_id,is_active); -- find products by subcategory and active
CREATE NONCLUSTERED INDEX IX_SupplierProduct_Product_Supplier ON dbo.Supplier_Product(product_id,supplier_id); -- find suppliers by product
CREATE NONCLUSTERED INDEX IX_Order_Customer_Status_Date ON dbo.Customer_Order(customer_id,order_status,order_date); -- find orders by customer, status and date
CREATE NONCLUSTERED INDEX IX_OrderItem_Product_Order ON dbo.Order_Item(product_id,order_id); -- find order items by product
CREATE NONCLUSTERED INDEX IX_PriceHistory_Current ON dbo.Product_Price_History(product_id,effective_to); -- find the current price of a product
CREATE NONCLUSTERED INDEX IX_Inventory_Reorder ON dbo.Inventory(quantity_on_hand,reorder_level); -- find products that need reordering
GO -- sends query to server
-- Demonstrate dropping and recreating the composite order index.
DROP INDEX IX_Order_Customer_Status_Date ON dbo.Customer_Order; -- deletes the order index
CREATE NONCLUSTERED INDEX IX_Order_Customer_Status_Date ON dbo.Customer_Order(customer_id,order_status,order_date); -- recreates it the same way
GO -- sends query to server
-- A sequence generates meaningful order reference numbers for a separate audit/reference use.
CREATE SEQUENCE dbo.OrderReferenceSequence AS INT START WITH 10001 INCREMENT BY 1;
GO -- sends query to server

-- INSERT

--IM NOT SURE IF ITS INDIVIDIAL THING OR ITS 6 SEPARATE INSERT

/*
INSERT INTO dbo.Customer (first_name, last_name, email, phone)
VALUES
('Peter', 'Parker', 'peter.parker@something.ca', '98385295643'),
('Tony', 'Stark', 'tony.stark@something.ca', '9472384942'),
('Bruce', 'Banner', 'bruce.banner@something.ca', '0482649274'),
('Natasha', 'Romanoff', 'natasha.romanoff@something.com', '84762934739'),
('Steve', 'Rogers', 'steve.rogers@something.com', '25429234822'),
('Wanda', 'Maximoff', 'wanda.maximoff@something.com', '42420258722');
GO
*/

-- Insert Peter Parker.
INSERT INTO dbo.Customer (first_name, last_name, email, phone)
VALUES ('Peter', 'Parker', 'peter.parker@something.ca', '98385295643');
GO -- sends query to server

-- Insert Tony Stark.
INSERT INTO dbo.Customer (first_name, last_name, email, phone)
VALUES ('Tony', 'Stark', 'tony.stark@something.ca', '9472384942');
GO -- sends query to server

-- Insert Bruce Banner.
INSERT INTO dbo.Customer (first_name, last_name, email, phone)
VALUES ('Bruce', 'Banner', 'bruce.banner@something.ca', '0482649274');
GO -- sends query to server

-- Insert Natasha Romanoff.
INSERT INTO dbo.Customer (first_name, last_name, email, phone)
VALUES ('Natasha', 'Romanoff', 'natasha.romanoff@something.com', '84762934739');
GO -- sends query to server

-- Insert Steve Rogers.
INSERT INTO dbo.Customer (first_name, last_name, email, phone)
VALUES ('Steve', 'Rogers', 'steve.rogers@something.com', '25429234822');
GO -- sends query to server

-- Insert Wanda Maximoff.
INSERT INTO dbo.Customer (first_name, last_name, email, phone)
VALUES ('Wanda', 'Maximoff', 'wanda.maximoff@something.com', '42420258722');
GO -- sends query to server



--UPDATE

-- Update Peter Parker's phone number.
UPDATE dbo.Customer
SET phone = '98385295644'
WHERE email = 'peter.parker@something.ca';
GO -- sends query to server

-- Update Tony Stark's phone number.
UPDATE dbo.Customer
SET phone = '9472384943'
WHERE email = 'tony.stark@something.ca';
GO -- sends query to server

-- Update Bruce Banner's phone number.
UPDATE dbo.Customer
SET phone = '0482649275'
WHERE email = 'bruce.banner@something.ca';
GO -- sends query to server

-- Update Natasha Romanoff's phone number.
UPDATE dbo.Customer
SET phone = '84762934740'
WHERE email = 'natasha.romanoff@something.com';
GO -- sends query to server

-- Update Steve Rogers' phone number.
UPDATE dbo.Customer
SET phone = '25429234823'
WHERE email = 'steve.rogers@something.com';
GO -- sends query to server

-- Update Wanda Maximoff's phone number.
UPDATE dbo.Customer
SET phone = '42420258723'
WHERE email = 'wanda.maximoff@something.com';
GO -- sends query to server


--DELETE


-- Delete Peter Parker.
DELETE FROM dbo.Customer
WHERE email = 'peter.parker@something.ca';
GO -- sends query to server

-- Delete Tony Stark.
DELETE FROM dbo.Customer
WHERE email = 'tony.stark@something.ca';
GO -- sends query to server

-- Delete Bruce Banner.
DELETE FROM dbo.Customer
WHERE email = 'bruce.banner@something.ca';
GO -- sends query to server

-- Delete Natasha Romanoff.
DELETE FROM dbo.Customer
WHERE email = 'natasha.romanoff@something.com';
GO -- sends query to server

-- Try to delete a category that has subcategories.
-- This should fail because Subcategory references Category.
DELETE FROM dbo.Category
WHERE category_id = (
    SELECT TOP 1 category_id
    FROM dbo.Subcategory
);
GO -- sends query to server

-- Try to delete a product that appears in an order.
-- This should fail because Order_Item references Product.
DELETE FROM dbo.Product
WHERE product_id = (
    SELECT TOP 1 product_id
    FROM dbo.Order_Item
);
GO -- sends query to server


-- TRANSACTION 1: COMMIT
-- Display the customer before the transaction.
SELECT *
FROM dbo.Customer
WHERE email = 'thor.commit@groceryshop.test';
GO -- sends query to server

-- Start the transaction.
BEGIN TRANSACTION;

-- Insert a new customer.
INSERT INTO dbo.Customer (first_name, last_name, email, phone)
VALUES ('Thor', 'Odinson', 'thor.commit@groceryshop.test', '5145553001');

-- Display the customer before committing.
SELECT *
FROM dbo.Customer
WHERE email = 'thor.commit@groceryshop.test';

-- Save the transaction permanently.
COMMIT TRANSACTION;
GO -- sends query to server

-- Display the customer after committing.
SELECT *
FROM dbo.Customer
WHERE email = 'thor.commit@groceryshop.test';
GO -- sends query to server


-- TRANSACTION 2: ROLLBACK
-- Display the customer before the transaction.
SELECT *
FROM dbo.Customer
WHERE email = 'Loki.rollback@groceryshop.test';
GO -- sends query to server

-- Start the transaction.
BEGIN TRANSACTION;

-- Insert a new customer.
INSERT INTO dbo.Customer (first_name, last_name, email, phone)
VALUES ('Loki', 'Laufeyson', 'Loki.rollback@groceryshop.test', '5145553002');

-- Display the customer before rollback.
SELECT *
FROM dbo.Customer
WHERE email = 'Loki.rollback@groceryshop.test';

-- Cancel the transaction.
ROLLBACK TRANSACTION;
GO -- sends query to server

-- Display the customer after rollback.
SELECT *
FROM dbo.Customer
WHERE email = 'Loki.rollback@groceryshop.test';
GO -- sends query to server


-- TRANSACTION 3: SAVEPOINT
-- Display the customer before the transaction.
SELECT *
FROM dbo.Customer
WHERE email = 'clint.savepoint@groceryshop.test';
GO -- sends query to server

-- Start the transaction.
BEGIN TRANSACTION;

-- Insert a new customer.
INSERT INTO dbo.Customer (first_name, last_name, email, phone)
VALUES ('Clint', 'Barton', 'clint.savepoint@groceryshop.test', '5145553003');

-- Create a savepoint.
SAVE TRANSACTION CustomerSavepoint;

-- Update the customer's phone number.
UPDATE dbo.Customer
SET phone = '5145553999'
WHERE email = 'clint.savepoint@groceryshop.test';

-- Display the updated phone number.
SELECT *
FROM dbo.Customer
WHERE email = 'clint.savepoint@groceryshop.test';

-- Undo the update by returning to the savepoint.
ROLLBACK TRANSACTION CustomerSavepoint;

-- Display the phone number after the savepoint rollback.
SELECT *
FROM dbo.Customer
WHERE email = 'clint.savepoint@groceryshop.test';

-- Commit the remaining transaction.
COMMIT TRANSACTION;
GO -- sends query to server

-- Display the final customer record.
SELECT *
FROM dbo.Customer
WHERE email = 'clint.savepoint@groceryshop.test';
GO -- sends query to server

-- TEST

--VIEWS

-- Display product details.
SELECT * FROM dbo.vw_ProductDetails;
GO -- sends query to server

-- Display current product prices.
SELECT * FROM dbo.vw_CurrentProductPrice;
GO -- sends query to server

-- Display active products.
SELECT * FROM dbo.vw_ActiveProducts;
GO -- sends query to server

-- Display sales by category.
SELECT * FROM dbo.vw_CategorySales;
GO -- sends query to server

-- Display the management reorder report.
SELECT * FROM dbo.vw_ManagementReorderReport;
GO -- sends query to server

-- Display organic products from Challenge A.
SELECT * FROM dbo.vw_OrganicCategoryA;
GO -- sends query to server

--SEQUENCE

-- Generate the next order reference number.
SELECT NEXT VALUE FOR dbo.OrderReferenceSequence AS OrderReferenceNumber;
GO -- sends query to server

-- Generate another order reference number.
SELECT NEXT VALUE FOR dbo.OrderReferenceSequence AS OrderReferenceNumber;
GO -- sends query to server

--INDEXE

-- Display indexes created for the Product table.
EXEC sp_helpindex 'dbo.Product';
GO -- sends query to server

-- Display indexes created for the Customer_Order table.
EXEC sp_helpindex 'dbo.Customer_Order';
GO -- sends query to server

-- Display indexes created for the Order_Item table.
EXEC sp_helpindex 'dbo.Order_Item';
GO -- sends query to server
