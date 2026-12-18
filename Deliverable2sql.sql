/*
Team name: VPN
Members: 
Quiblat, Vincent
Pannu, Pamjot Singh
Sabir, Nour Abderrahmane

team specific values were replaced with placeholders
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

CREATE SEQUENCE dbo.OrderReferenceSequence AS INT START WITH 10001 INCREMENT BY 1; -- first reference is 10001 and each next one adds 1
-- CUSTOMER_ORDER records a customer's order and its shipping address.
CREATE TABLE dbo.Customer_Order (
    order_id INT IDENTITY(1,1) CONSTRAINT PK_Customer_Order PRIMARY KEY, -- auto number primary key
    order_reference INT NOT NULL CONSTRAINT DF_Order_Reference DEFAULT (NEXT VALUE FOR dbo.OrderReferenceSequence), -- customer facing reference number filled by the sequence on every insert
    customer_id INT NOT NULL, -- required link to customer
    shipping_address_id INT NOT NULL, -- required link to shipping address
    order_date DATETIME2 NOT NULL CONSTRAINT DF_Order_Date DEFAULT (SYSDATETIME()), -- defaults to now
    order_status VARCHAR(20) NOT NULL, -- status of the order
    total_amount DECIMAL(10,2) NOT NULL, -- order total
    CONSTRAINT UQ_Order_Reference UNIQUE (order_reference), -- two orders can never share a reference number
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


--phase 3
/*
/*
Sorry diddin't knew where to put this. 
GROCERY_ORDER_RAW(
OrderID, OrderDate, OrderStatus,
CustomerID, CustomerFirstName, CustomerLastName, CustomerEmail,
AddressID, AddressType, Street, City, PostalCode,
ProductID, ProductName, BrandID, BrandName,
SubcategoryID, SubcategoryName, CategoryID, CategoryName,
SupplierID, SupplierName, SupplierProductCode,
UnitID, UnitName, IsOrganic,
CertificationID, CertificationBody, CertificationExpiryDate,
OriginCountryID, OriginCountryName,
Quantity, UnitPrice, DiscountAmount,
PromotionID, PromotionName, PromotionStartDate, PromotionEndDate,
PaymentID, PaymentMethod, PaymentAmount
)

-1  If I had to pick a key from the raw table it will be a composit key
(OrderID, ProductID). Because it says ProductID appears at
most once within an OrderID. So there can never be the sane pair. 
Alone they wont works because one order can have many product and one product
can be in the many orders. And they both hold info about other stuff.
For exemple with orderId we can get data about customers detail ect.

2- Twelve important functional dependencies using dependency notation.
(OrderID, ProductID) → Quantity, UnitPrice, DiscountAmount, PromotionID
OrderID → OrderDate, OrderStatus, CustomerID, AddressID, PaymentID
CustomerID → CustomerFirstName, CustomerLastName, CustomerEmail
(CustomerID, AddressID) → AddressType, Street, City, PostalCode
PaymentID → PaymentMethod, PaymentAmount
ProductID → ProductName, IsOrganic, BrandID, SubcategoryID, UnitID, OriginCountryID, CertificationID, SupplierID, SupplierProductCode

3- update anomaly occurs when the same data is repeated on multiple rows and
updating one without updating every one creates inconsitency and creates confilcts
in this table if one customer 25 places 60 orders and changes her email 
we will have to update all the 60 row if we miss one then the same personne will have
two different emails. This is dangerous because the database's data becaum unrelible.
Another explem of this can be with categoryName for the products if they change the dairy to dairy and eggs
then we will have to update all the one that wher in the dairy category and if 
we miss one it's the same problem.

insertion anomaly is when we can't add a new record because we 
are missing unrelated data that is required.
we can not had a new product without it have any sell do to the composit key
if we make a new deal with somone we wont be able to add them because there is no
orderID.  We also can't add a new supplier without having a is product on a order.

deleting anomaly is when we delete one thing it will delete somthing else that is
not rely related to it. 
If we have a new product with only one order and it gor canceled then
all the new info about that product is gone.If a customer just order once and it
got canceled then we loos the customer has well.

4-In the first normalization we have to make sure atomicity wiche mean one cell
has only hold one value. And repeating Group is when we use multiple row to
store one fact. 
The raw so far is alredy in 1nf becaus of the assumptions every cell only has one 
value inside so every column has atomic values and no repeating groups.

5- Partial dependencies happend with composit keys when a non key column dpends on the 
only part of that primary key instead of the whole key. 2nf requires every non-key
attribute to depend on the whole key.
Partial dependencies ; OrderID → OrderDate, OrderStatus, CustomerID, CustomerFirstName, CustomerLastName, CustomerEmail ect...
                       ProductID → SubcategoryID, SubcategoryName, CategoryID, CategoryName, BrandID, BrandName,ProductName, IsOrganic ect...  
Since the non-key values depends on thos pk whe will devide them into three table 
then all the non-key column will only depend on there pk respecting the 2nf
It will be ;
CUSTOMER_ORDER(OrderID(pk), OrderDate, OrderStatus, CustomerID, CustomerFirstName, CustomerLastName, CustomerEmail, AddressID, AddressType, Street, City, PostalCode, PaymentID, PaymentMethod, PaymentAmount)

PRODUCT(ProductID(pk), ProductName, IsOrganic, BrandID, BrandName, SubcategoryID, SubcategoryName, CategoryID, CategoryName, SupplierID, SupplierName, SupplierProductCode, UnitID, UnitName, CertificationID, CertificationBody, CertificationExpiryDate, OriginCountryID, OriginCountryName)

ORDER_LINE(OrderID(pk), ProductID(pk)), Quantity, UnitPrice, DiscountAmount, PromotionID, PromotionName, PromotionStartDate, PromotionEndDate)

-6Transitive dependencies occurs when a non=key column determines another non-key
column, creating a inderect chain of dependency from the pk
The reson why this is bad it's because when we create some stuff we still need
info about unrelated info and there can repeated data.
The customer's details depend on the customerId not on the orderID directly
the address detail depend on the the composit key of the customerId and addressId
not on the orderId directly
Payment details depent on paymentId

brand name depend on the brandID not the productId direclty
subcategoryName depend on the subcatId not on the productId direclty
ProductID → SubcategoryID → CategoryID → CategoryName
ProductID → SupplierID → SupplierName
ProductID → UnitID → UnitName
ProductID → CertificationID → CertificationBody, CertificationExpiryDate
ProductID → OriginCountryID → OriginCountryName
So what do we do we split them into small tables.
2NF relation	Split into
CUSTOMER_ORDER	CUSTOMER_ORDER, CUSTOMER, CUSTOMER_ADDRESS, PAYMENT
PRODUCT	        PRODUCT, BRAND, SUBCATEGORY, CATEGORY, SUPPLIER, UNIT_OF_MEASURE, CERTIFICATION, COUNTRY
ORDER_LINE	    ORDER_LINE, PROMOTION

7- Under this commend there are the final relation and all the table.
if there is just one pk the column depend only on the pk and nothing else but 
the pk cuz there is nothing else to depend on. If there was they were move to another
table. The composite key table will have there how comments. All the row depend on the key
alone.

8- The main difference is that we have more table because we have the actual
senorio and we have the Product_Price_History table, inventory table, payment_method
I think we sould make the addres add a new junction table cuz I did not think 
about the fact that custmoers can have more then one address and 1 address can have
more then one customers. But I am not sure how that will work.

*/

--Normaling into sub tables 
--

CREATE DATABASE GROCERY_ORDER_RAW;
USE GROCERY_ORDER_RAW;

CREATE TABLE CATEGORY (
    CategoryID    INT          NOT NULL,
    CategoryName  VARCHAR(100) NOT NULL,
    PRIMARY KEY (CategoryID) --pk 
);

CREATE TABLE BRAND (
    BrandID    INT          NOT NULL,
    BrandName  VARCHAR(100) NOT NULL,
    PRIMARY KEY (BrandID)--pk 
);

CREATE TABLE SUPPLIER (
    SupplierID    INT          NOT NULL,
    SupplierName  VARCHAR(150) NOT NULL,
    PRIMARY KEY (SupplierID)--pk 
);

CREATE TABLE UNIT_OF_MEASURE (
    UnitID    INT         NOT NULL,
    UnitName  VARCHAR(50) NOT NULL,
    PRIMARY KEY (UnitID)--pk 
);

CREATE TABLE COUNTRY (
    OriginCountryID    INT          NOT NULL,
    OriginCountryName  VARCHAR(100) NOT NULL,
    PRIMARY KEY (OriginCountryID)--pk 
);

CREATE TABLE CERTIFICATION (
    CertificationID          INT          NOT NULL,
    CertificationBody        VARCHAR(100) NOT NULL,
    CertificationExpiryDate  DATE         NOT NULL,
    PRIMARY KEY (CertificationID)--pk 
);

CREATE TABLE PROMOTION (
    PromotionID         INT          NOT NULL,
    PromotionName       VARCHAR(100) NOT NULL,
    PromotionStartDate  DATE         NOT NULL,
    PromotionEndDate    DATE         NOT NULL,
    PRIMARY KEY (PromotionID)--pk 
);

CREATE TABLE CUSTOMER (
    CustomerID         INT          NOT NULL, --addresses where moved to another table
    CustomerFirstName  VARCHAR(50)  NOT NULL,
    CustomerLastName   VARCHAR(50)  NOT NULL,
    CustomerEmail      VARCHAR(150) NOT NULL,
    PRIMARY KEY (CustomerID)--pk 
);

CREATE TABLE PAYMENT (
    PaymentID      INT           NOT NULL,
    PaymentMethod  VARCHAR(50)   NOT NULL,
    PaymentAmount  DECIMAL(10,2) NOT NULL,
    PRIMARY KEY (PaymentID)--pk 
);

CREATE TABLE SUBCATEGORY (
    SubcategoryID    INT          NOT NULL,
    SubcategoryName  VARCHAR(100) NOT NULL,
    CategoryID       INT          NOT NULL,
    PRIMARY KEY (SubcategoryID),--pk 
    FOREIGN KEY (CategoryID) REFERENCES CATEGORY (CategoryID)
);

CREATE TABLE CUSTOMER_ADDRESS (
    CustomerID   INT          NOT NULL,
    AddressID    INT          NOT NULL,
    AddressType  VARCHAR(20)  NOT NULL,
    Street       VARCHAR(150) NOT NULL,
    City         VARCHAR(80)  NOT NULL,
    PostalCode   VARCHAR(10)  NOT NULL,
    PRIMARY KEY (CustomerID, AddressID),--pk 
    FOREIGN KEY (CustomerID) REFERENCES CUSTOMER (CustomerID)
);

CREATE TABLE PRODUCT (
    ProductID            INT          NOT NULL,
    ProductName          VARCHAR(150) NOT NULL,
    IsOrganic            BIT          NOT NULL,
    SubcategoryID        INT          NOT NULL,
    UnitID               INT          NOT NULL,
    OriginCountryID      INT          NOT NULL,
    SupplierID           INT          NOT NULL,
    SupplierProductCode  VARCHAR(50)  NOT NULL,
    BrandID              INT          NULL,
    CertificationID      INT          NULL,
    PRIMARY KEY (ProductID),--pk 
    FOREIGN KEY (SubcategoryID)   REFERENCES SUBCATEGORY (SubcategoryID),
    FOREIGN KEY (UnitID)          REFERENCES UNIT_OF_MEASURE (UnitID),
    FOREIGN KEY (OriginCountryID) REFERENCES COUNTRY (OriginCountryID),
    FOREIGN KEY (SupplierID)      REFERENCES SUPPLIER (SupplierID),
    FOREIGN KEY (BrandID)         REFERENCES BRAND (BrandID),
    FOREIGN KEY (CertificationID) REFERENCES CERTIFICATION (CertificationID)
);

CREATE TABLE CUSTOMER_ORDER (
    OrderID      INT         NOT NULL,
    OrderDate    DATETIME    NOT NULL,
    OrderStatus  VARCHAR(20) NOT NULL,
    CustomerID   INT         NOT NULL,
    AddressID    INT         NOT NULL,
    PaymentID    INT         NOT NULL,
    PRIMARY KEY (OrderID),--pk 
    FOREIGN KEY (CustomerID) REFERENCES CUSTOMER (CustomerID),
    FOREIGN KEY (CustomerID, AddressID)
        REFERENCES CUSTOMER_ADDRESS (CustomerID, AddressID),
    FOREIGN KEY (PaymentID) REFERENCES PAYMENT (PaymentID)
);

CREATE TABLE ORDER_LINE (
    OrderID         INT           NOT NULL,--non of the column depend on other so no-key column can't depent on other no-key columns
    ProductID       INT           NOT NULL,--the all descripe somthing differently on there own
    Quantity        DECIMAL(10,3) NOT NULL,
    UnitPrice       DECIMAL(10,2) NOT NULL,
    DiscountAmount  DECIMAL(10,2) NOT NULL DEFAULT 0,
    PromotionID     INT           NULL,
    PRIMARY KEY (OrderID, ProductID),--all the values will need bothe of them to find the rest. Because alon thes pk dont have any info about the other columns
    FOREIGN KEY (OrderID)     REFERENCES CUSTOMER_ORDER (OrderID),
    FOREIGN KEY (ProductID)   REFERENCES PRODUCT (ProductID),
    FOREIGN KEY (PromotionID) REFERENCES PROMOTION (PromotionID)
);


*/

-- Phase 6 below


-- 8 categories (top of the Category > Subcategory hierarchy).
INSERT INTO dbo.Category (category_name) -- add these rows to the Category table
VALUES -- one parenthesised row per record, each with a note on what it represents
('Fruits'), -- id 1: fresh fruit and berries
('Vegetables'), -- id 2: leafy greens and root vegetables
('Bakery'), -- id 3: breads and pastries
('Dairy'), -- id 4: milk, cream, cheese and yogurt
('Beverages'), -- id 5: juices, water, coffee and tea
('Frozen Foods'), -- id 6: frozen meals and frozen vegetables
('Household'), -- id 7: cleaning supplies and paper goods
('Pantry'); -- id 8: grains, pasta and canned goods
GO -- sends query to server

-- 16 subcategories, two per category.
INSERT INTO dbo.Subcategory (subcategory_name, category_id) -- add these rows to the Subcategory table
VALUES -- one parenthesised row per record, each with a note on what it represents
('Fresh Fruit', 1), -- id 1: under Fruits
('Berries', 1), -- id 2: under Fruits
('Leafy Greens', 2), -- id 3: under Vegetables
('Root Vegetables', 2), -- id 4: under Vegetables
('Breads', 3), -- id 5: under Bakery
('Pastries', 3), -- id 6: under Bakery
('Milk and Cream', 4), -- id 7: under Dairy
('Cheese and Yogurt', 4), -- id 8: under Dairy
('Juices and Water', 5), -- id 9: under Beverages
('Coffee and Tea', 5), -- id 10: under Beverages
('Frozen Meals', 6), -- id 11: under Frozen Foods
('Frozen Vegetables', 6), -- id 12: under Frozen Foods
('Cleaning Supplies', 7), -- id 13: under Household
('Paper Goods', 7), -- id 14: under Household
('Grains and Pasta', 8), -- id 15: under Pantry
('Canned Goods', 8); -- id 16: under Pantry
GO -- sends query to server

-- 12 brands. Products with brand_id NULL are the unbranded edge case.
INSERT INTO dbo.Brand (brand_name) -- add these rows to the Brand table
VALUES -- one parenthesised row per record, each with a note on what it represents
('Fresh Choice'), -- id 1: store brand with the most active products
('GreenLeaf Organics'), -- id 2
('Sunrise Orchards'), -- id 3
('Northern Dairy Co'), -- id 4
('Golden Crust Bakery'), -- id 5
('Brew and Co'), -- id 6
('Pure Spring'), -- id 7
('Polar Bites'), -- id 8
('Bright Home'), -- id 9
('Terra Italia'), -- id 10
('Maple Valley'), -- id 11
('Casa Sol'); -- id 12
GO -- sends query to server

-- 7 units of measurement.
INSERT INTO dbo.Unit_Of_Measure (unit_name, unit_symbol) -- add these rows to the Unit_Of_Measure table
VALUES -- one parenthesised row per record, each with a note on what it represents
('Kilogram', 'kg'), -- id 1
('Litre', 'L'), -- id 2
('Each', 'ea'), -- id 3
('Pack', 'pk'), -- id 4
('Dozen', 'dz'), -- id 5
('Gram', 'g'), -- id 6
('Millilitre', 'mL'); -- id 7
GO -- sends query to server

-- 7 countries of origin.
INSERT INTO dbo.Country (country_name, iso_code) -- add these rows to the Country table
VALUES -- one parenthesised row per record, each with a note on what it represents
('Canada', 'CA'), -- id 1
('United States', 'US'), -- id 2
('Mexico', 'MX'), -- id 3
('Spain', 'ES'), -- id 4
('Italy', 'IT'), -- id 5
('France', 'FR'), -- id 6
('Chile', 'CL'); -- id 7
GO -- sends query to server

-- 8 organic certifications: 6 valid and 2 expired.
INSERT INTO dbo.Organic_Certification (certifying_body, certificate_number, issue_date, expiry_date) -- add these rows to the Organic_Certification table
VALUES -- one parenthesised row per record, each with a note on what it represents
('Ecocert Canada', 'EC-CA-2024-0101', '2024-03-01', '2027-02-28'), -- id 1: valid through 2027-02-28
('Pro-Cert Organic Systems', 'PC-2024-0452', '2024-06-15', '2027-06-14'), -- id 2: valid through 2027-06-14
('OCIA International', 'OC-2025-0033', '2025-01-10', '2028-01-09'), -- id 3: valid through 2028-01-09
('USDA National Organic Program', 'US-NOP-2025-8821', '2025-02-01', '2028-01-31'), -- id 4: valid through 2028-01-31
('EU Organic Control Body', 'EU-ES-2025-1207', '2025-04-20', '2028-04-19'), -- id 5: valid through 2028-04-19
('Quality Assurance International', 'QAI-2024-7790', '2024-09-01', '2027-08-31'), -- id 6: valid through 2027-08-31
('Ecocert Canada', 'EC-CA-2022-0877', '2022-05-01', '2025-12-31'), -- id 7: EXPIRED before any plausible check date
('Pro-Cert Organic Systems', 'PC-2023-0219', '2023-03-15', '2026-05-31'); -- id 8: EXPIRED before any plausible check date
GO -- sends query to server

-- 9 suppliers (one inactive, one active with no active product).
INSERT INTO dbo.Supplier (supplier_name, contact_email, phone, is_active) -- add these rows to the Supplier table
VALUES -- one parenthesised row per record, each with a note on what it represents
('Valley Fresh Distributors', 'orders@valleyfresh.test', '514-555-0201', 1), -- id 1
('Northern Dairy Wholesale', 'sales@northerndairy.test', '514-555-0202', 1), -- id 2
('Golden Harvest Foods', 'info@goldenharvest.test', '514-555-0203', 1), -- id 3
('Pacific Beverage Group', 'orders@pacificbev.test', '604-555-0204', 1), -- id 4
('FrostLine Logistics', 'dispatch@frostline.test', '450-555-0205', 1), -- id 5
('CleanHome Supply Co', 'sales@cleanhome.test', '514-555-0206', 1), -- id 6
('Mediterranean Imports Ltd', 'import@medimports.test', '438-555-0207', 1), -- id 7
('Maple Leaf Wholesale', 'contact@mapleleafws.test', NULL, 1), -- id 8: active but supplies only discontinued products, no phone on file
('Old Mill Traders', 'info@oldmill.test', '819-555-0209', 0); -- id 9: INACTIVE supplier
GO -- sends query to server

-- 5 payment methods.
INSERT INTO dbo.Payment_Method (method_name) -- add these rows to the Payment_Method table
VALUES -- one parenthesised row per record, each with a note on what it represents
('Credit Card'), -- id 1
('Debit Card'), -- id 2
('PayPal'), -- id 3
('Apple Pay'), -- id 4
('Gift Card'); -- id 5
GO -- sends query to server

-- 20 customers. Customers 17 to 20 never complete an order.
INSERT INTO dbo.Customer (first_name, last_name, email, phone) -- add these rows to the Customer table
VALUES -- one parenthesised row per record, each with a note on what it represents
('Amelie', 'Tremblay', 'amelie.tremblay@mailbox.test', '514-555-0101'), -- id 1
('Marc-Andre', 'Gagnon', 'marc-andre.gagnon@mailbox.test', '514-555-0102'), -- id 2
('Sophie', 'Lavoie', 'sophie.lavoie@mailbox.test', '514-555-0103'), -- id 3
('Liam', 'Roy', 'liam.roy@mailbox.test', '438-555-0104'), -- id 4
('Chloe', 'Bouchard', 'chloe.bouchard@mailbox.test', '514-555-0105'), -- id 5
('Noah', 'Fortin', 'noah.fortin@mailbox.test', NULL), -- id 6
('Emma', 'Gauthier', 'emma.gauthier@mailbox.test', '450-555-0107'), -- id 7
('Lucas', 'Morin', 'lucas.morin@mailbox.test', '514-555-0108'), -- id 8
('Olivia', 'Pelletier', 'olivia.pelletier@mailbox.test', '438-555-0109'), -- id 9
('Ethan', 'Cote', 'ethan.cote@mailbox.test', '514-555-0110'), -- id 10
('Camille', 'Bergeron', 'camille.bergeron@mailbox.test', '450-555-0111'), -- id 11
('Julien', 'Leblanc', 'julien.leblanc@mailbox.test', NULL), -- id 12
('Maya', 'Singh', 'maya.singh@mailbox.test', '514-555-0113'), -- id 13
('Daniel', 'Nguyen', 'daniel.nguyen@mailbox.test', '438-555-0114'), -- id 14
('Fatima', 'Haddad', 'fatima.haddad@mailbox.test', '514-555-0115'), -- id 15
('Victor', 'Petrov', 'victor.petrov@mailbox.test', '514-555-0116'), -- id 16
('Isabelle', 'Fournier', 'isabelle.fournier@mailbox.test', '418-555-0117'), -- id 17: NO completed order (edge case)
('Hugo', 'Lefebvre', 'hugo.lefebvre@mailbox.test', '819-555-0118'), -- id 18: NO completed order (edge case)
('Zoe', 'Campbell', 'zoe.campbell@mailbox.test', '613-555-0119'), -- id 19: NO completed order (edge case)
('Samir', 'Khan', 'samir.khan@mailbox.test', '514-555-0120'); -- id 20: NO completed order (edge case)
GO -- sends query to server

-- 28 addresses; customers 1,3,5,7,9,11,13,15 each have two.
INSERT INTO dbo.Customer_Address (customer_id, address_type, street, city, province, postal_code, is_default) -- add these rows to the Customer_Address table
VALUES -- one parenthesised row per record, each with a note on what it represents
(1, 'Home', '1250 Rue Saint-Denis', 'Montreal', 'QC', 'H2X 3K8', 1), -- id 1: customer 1 default address
(1, 'Work', '800 Boulevard De Maisonneuve Est', 'Montreal', 'QC', 'H2L 4L8', 0), -- id 2: customer 1 second address
(2, 'Home', '455 Rue Sherbrooke Ouest', 'Montreal', 'QC', 'H3A 1B6', 1), -- id 3: customer 2 default address
(3, 'Home', '72 Avenue du Parc', 'Montreal', 'QC', 'H2W 1S2', 1), -- id 4: customer 3 default address
(3, 'Work', '2020 Rue University', 'Montreal', 'QC', 'H3A 2A5', 0), -- id 5: customer 3 second address
(4, 'Home', '3300 Rue Jean-Talon Est', 'Montreal', 'QC', 'H1Z 1A1', 1), -- id 6: customer 4 default address
(5, 'Home', '915 Rue Saint-Laurent', 'Montreal', 'QC', 'H2Z 1J5', 1), -- id 7: customer 5 default address
(5, 'Work', '1 Place Ville Marie', 'Montreal', 'QC', 'H3B 2B5', 0), -- id 8: customer 5 second address
(6, 'Home', '88 Rue Notre-Dame Ouest', 'Montreal', 'QC', 'H2Y 1S5', 1), -- id 9: customer 6 default address
(7, 'Home', '410 Boulevard Curé-Labelle', 'Laval', 'QC', 'H7V 2S7', 1), -- id 10: customer 7 default address
(7, 'Other', '25 Rue de la Gare', 'Laval', 'QC', 'H7G 4Z3', 0), -- id 11: customer 7 second address
(8, 'Home', '640 Rue Principale', 'Longueuil', 'QC', 'J4K 1H9', 1), -- id 12: customer 8 default address
(9, 'Home', '1180 Chemin Chambly', 'Longueuil', 'QC', 'J4H 3M6', 1), -- id 13: customer 9 default address
(9, 'Work', '300 Rue Saint-Charles', 'Longueuil', 'QC', 'J4H 1C4', 0), -- id 14: customer 9 second address
(10, 'Home', '57 Rue Beaubien Est', 'Montreal', 'QC', 'H2S 1R4', 1), -- id 15: customer 10 default address
(11, 'Home', '2301 Avenue Papineau', 'Montreal', 'QC', 'H2K 4J7', 1), -- id 16: customer 11 default address
(11, 'Other', '14 Rue Fleury Ouest', 'Montreal', 'QC', 'H3L 1S3', 0), -- id 17: customer 11 second address
(12, 'Home', '770 Rue Bélanger', 'Montreal', 'QC', 'H2S 1G4', 1), -- id 18: customer 12 default address
(13, 'Home', '1999 Boulevard Saint-Joseph', 'Montreal', 'QC', 'H2H 1E1', 1), -- id 19: customer 13 default address
(13, 'Work', '500 Rue Sainte-Catherine Ouest', 'Montreal', 'QC', 'H3B 1B7', 0), -- id 20: customer 13 second address
(14, 'Home', '63 Rue Jarry Est', 'Montreal', 'QC', 'H2P 1S9', 1), -- id 21: customer 14 default address
(15, 'Home', '1412 Rue Ontario Est', 'Montreal', 'QC', 'H2L 1S4', 1), -- id 22: customer 15 default address
(15, 'Other', '75 Avenue Laurier Ouest', 'Montreal', 'QC', 'H2T 2N2', 0), -- id 23: customer 15 second address
(16, 'Home', '208 Rue Saint-Jean', 'Quebec City', 'QC', 'G1R 1N5', 1), -- id 24: customer 16 default address
(17, 'Home', '35 Rue Saint-Louis', 'Quebec City', 'QC', 'G1R 3Z2', 1), -- id 25: customer 17 default address
(18, 'Home', '120 Rue Wellington', 'Gatineau', 'QC', 'J8X 2J1', 1), -- id 26: customer 18 default address
(19, 'Home', '55 Rue Bank', 'Ottawa', 'ON', 'K1P 5N2', 1), -- id 27: customer 19 default address
(20, 'Home', '9 Rue du Pont', 'Montreal', 'QC', 'H4C 2N1', 1); -- id 28: customer 20 default address
GO -- sends query to server

-- 7 promotions: 3 expired, 3 current (from Sept 15 2026 to 2027) and 1 future.
INSERT INTO dbo.Promotion (promotion_name, discount_type, discount_value, start_date, end_date) -- add these rows to the Promotion table
VALUES -- one parenthesised row per record, each with a note on what it represents
('Winter Fresh Produce Sale', 'PERCENT', '15.00', '2026-01-05', '2026-02-28'), -- id 1: expired
('Spring Bakery Special', 'PERCENT', '10.00', '2026-03-15', '2026-05-15'), -- id 2: expired
('Summer Beverage Blowout', 'AMOUNT', '2.00', '2026-06-01', '2026-08-31'), -- id 3: expired
('Back to School Dairy Deal', 'PERCENT', '12.00', '2026-09-01', '2027-06-30'), -- id 4: current
('Frozen Favourites', 'AMOUNT', '3.00', '2026-10-01', '2027-03-31'), -- id 5: current
('Pantry Stock-Up', 'PERCENT', '8.00', '2026-09-15', '2027-03-31'), -- id 6: current
('New Year Household Refresh', 'PERCENT', '20.00', '2027-01-02', '2027-01-31'); -- id 7: future
GO -- sends query to server

-- 45 products (2 inactive, 12 organic, 5 unbranded).
INSERT INTO dbo.Product (product_name, sku, is_organic, is_active, subcategory_id, unit_id, country_id, brand_id, certification_id) -- add these rows to the Product table
VALUES -- one parenthesised row per record, each with a note on what it represents
('Gala Apples', 'FRU-001', 0, 1, 1, 1, 1, 1, NULL), -- id 1: branded store-brand apples
('Organic Gala Apples', 'FRU-002', 1, 1, 1, 1, 1, 2, 1), -- id 2: certified organic
('Cavendish Bananas', 'FRU-003', 0, 1, 1, 1, 3, NULL, NULL), -- id 3: unbranded
('Organic Bananas', 'FRU-004', 1, 1, 1, 1, 3, 2, 4), -- id 4: certified organic, from Mexico
('Navel Oranges', 'FRU-005', 0, 1, 1, 1, 4, 3, NULL), -- id 5: from Spain
('Strawberries 454g', 'FRU-006', 0, 1, 2, 4, 2, 3, NULL), -- id 6: non organic berries
('Organic Blueberries 170g', 'FRU-007', 1, 1, 2, 4, 1, 2, NULL), -- id 7: organic with NO certification, only in a cancelled order
('Raspberries 170g', 'FRU-008', 0, 0, 2, 4, 7, 3, NULL), -- id 8: INACTIVE, discontinued 2026-07-31
('Baby Spinach 312g', 'VEG-001', 0, 1, 3, 4, 2, 1, NULL), -- id 9: non organic greens
('Organic Baby Spinach 312g', 'VEG-002', 1, 1, 3, 4, 1, 2, 2), -- id 10: certified organic
('Romaine Hearts 3 Pack', 'VEG-003', 0, 1, 3, 4, 2, NULL, NULL), -- id 11: unbranded, never purchased
('Carrots 1kg', 'VEG-004', 0, 1, 4, 1, 1, 1, NULL), -- id 12: non organic roots
('Organic Carrots 1kg', 'VEG-005', 1, 1, 4, 1, 1, 2, 2), -- id 13: certified organic
('Yellow Onions 1kg', 'VEG-006', 0, 1, 4, 1, 1, NULL, NULL), -- id 14: unbranded
('Whole Wheat Bread', 'BAK-001', 0, 1, 5, 3, 1, 5, NULL), -- id 15: sold by two suppliers
('Organic Sourdough Loaf', 'BAK-002', 1, 1, 5, 3, 1, 5, 3), -- id 16: certified organic
('Baguette', 'BAK-003', 0, 1, 5, 3, 6, NULL, NULL), -- id 17: unbranded, only in a pending order
('Butter Croissants 6 Pack', 'BAK-004', 0, 1, 6, 4, 6, 5, NULL), -- id 18: from France
('Blueberry Muffins 4 Pack', 'BAK-005', 0, 1, 6, 4, 1, 1, NULL), -- id 19: store brand
('Organic Cinnamon Rolls 4 Pack', 'BAK-006', 1, 1, 6, 4, 1, 5, 7), -- id 20: organic with EXPIRED certification
('2 Percent Milk 2L', 'DAI-001', 0, 1, 7, 2, 1, 4, NULL), -- id 21: below reorder level
('Organic Whole Milk 2L', 'DAI-002', 1, 1, 7, 2, 1, 4, 1), -- id 22: certified organic
('Whipping Cream 473mL', 'DAI-003', 0, 1, 7, 7, 1, 4, NULL), -- id 23: only in a cancelled order
('Old Cheddar Cheese 400g', 'DAI-004', 0, 1, 8, 6, 1, 11, NULL), -- id 24: three price rows
('Greek Yogurt Plain 750g', 'DAI-005', 0, 1, 8, 6, 1, 1, NULL), -- id 25: sold by two suppliers
('Parmigiano Reggiano 200g', 'DAI-006', 0, 1, 8, 6, 5, NULL, NULL), -- id 26: unbranded import, two suppliers
('Orange Juice 1.75L', 'BEV-001', 0, 1, 9, 2, 2, 3, NULL), -- id 27: non organic juice
('Organic Apple Juice 1L', 'BEV-002', 1, 1, 9, 2, 1, 2, 6), -- id 28: certified organic
('Sparkling Water 12 Pack', 'BEV-003', 0, 1, 9, 4, 1, 7, NULL), -- id 29: water
('Ground Coffee Dark Roast 340g', 'BEV-004', 0, 1, 10, 6, 3, 6, NULL), -- id 30: below reorder level
('Organic Fair Trade Coffee Beans 340g', 'BEV-005', 1, 1, 10, 6, 3, 6, 4), -- id 31: certified organic, from Mexico
('Green Tea Bags 20 Count', 'BEV-006', 0, 1, 10, 4, 1, 6, NULL), -- id 32: never purchased
('Cranberry Juice 1.5L', 'BEV-007', 0, 0, 9, 2, 2, 3, NULL), -- id 33: INACTIVE, discontinued 2026-07-31
('Cheese Lasagna 1kg', 'FRZ-001', 0, 1, 11, 6, 5, 8, NULL), -- id 34: two suppliers
('Chicken Pot Pie 2 Pack', 'FRZ-002', 0, 1, 11, 4, 1, 8, NULL), -- id 35: exactly at reorder level
('Frozen Peas 750g', 'FRZ-003', 0, 1, 12, 6, 1, 1, NULL), -- id 36: only in an unpaid order
('Organic Frozen Berry Mix 600g', 'FRZ-004', 1, 1, 12, 6, 7, 2, 5), -- id 37: certified organic, from Chile
('Dish Soap 740mL', 'HOU-001', 0, 1, 13, 7, 1, 9, NULL), -- id 38: household
('All Purpose Cleaner 946mL', 'HOU-002', 0, 1, 13, 7, 2, 9, NULL), -- id 39: never purchased
('Paper Towels 6 Roll', 'HOU-003', 0, 1, 14, 4, 1, 1, NULL), -- id 40: household
('Facial Tissue 3 Box', 'HOU-004', 0, 1, 14, 4, 2, 1, NULL), -- id 41: household
('Spaghetti 500g', 'PAN-001', 0, 1, 15, 6, 5, 10, NULL), -- id 42: two suppliers
('Organic Penne Pasta 500g', 'PAN-002', 1, 1, 15, 6, 5, 10, 8), -- id 43: organic with EXPIRED certification, never purchased
('Black Beans 540mL', 'PAN-003', 0, 1, 16, 7, 3, 12, NULL), -- id 44: below reorder level
('Diced Tomatoes 796mL', 'PAN-004', 0, 1, 16, 7, 1, 11, NULL); -- id 45: never purchased
GO -- sends query to server

-- 52 supplier-product rows. Products 5, 15, 25, 26, 33, 34 and 42 have two suppliers.
INSERT INTO dbo.Supplier_Product (supplier_id, product_id, supplier_sku, supplier_price, lead_time_days, min_order_qty) -- add these rows to the Supplier_Product table
VALUES -- one parenthesised row per record, each with a note on what it represents
(1, 1, 'VFD-001', '3.14', 3, 12), -- Valley Fresh Distributors supplies product 1
(1, 2, 'VFD-002', '4.15', 4, 18), -- Valley Fresh Distributors supplies product 2
(1, 3, 'VFD-003', '1.41', 5, 24), -- Valley Fresh Distributors supplies product 3
(1, 4, 'VFD-004', '1.94', 6, 30), -- Valley Fresh Distributors supplies product 4
(1, 5, 'VFD-005', '3.59', 1, 6), -- Valley Fresh Distributors supplies product 5
(1, 6, 'VFD-006', '3.62', 2, 12), -- Valley Fresh Distributors supplies product 6
(1, 7, 'VFD-007', '4.19', 3, 18), -- Valley Fresh Distributors supplies product 7
(1, 9, 'VFD-009', '3.04', 5, 30), -- Valley Fresh Distributors supplies product 9
(1, 10, 'VFD-010', '4.07', 6, 6), -- Valley Fresh Distributors supplies product 10
(1, 11, 'VFD-011', '2.47', 1, 12), -- Valley Fresh Distributors supplies product 11
(1, 12, 'VFD-012', '1.72', 2, 18), -- Valley Fresh Distributors supplies product 12
(1, 13, 'VFD-013', '2.07', 3, 24), -- Valley Fresh Distributors supplies product 13
(1, 14, 'VFD-014', '2.44', 4, 30), -- Valley Fresh Distributors supplies product 14
(2, 21, 'NDW-021', '3.63', 6, 12), -- Northern Dairy Wholesale supplies product 21
(2, 22, 'NDW-022', '4.47', 1, 18), -- Northern Dairy Wholesale supplies product 22
(2, 23, 'NDW-023', '3.05', 2, 24), -- Northern Dairy Wholesale supplies product 23
(2, 24, 'NDW-024', '5.84', 3, 30), -- Northern Dairy Wholesale supplies product 24
(2, 25, 'NDW-025', '4.67', 4, 6), -- Northern Dairy Wholesale supplies product 25
(2, 26, 'NDW-026', '6.59', 5, 12), -- Northern Dairy Wholesale supplies product 26
(3, 15, 'GHF-015', '2.65', 1, 6), -- Golden Harvest Foods supplies product 15
(3, 16, 'GHF-016', '4.15', 2, 12), -- Golden Harvest Foods supplies product 16
(3, 17, 'GHF-017', '2.12', 3, 18), -- Golden Harvest Foods supplies product 17
(3, 18, 'GHF-018', '3.89', 4, 24), -- Golden Harvest Foods supplies product 18
(3, 19, 'GHF-019', '3.59', 5, 30), -- Golden Harvest Foods supplies product 19
(3, 20, 'GHF-020', '4.94', 6, 6), -- Golden Harvest Foods supplies product 20
(3, 42, 'GHF-042', '1.59', 4, 18), -- Golden Harvest Foods supplies product 42
(3, 44, 'GHF-044', '1.29', 6, 30), -- Golden Harvest Foods supplies product 44
(3, 45, 'GHF-045', '2.15', 1, 6), -- Golden Harvest Foods supplies product 45
(4, 27, 'PBG-027', '3.95', 2, 18), -- Pacific Beverage Group supplies product 27
(4, 28, 'PBG-028', '3.59', 3, 24), -- Pacific Beverage Group supplies product 28
(4, 29, 'PBG-029', '4.01', 4, 30), -- Pacific Beverage Group supplies product 29
(4, 30, 'PBG-030', '7.92', 5, 6), -- Pacific Beverage Group supplies product 30
(4, 31, 'PBG-031', '10.19', 6, 12), -- Pacific Beverage Group supplies product 31
(4, 32, 'PBG-032', '2.78', 1, 18), -- Pacific Beverage Group supplies product 32
(4, 33, 'PBG-033', '3.44', 2, 24), -- Pacific Beverage Group supplies product 33
(5, 34, 'FLL-034', '7.25', 4, 30), -- FrostLine Logistics supplies product 34
(5, 35, 'FLL-035', '5.69', 5, 6), -- FrostLine Logistics supplies product 35
(5, 36, 'FLL-036', '2.20', 6, 12), -- FrostLine Logistics supplies product 36
(5, 37, 'FLL-037', '4.87', 1, 18), -- FrostLine Logistics supplies product 37
(6, 38, 'CHS-038', '2.83', 3, 24), -- CleanHome Supply Co supplies product 38
(6, 39, 'CHS-039', '3.57', 4, 30), -- CleanHome Supply Co supplies product 39
(6, 40, 'CHS-040', '6.47', 5, 6), -- CleanHome Supply Co supplies product 40
(6, 41, 'CHS-041', '3.95', 6, 12), -- CleanHome Supply Co supplies product 41
(7, 5, 'MIL-005', '3.19', 11, 6), -- Mediterranean Imports Ltd supplies product 5
(7, 26, 'MIL-026', '6.79', 8, 12), -- Mediterranean Imports Ltd supplies product 26
(7, 34, 'MIL-034', '7.91', 8, 30), -- Mediterranean Imports Ltd supplies product 34
(7, 42, 'MIL-042', '1.57', 8, 18), -- Mediterranean Imports Ltd supplies product 42
(7, 43, 'MIL-043', '2.79', 9, 24), -- Mediterranean Imports Ltd supplies product 43
(8, 8, 'MLW-008', '3.71', 5, 24), -- Maple Leaf Wholesale supplies product 8
(8, 33, 'MLW-033', '3.39', 6, 24), -- Maple Leaf Wholesale supplies product 33
(9, 15, 'OMT-015', '2.35', 1, 6), -- Old Mill Traders supplies product 15
(9, 25, 'OMT-025', '4.35', 5, 6); -- Old Mill Traders supplies product 25
GO -- sends query to server

-- 36 product promotion rows.
INSERT INTO dbo.Product_Promotion (promotion_id, product_id) -- add these rows to the Product_Promotion table
VALUES -- one parenthesised row per record, each with a note on what it represents
(1, 1), -- promotion 1 covers product 1
(1, 2), -- promotion 1 covers product 2
(1, 3), -- promotion 1 covers product 3
(1, 4), -- promotion 1 covers product 4
(1, 9), -- promotion 1 covers product 9
(1, 12), -- promotion 1 covers product 12
(1, 13), -- promotion 1 covers product 13
(2, 15), -- promotion 2 covers product 15
(2, 16), -- promotion 2 covers product 16
(2, 18), -- promotion 2 covers product 18
(2, 19), -- promotion 2 covers product 19
(2, 20), -- promotion 2 covers product 20
(3, 27), -- promotion 3 covers product 27
(3, 28), -- promotion 3 covers product 28
(3, 29), -- promotion 3 covers product 29
(3, 30), -- promotion 3 covers product 30
(3, 31), -- promotion 3 covers product 31
(3, 32), -- promotion 3 covers product 32
(3, 33), -- promotion 3 covers product 33
(4, 21), -- promotion 4 covers product 21
(4, 22), -- promotion 4 covers product 22
(4, 24), -- promotion 4 covers product 24
(4, 25), -- promotion 4 covers product 25
(4, 26), -- promotion 4 covers product 26
(5, 34), -- promotion 5 covers product 34
(5, 35), -- promotion 5 covers product 35
(5, 36), -- promotion 5 covers product 36
(5, 37), -- promotion 5 covers product 37
(6, 42), -- promotion 6 covers product 42
(6, 43), -- promotion 6 covers product 43
(6, 44), -- promotion 6 covers product 44
(6, 45), -- promotion 6 covers product 45
(7, 38), -- promotion 7 covers product 38
(7, 39), -- promotion 7 covers product 39
(7, 40), -- promotion 7 covers product 40
(7, 41); -- promotion 7 covers product 41
GO -- sends query to server

-- 60 price history rows. effective_to NULL marks the current price; products 8 and 33 are closed because they are discontinued.
INSERT INTO dbo.Product_Price_History (product_id, effective_from, selling_price, effective_to) -- add these rows to the Product_Price_History table
VALUES -- one parenthesised row per record, each with a note on what it represents
(1, '2025-09-01', '3.99', '2026-05-31'), -- closed price period
(1, '2026-06-01', '4.49', NULL), -- current price
(2, '2025-09-01', '5.99', '2026-05-31'), -- closed price period
(2, '2026-06-01', '6.49', NULL), -- current price
(3, '2025-09-01', '1.99', NULL), -- current price
(4, '2025-09-01', '2.99', NULL), -- current price
(5, '2025-09-01', '3.99', '2026-02-28'), -- closed price period
(5, '2026-03-01', '4.49', '2026-08-31'), -- closed price period
(5, '2026-09-01', '4.99', NULL), -- current price
(6, '2025-09-01', '4.99', '2026-04-30'), -- closed price period
(6, '2026-05-01', '5.49', NULL), -- current price
(7, '2025-09-01', '6.99', NULL), -- current price
(8, '2025-09-01', '5.99', '2026-07-31'), -- closed price period
(9, '2025-09-01', '4.49', '2026-06-30'), -- closed price period
(9, '2026-07-01', '4.99', NULL), -- current price
(10, '2025-09-01', '5.99', NULL), -- current price
(11, '2025-09-01', '3.99', NULL), -- current price
(12, '2025-09-01', '2.49', NULL), -- current price
(13, '2025-09-01', '3.29', NULL), -- current price
(14, '2025-09-01', '3.49', NULL), -- current price
(15, '2025-09-01', '3.49', '2026-05-31'), -- closed price period
(15, '2026-06-01', '3.79', NULL), -- current price
(16, '2025-09-01', '6.49', NULL), -- current price
(17, '2025-09-01', '2.99', NULL), -- current price
(18, '2025-09-01', '5.99', NULL), -- current price
(19, '2025-09-01', '4.99', NULL), -- current price
(20, '2025-09-01', '7.49', NULL), -- current price
(21, '2025-09-01', '4.79', '2026-06-30'), -- closed price period
(21, '2026-07-01', '5.19', NULL), -- current price
(22, '2025-09-01', '6.99', NULL), -- current price
(23, '2025-09-01', '4.29', NULL), -- current price
(24, '2025-09-01', '7.99', '2026-03-31'), -- closed price period
(24, '2026-04-01', '8.49', '2026-08-31'), -- closed price period
(24, '2026-09-01', '8.99', NULL), -- current price
(25, '2025-09-01', '6.49', NULL), -- current price
(26, '2025-09-01', '9.99', NULL), -- current price
(27, '2025-09-01', '5.49', '2026-05-31'), -- closed price period
(27, '2026-06-01', '5.99', NULL), -- current price
(28, '2025-09-01', '5.99', NULL), -- current price
(29, '2025-09-01', '5.99', NULL), -- current price
(30, '2025-09-01', '11.99', '2026-07-31'), -- closed price period
(30, '2026-08-01', '12.99', NULL), -- current price
(31, '2025-09-01', '14.99', NULL), -- current price
(32, '2025-09-01', '4.49', NULL), -- current price
(33, '2025-09-01', '4.99', '2026-07-31'), -- closed price period
(34, '2025-09-01', '10.99', NULL), -- current price
(35, '2025-09-01', '8.99', '2026-04-30'), -- closed price period
(35, '2026-05-01', '9.49', NULL), -- current price
(36, '2025-09-01', '3.29', NULL), -- current price
(37, '2025-09-01', '7.99', NULL), -- current price
(38, '2025-09-01', '3.99', NULL), -- current price
(39, '2025-09-01', '4.99', '2026-05-31'), -- closed price period
(39, '2026-06-01', '5.49', NULL), -- current price
(40, '2025-09-01', '8.99', NULL), -- current price
(41, '2025-09-01', '5.99', NULL), -- current price
(42, '2025-09-01', '2.49', NULL), -- current price
(43, '2025-09-01', '3.99', NULL), -- current price
(44, '2025-09-01', '1.99', NULL), -- current price
(45, '2025-09-01', '2.79', '2026-07-31'), -- closed price period
(45, '2026-08-01', '2.99', NULL); -- current price
GO -- sends query to server

-- 45 inventory rows, exactly one per product; 6 active products are at or below reorder level.
INSERT INTO dbo.Inventory (product_id, quantity_on_hand, reorder_level, reorder_quantity, last_restock_date, preferred_supplier_id, last_supplier_id) -- add these rows to the Inventory table
VALUES -- one parenthesised row per record, each with a note on what it represents
(1, 60, 25, 80, '2026-11-10', 1, 1), -- product 1: stock above reorder level
(2, 35, 15, 40, '2026-11-08', 1, 1), -- product 2: stock above reorder level
(3, 12, 20, 60, '2026-11-05', 1, 1), -- product 3: AT/BELOW reorder level
(4, 28, 15, 40, '2026-11-05', 1, 1), -- product 4: stock above reorder level
(5, 45, 20, 50, '2026-11-10', 1, 7), -- product 5: stock above reorder level
(6, 30, 15, 40, '2026-11-12', 1, 1), -- product 6: stock above reorder level
(7, 22, 10, 30, '2026-10-28', 1, 1), -- product 7: stock above reorder level
(8, 4, 0, 1, '2026-07-25', 8, 8), -- product 8: discontinued leftover stock
(9, 40, 20, 50, '2026-11-10', 1, 1), -- product 9: stock above reorder level
(10, 25, 12, 30, '2026-11-08', 1, 1), -- product 10: stock above reorder level
(11, 33, 15, 40, NULL, NULL, NULL), -- product 11: stock above reorder level (never restocked, no supplier recorded)
(12, 5, 20, 60, '2026-10-30', 1, 1), -- product 12: AT/BELOW reorder level
(13, 30, 15, 40, '2026-11-08', 1, 1), -- product 13: stock above reorder level
(14, 50, 25, 60, '2026-11-01', 1, 1), -- product 14: stock above reorder level
(15, 38, 20, 50, '2026-11-11', 3, 3), -- product 15: stock above reorder level
(16, 14, 8, 20, '2026-11-09', 3, 3), -- product 16: stock above reorder level
(17, 18, 10, 24, '2026-11-09', 3, 3), -- product 17: stock above reorder level
(18, 26, 12, 30, '2026-11-11', 3, 3), -- product 18: stock above reorder level
(19, 20, 10, 24, '2026-11-11', 3, 3), -- product 19: stock above reorder level
(20, 10, 6, 12, '2026-11-02', 3, 3), -- product 20: stock above reorder level
(21, 18, 25, 60, '2026-11-06', 2, 2), -- product 21: AT/BELOW reorder level
(22, 20, 10, 30, '2026-11-06', 2, 2), -- product 22: stock above reorder level
(23, 24, 10, 24, '2026-11-06', 2, 2), -- product 23: stock above reorder level
(24, 30, 12, 36, '2026-11-04', 2, 2), -- product 24: stock above reorder level
(25, 28, 12, 36, '2026-11-04', 2, 2), -- product 25: stock above reorder level
(26, 16, 8, 20, '2026-10-29', 2, 7), -- product 26: stock above reorder level
(27, 40, 20, 48, '2026-11-07', 4, 4), -- product 27: stock above reorder level
(28, 22, 10, 24, '2026-11-07', 4, 4), -- product 28: stock above reorder level
(29, 36, 18, 48, '2026-11-07', 4, 4), -- product 29: stock above reorder level
(30, 8, 10, 24, '2026-10-20', 4, 4), -- product 30: AT/BELOW reorder level
(31, 15, 8, 20, '2026-10-20', 4, 4), -- product 31: stock above reorder level
(32, 44, 20, 48, '2026-11-07', 4, 4), -- product 32: stock above reorder level
(33, 6, 0, 1, '2026-07-20', 4, 8), -- product 33: discontinued leftover stock
(34, 25, 12, 30, '2026-11-02', 5, 7), -- product 34: stock above reorder level
(35, 15, 15, 30, '2026-11-02', 5, 5), -- product 35: AT/BELOW reorder level
(36, 40, 20, 48, '2026-11-02', 5, 5), -- product 36: stock above reorder level
(37, 18, 10, 24, '2026-11-02', 5, 5), -- product 37: stock above reorder level
(38, 42, 20, 48, '2026-10-25', 6, 6), -- product 38: stock above reorder level
(39, 35, 15, 40, NULL, NULL, NULL), -- product 39: stock above reorder level (never restocked, no supplier recorded)
(40, 30, 15, 36, '2026-10-25', 6, 6), -- product 40: stock above reorder level
(41, 32, 15, 36, '2026-10-25', 6, 6), -- product 41: stock above reorder level
(42, 60, 30, 72, '2026-11-09', 3, 7), -- product 42: stock above reorder level
(43, 24, 12, 30, '2026-11-09', 7, 7), -- product 43: stock above reorder level
(44, 20, 30, 72, '2026-11-09', 3, 3), -- product 44: AT/BELOW reorder level
(45, 48, 24, 60, '2026-11-09', 3, 3); -- product 45: stock above reorder level
GO -- sends query to server

-- 30 orders: 25 Completed, 2 Cancelled, 2 Pending, 1 Unpaid, dated Jan to Nov 2026.
INSERT INTO dbo.Customer_Order (customer_id, shipping_address_id, order_date, order_status, total_amount) -- add these rows to the Customer_Order table
VALUES -- one parenthesised row per record, each with a note on what it represents
(1, 1, '2026-01-14 10:22:00', 'Completed', '46.82'), -- id 1: customer 1, Completed
(3, 4, '2026-01-27 17:40:00', 'Completed', '41.26'), -- id 2: customer 3, Completed
(2, 3, '2026-02-09 12:05:00', 'Completed', '53.94'), -- id 3: customer 2, Completed
(7, 10, '2026-02-20 19:30:00', 'Completed', '35.90'), -- id 4: customer 7, Completed
(5, 8, '2026-03-05 09:15:00', 'Completed', '45.93'), -- id 5: customer 5, Completed
(9, 13, '2026-03-22 14:50:00', 'Completed', '31.60'), -- id 6: customer 9, Completed
(17, 25, '2026-03-30 15:00:00', 'Cancelled', '19.97'), -- id 7: customer 17, Cancelled
(1, 2, '2026-04-03 11:10:00', 'Completed', '42.42'), -- id 8: customer 1, Completed
(11, 16, '2026-04-18 16:35:00', 'Completed', '68.44'), -- id 9: customer 11, Completed
(6, 9, '2026-05-06 13:25:00', 'Completed', '48.36'), -- id 10: customer 6, Completed
(3, 5, '2026-05-14 20:05:00', 'Completed', '54.58'), -- id 11: customer 3, Completed
(15, 22, '2026-05-29 08:45:00', 'Completed', '51.91'), -- id 12: customer 15, Completed
(13, 20, '2026-06-10 18:20:00', 'Completed', '51.81'), -- id 13: customer 13, Completed
(2, 3, '2026-06-24 12:40:00', 'Completed', '48.93'), -- id 14: customer 2, Completed
(10, 15, '2026-07-08 10:30:00', 'Completed', '45.92'), -- id 15: customer 10, Completed
(7, 11, '2026-07-19 15:15:00', 'Completed', '50.58'), -- id 16: customer 7, Completed
(8, 12, '2026-07-30 11:55:00', 'Completed', '47.39'), -- id 17: customer 8, Completed
(19, 27, '2026-08-05 12:30:00', 'Cancelled', '17.56'), -- id 18: customer 19, Cancelled
(12, 18, '2026-08-13 17:05:00', 'Completed', '35.92'), -- id 19: customer 12, Completed
(14, 21, '2026-08-27 09:40:00', 'Completed', '46.95'), -- id 20: customer 14, Completed
(9, 13, '2026-09-09 14:00:00', 'Completed', '58.09'), -- id 21: customer 9, Completed
(1, 1, '2026-09-23 18:30:00', 'Completed', '53.32'), -- id 22: customer 1, Completed
(11, 17, '2026-10-06 12:15:00', 'Completed', '54.87'), -- id 23: customer 11, Completed
(16, 24, '2026-10-20 10:05:00', 'Completed', '32.02'), -- id 24: customer 16, Completed
(5, 7, '2026-10-29 16:45:00', 'Completed', '54.65'), -- id 25: customer 5, Completed
(3, 5, '2026-11-05 13:20:00', 'Completed', '54.15'), -- id 26: customer 3, Completed
(4, 6, '2026-11-12 19:10:00', 'Completed', '46.74'), -- id 27: customer 4, Completed
(18, 26, '2026-11-14 18:15:00', 'Pending', '16.26'), -- id 28: customer 18, Pending
(4, 6, '2026-11-18 20:40:00', 'Unpaid', '22.06'), -- id 29: customer 4, Unpaid
(13, 19, '2026-11-20 09:05:00', 'Pending', '12.97'); -- id 30: customer 13, Pending
GO -- sends query to server

-- 142 order lines. unit_price is the historical price on the order date; promotion_id is NULL when no promotion applied.
INSERT INTO dbo.Order_Item (order_id, line_number, product_id, quantity, unit_price, line_discount, promotion_id) -- add these rows to the Order_Item table
VALUES -- one parenthesised row per record, each with a note on what it represents
(1, 1, 2, 3, '5.99', '2.70', 1), -- order 1 line 1: 3 x Organic Gala Apples with promotion 1
(1, 2, 10, 2, '5.99', '0.00', NULL), -- order 1 line 2: 2 x Organic Baby Spinach 312g
(1, 3, 13, 2, '3.29', '0.99', 1), -- order 1 line 3: 2 x Organic Carrots 1kg with promotion 1
(1, 4, 22, 2, '6.99', '0.00', NULL), -- order 1 line 4: 2 x Organic Whole Milk 2L
(2, 1, 1, 2, '3.99', '1.20', 1), -- order 2 line 1: 2 x Gala Apples with promotion 1
(2, 2, 3, 2, '1.99', '0.60', 1), -- order 2 line 2: 2 x Cavendish Bananas with promotion 1
(2, 3, 9, 1, '4.49', '0.67', 1), -- order 2 line 3: 1 x Baby Spinach 312g with promotion 1
(2, 4, 12, 2, '2.49', '0.75', 1), -- order 2 line 4: 2 x Carrots 1kg with promotion 1
(2, 5, 21, 2, '4.79', '0.00', NULL), -- order 2 line 5: 2 x 2 Percent Milk 2L
(2, 6, 15, 2, '3.49', '0.00', NULL), -- order 2 line 6: 2 x Whole Wheat Bread
(2, 7, 25, 1, '6.49', '0.00', NULL), -- order 2 line 7: 1 x Greek Yogurt Plain 750g
(3, 1, 34, 2, '10.99', '0.00', NULL), -- order 3 line 1: 2 x Cheese Lasagna 1kg
(3, 2, 35, 1, '8.99', '0.00', NULL), -- order 3 line 2: 1 x Chicken Pot Pie 2 Pack
(3, 3, 27, 2, '5.49', '0.00', NULL), -- order 3 line 3: 2 x Orange Juice 1.75L
(3, 4, 30, 1, '11.99', '0.00', NULL), -- order 3 line 4: 1 x Ground Coffee Dark Roast 340g
(4, 1, 5, 2, '3.99', '0.00', NULL), -- order 4 line 1: 2 x Navel Oranges
(4, 2, 6, 1, '4.99', '0.00', NULL), -- order 4 line 2: 1 x Strawberries 454g
(4, 3, 4, 2, '2.99', '0.90', 1), -- order 4 line 3: 2 x Organic Bananas with promotion 1
(4, 4, 14, 1, '3.49', '0.00', NULL), -- order 4 line 4: 1 x Yellow Onions 1kg
(4, 5, 3, 2, '1.99', '0.60', 1), -- order 4 line 5: 2 x Cavendish Bananas with promotion 1
(4, 6, 19, 1, '4.99', '0.00', NULL), -- order 4 line 6: 1 x Blueberry Muffins 4 Pack
(4, 7, 8, 1, '5.99', '0.00', NULL), -- order 4 line 7: 1 x Raspberries 170g
(5, 1, 4, 3, '2.99', '0.00', NULL), -- order 5 line 1: 3 x Organic Bananas
(5, 2, 31, 1, '14.99', '0.00', NULL), -- order 5 line 2: 1 x Organic Fair Trade Coffee Beans 340g
(5, 3, 37, 2, '7.99', '0.00', NULL), -- order 5 line 3: 2 x Organic Frozen Berry Mix 600g
(5, 4, 28, 1, '5.99', '0.00', NULL), -- order 5 line 4: 1 x Organic Apple Juice 1L
(6, 1, 16, 1, '6.49', '0.65', 2), -- order 6 line 1: 1 x Organic Sourdough Loaf with promotion 2
(6, 2, 18, 2, '5.99', '1.20', 2), -- order 6 line 2: 2 x Butter Croissants 6 Pack with promotion 2
(6, 3, 22, 1, '6.99', '0.00', NULL), -- order 6 line 3: 1 x Organic Whole Milk 2L
(6, 4, 24, 1, '7.99', '0.00', NULL), -- order 6 line 4: 1 x Old Cheddar Cheese 400g
(7, 1, 7, 2, '6.99', '0.00', NULL), -- order 7 line 1: 2 x Organic Blueberries 170g
(7, 2, 2, 1, '5.99', '0.00', NULL), -- order 7 line 2: 1 x Organic Gala Apples
(8, 1, 2, 2, '5.99', '0.00', NULL), -- order 8 line 1: 2 x Organic Gala Apples
(8, 2, 4, 2, '2.99', '0.00', NULL), -- order 8 line 2: 2 x Organic Bananas
(8, 3, 10, 1, '5.99', '0.00', NULL), -- order 8 line 3: 1 x Organic Baby Spinach 312g
(8, 4, 28, 2, '5.99', '0.00', NULL), -- order 8 line 4: 2 x Organic Apple Juice 1L
(8, 5, 16, 1, '6.49', '0.00', NULL), -- order 8 line 5: 1 x Organic Sourdough Loaf
(9, 1, 1, 3, '3.99', '0.00', NULL), -- order 9 line 1: 3 x Gala Apples
(9, 2, 5, 2, '4.49', '0.00', NULL), -- order 9 line 2: 2 x Navel Oranges
(9, 3, 6, 2, '4.99', '0.00', NULL), -- order 9 line 3: 2 x Strawberries 454g
(9, 4, 12, 2, '2.49', '0.00', NULL), -- order 9 line 4: 2 x Carrots 1kg
(9, 5, 14, 1, '3.49', '0.00', NULL), -- order 9 line 5: 1 x Yellow Onions 1kg
(9, 6, 15, 1, '3.49', '0.00', NULL), -- order 9 line 6: 1 x Whole Wheat Bread
(9, 7, 19, 2, '4.99', '0.00', NULL), -- order 9 line 7: 2 x Blueberry Muffins 4 Pack
(9, 8, 21, 2, '4.79', '0.00', NULL), -- order 9 line 8: 2 x 2 Percent Milk 2L
(9, 9, 29, 1, '5.99', '0.00', NULL), -- order 9 line 9: 1 x Sparkling Water 12 Pack
(10, 1, 38, 2, '3.99', '0.00', NULL), -- order 10 line 1: 2 x Dish Soap 740mL
(10, 2, 40, 1, '8.99', '0.00', NULL), -- order 10 line 2: 1 x Paper Towels 6 Roll
(10, 3, 41, 2, '5.99', '0.00', NULL), -- order 10 line 3: 2 x Facial Tissue 3 Box
(10, 4, 44, 6, '1.99', '0.00', NULL), -- order 10 line 4: 6 x Black Beans 540mL
(10, 5, 42, 3, '2.49', '0.00', NULL), -- order 10 line 5: 3 x Spaghetti 500g
(11, 1, 24, 1, '8.49', '0.00', NULL), -- order 11 line 1: 1 x Old Cheddar Cheese 400g
(11, 2, 25, 2, '6.49', '0.00', NULL), -- order 11 line 2: 2 x Greek Yogurt Plain 750g
(11, 3, 26, 1, '9.99', '0.00', NULL), -- order 11 line 3: 1 x Parmigiano Reggiano 200g
(11, 4, 34, 1, '10.99', '0.00', NULL), -- order 11 line 4: 1 x Cheese Lasagna 1kg
(11, 5, 18, 1, '5.99', '0.60', 2), -- order 11 line 5: 1 x Butter Croissants 6 Pack with promotion 2
(11, 6, 20, 1, '7.49', '0.75', 2), -- order 11 line 6: 1 x Organic Cinnamon Rolls 4 Pack with promotion 2
(12, 1, 26, 2, '9.99', '0.00', NULL), -- order 12 line 1: 2 x Parmigiano Reggiano 200g
(12, 2, 34, 1, '10.99', '0.00', NULL), -- order 12 line 2: 1 x Cheese Lasagna 1kg
(12, 3, 42, 4, '2.49', '0.00', NULL), -- order 12 line 3: 4 x Spaghetti 500g
(12, 4, 5, 1, '4.49', '0.00', NULL), -- order 12 line 4: 1 x Navel Oranges
(12, 5, 25, 1, '6.49', '0.00', NULL), -- order 12 line 5: 1 x Greek Yogurt Plain 750g
(13, 1, 4, 2, '2.99', '0.00', NULL), -- order 13 line 1: 2 x Organic Bananas
(13, 2, 31, 1, '14.99', '0.00', NULL), -- order 13 line 2: 1 x Organic Fair Trade Coffee Beans 340g
(13, 3, 37, 1, '7.99', '0.00', NULL), -- order 13 line 3: 1 x Organic Frozen Berry Mix 600g
(13, 4, 13, 3, '3.29', '0.00', NULL), -- order 13 line 4: 3 x Organic Carrots 1kg
(13, 5, 22, 1, '6.99', '0.00', NULL), -- order 13 line 5: 1 x Organic Whole Milk 2L
(13, 6, 28, 1, '5.99', '0.00', NULL), -- order 13 line 6: 1 x Organic Apple Juice 1L
(14, 1, 27, 2, '5.99', '2.00', 3), -- order 14 line 1: 2 x Orange Juice 1.75L with promotion 3
(14, 2, 30, 1, '11.99', '2.00', 3), -- order 14 line 2: 1 x Ground Coffee Dark Roast 340g with promotion 3
(14, 3, 29, 2, '5.99', '2.00', 3), -- order 14 line 3: 2 x Sparkling Water 12 Pack with promotion 3
(14, 4, 35, 2, '9.49', '0.00', NULL), -- order 14 line 4: 2 x Chicken Pot Pie 2 Pack
(15, 1, 27, 3, '5.99', '2.00', 3), -- order 15 line 1: 3 x Orange Juice 1.75L with promotion 3
(15, 2, 29, 2, '5.99', '2.00', 3), -- order 15 line 2: 2 x Sparkling Water 12 Pack with promotion 3
(15, 3, 33, 2, '4.99', '2.00', 3), -- order 15 line 3: 2 x Cranberry Juice 1.5L with promotion 3
(15, 4, 30, 1, '11.99', '0.00', NULL), -- order 15 line 4: 1 x Ground Coffee Dark Roast 340g
(16, 1, 1, 3, '4.49', '0.00', NULL), -- order 16 line 1: 3 x Gala Apples
(16, 2, 2, 2, '6.49', '0.00', NULL), -- order 16 line 2: 2 x Organic Gala Apples
(16, 3, 3, 2, '1.99', '0.00', NULL), -- order 16 line 3: 2 x Cavendish Bananas
(16, 4, 9, 2, '4.99', '0.00', NULL), -- order 16 line 4: 2 x Baby Spinach 312g
(16, 5, 12, 2, '2.49', '0.00', NULL), -- order 16 line 5: 2 x Carrots 1kg
(16, 6, 21, 1, '5.19', '0.00', NULL), -- order 16 line 6: 1 x 2 Percent Milk 2L
(17, 1, 1, 4, '4.49', '0.00', NULL), -- order 17 line 1: 4 x Gala Apples
(17, 2, 5, 3, '4.49', '0.00', NULL), -- order 17 line 2: 3 x Navel Oranges
(17, 3, 3, 2, '1.99', '0.00', NULL), -- order 17 line 3: 2 x Cavendish Bananas
(17, 4, 8, 2, '5.99', '0.00', NULL), -- order 17 line 4: 2 x Raspberries 170g
(18, 1, 23, 2, '4.29', '0.00', NULL), -- order 18 line 1: 2 x Whipping Cream 473mL
(18, 2, 16, 1, '6.49', '0.00', NULL), -- order 18 line 2: 1 x Organic Sourdough Loaf
(18, 3, 12, 1, '2.49', '0.00', NULL), -- order 18 line 3: 1 x Carrots 1kg
(19, 1, 38, 1, '3.99', '0.00', NULL), -- order 19 line 1: 1 x Dish Soap 740mL
(19, 2, 40, 2, '8.99', '0.00', NULL), -- order 19 line 2: 2 x Paper Towels 6 Roll
(19, 3, 41, 1, '5.99', '0.00', NULL), -- order 19 line 3: 1 x Facial Tissue 3 Box
(19, 4, 44, 4, '1.99', '0.00', NULL), -- order 19 line 4: 4 x Black Beans 540mL
(20, 1, 34, 2, '10.99', '0.00', NULL), -- order 20 line 1: 2 x Cheese Lasagna 1kg
(20, 2, 35, 2, '9.49', '0.00', NULL), -- order 20 line 2: 2 x Chicken Pot Pie 2 Pack
(20, 3, 29, 1, '5.99', '0.00', NULL), -- order 20 line 3: 1 x Sparkling Water 12 Pack
(21, 1, 22, 2, '6.99', '1.68', 4), -- order 21 line 1: 2 x Organic Whole Milk 2L with promotion 4
(21, 2, 24, 1, '8.99', '1.08', 4), -- order 21 line 2: 1 x Old Cheddar Cheese 400g with promotion 4
(21, 3, 25, 2, '6.49', '1.56', 4), -- order 21 line 3: 2 x Greek Yogurt Plain 750g with promotion 4
(21, 4, 16, 2, '6.49', '0.00', NULL), -- order 21 line 4: 2 x Organic Sourdough Loaf
(21, 5, 20, 1, '7.49', '0.00', NULL), -- order 21 line 5: 1 x Organic Cinnamon Rolls 4 Pack
(21, 6, 28, 1, '5.99', '0.00', NULL), -- order 21 line 6: 1 x Organic Apple Juice 1L
(22, 1, 2, 3, '6.49', '0.00', NULL), -- order 22 line 1: 3 x Organic Gala Apples
(22, 2, 10, 2, '5.99', '0.00', NULL), -- order 22 line 2: 2 x Organic Baby Spinach 312g
(22, 3, 13, 2, '3.29', '0.00', NULL), -- order 22 line 3: 2 x Organic Carrots 1kg
(22, 4, 22, 2, '6.99', '1.68', 4), -- order 22 line 4: 2 x Organic Whole Milk 2L with promotion 4
(22, 5, 4, 1, '2.99', '0.00', NULL), -- order 22 line 5: 1 x Organic Bananas
(23, 1, 21, 2, '5.19', '1.25', 4), -- order 23 line 1: 2 x 2 Percent Milk 2L with promotion 4
(23, 2, 24, 1, '8.99', '1.08', 4), -- order 23 line 2: 1 x Old Cheddar Cheese 400g with promotion 4
(23, 3, 34, 2, '10.99', '3.00', 5), -- order 23 line 3: 2 x Cheese Lasagna 1kg with promotion 5
(23, 4, 35, 1, '9.49', '3.00', 5), -- order 23 line 4: 1 x Chicken Pot Pie 2 Pack with promotion 5
(23, 5, 42, 3, '2.49', '0.60', 6), -- order 23 line 5: 3 x Spaghetti 500g with promotion 6
(23, 6, 44, 3, '1.99', '0.48', 6), -- order 23 line 6: 3 x Black Beans 540mL with promotion 6
(24, 1, 26, 1, '9.99', '1.20', 4), -- order 24 line 1: 1 x Parmigiano Reggiano 200g with promotion 4
(24, 2, 42, 2, '2.49', '0.40', 6), -- order 24 line 2: 2 x Spaghetti 500g with promotion 6
(24, 3, 44, 2, '1.99', '0.32', 6), -- order 24 line 3: 2 x Black Beans 540mL with promotion 6
(24, 4, 31, 1, '14.99', '0.00', NULL), -- order 24 line 4: 1 x Organic Fair Trade Coffee Beans 340g
(25, 1, 1, 2, '4.49', '0.00', NULL), -- order 25 line 1: 2 x Gala Apples
(25, 2, 12, 1, '2.49', '0.00', NULL), -- order 25 line 2: 1 x Carrots 1kg
(25, 3, 15, 1, '3.79', '0.00', NULL), -- order 25 line 3: 1 x Whole Wheat Bread
(25, 4, 25, 2, '6.49', '1.56', 4), -- order 25 line 4: 2 x Greek Yogurt Plain 750g with promotion 4
(25, 5, 31, 1, '14.99', '0.00', NULL), -- order 25 line 5: 1 x Organic Fair Trade Coffee Beans 340g
(25, 6, 37, 2, '7.99', '3.00', 5), -- order 25 line 6: 2 x Organic Frozen Berry Mix 600g with promotion 5
(26, 1, 5, 2, '4.99', '0.00', NULL), -- order 26 line 1: 2 x Navel Oranges
(26, 2, 6, 1, '5.49', '0.00', NULL), -- order 26 line 2: 1 x Strawberries 454g
(26, 3, 9, 1, '4.99', '0.00', NULL), -- order 26 line 3: 1 x Baby Spinach 312g
(26, 4, 15, 2, '3.79', '0.00', NULL), -- order 26 line 4: 2 x Whole Wheat Bread
(26, 5, 21, 2, '5.19', '1.25', 4), -- order 26 line 5: 2 x 2 Percent Milk 2L with promotion 4
(26, 6, 34, 1, '10.99', '3.00', 5), -- order 26 line 6: 1 x Cheese Lasagna 1kg with promotion 5
(26, 7, 40, 1, '8.99', '0.00', NULL), -- order 26 line 7: 1 x Paper Towels 6 Roll
(27, 1, 30, 2, '12.99', '0.00', NULL), -- order 27 line 1: 2 x Ground Coffee Dark Roast 340g
(27, 2, 18, 2, '5.99', '0.00', NULL), -- order 27 line 2: 2 x Butter Croissants 6 Pack
(27, 3, 15, 1, '3.79', '0.00', NULL), -- order 27 line 3: 1 x Whole Wheat Bread
(27, 4, 19, 1, '4.99', '0.00', NULL), -- order 27 line 4: 1 x Blueberry Muffins 4 Pack
(28, 1, 17, 2, '2.99', '0.00', NULL), -- order 28 line 1: 2 x Baguette
(28, 2, 15, 1, '3.79', '0.00', NULL), -- order 28 line 2: 1 x Whole Wheat Bread
(28, 3, 25, 1, '6.49', '0.00', NULL), -- order 28 line 3: 1 x Greek Yogurt Plain 750g
(29, 1, 36, 2, '3.29', '0.00', NULL), -- order 29 line 1: 2 x Frozen Peas 750g
(29, 2, 35, 1, '9.49', '0.00', NULL), -- order 29 line 2: 1 x Chicken Pot Pie 2 Pack
(29, 3, 27, 1, '5.99', '0.00', NULL), -- order 29 line 3: 1 x Orange Juice 1.75L
(30, 1, 4, 2, '2.99', '0.00', NULL), -- order 30 line 1: 2 x Organic Bananas
(30, 2, 22, 1, '6.99', '0.00', NULL); -- order 30 line 2: 1 x Organic Whole Milk 2L
GO -- sends query to server

-- 32 payments (two completed orders have a rejected attempt followed by an accepted one).
INSERT INTO dbo.Payment (order_id, payment_method_id, amount, payment_date, payment_status, gateway_token, card_brand, card_last_four) -- add these rows to the Payment table
VALUES -- one parenthesised row per record, each with a note on what it represents
(1, 3, '46.82', '2026-01-14 10:25:00', 'Accepted', 'gw_0001_1', NULL, NULL), -- order 1: Accepted payment
(2, 1, '41.26', '2026-01-27 17:43:00', 'Accepted', 'gw_0002_1', 'Visa', '1476'), -- order 2: Accepted payment
(3, 1, '53.94', '2026-02-09 12:08:00', 'Accepted', 'gw_0003_1', 'Interac', '1368'), -- order 3: Accepted payment
(4, 2, '35.90', '2026-02-20 19:33:00', 'Accepted', 'gw_0004_1', 'Visa', '2082'), -- order 4: Accepted payment
(5, 1, '45.93', '2026-03-05 09:18:00', 'Accepted', 'gw_0005_1', 'Amex', '1837'), -- order 5: Accepted payment
(6, 1, '31.60', '2026-03-22 14:53:00', 'Accepted', 'gw_0006_1', 'Amex', '2414'), -- order 6: Accepted payment
(7, 5, '19.97', '2026-03-30 15:03:00', 'Rejected', 'gc_0007_1', NULL, NULL), -- order 7: Rejected payment
(8, 5, '42.42', '2026-04-03 11:13:00', 'Accepted', 'gc_0008_1', NULL, NULL), -- order 8: Accepted payment
(9, 1, '68.44', '2026-04-18 16:37:00', 'Rejected', 'gw_0009_1', 'Visa', '2775'), -- order 9: Rejected payment
(9, 1, '68.44', '2026-04-18 16:41:00', 'Accepted', 'gw_0009_2', 'Mastercard', '2782'), -- order 9: Accepted payment (retry after a rejected attempt)
(10, 2, '48.36', '2026-05-06 13:28:00', 'Accepted', 'gw_0010_1', 'Interac', '2119'), -- order 10: Accepted payment
(11, 5, '54.58', '2026-05-14 20:08:00', 'Accepted', 'gc_0011_1', NULL, NULL), -- order 11: Accepted payment
(12, 3, '51.91', '2026-05-29 08:48:00', 'Accepted', 'gw_0012_1', NULL, NULL), -- order 12: Accepted payment
(13, 2, '51.81', '2026-06-10 18:23:00', 'Accepted', 'gw_0013_1', 'Amex', '3165'), -- order 13: Accepted payment
(14, 2, '48.93', '2026-06-24 12:43:00', 'Accepted', 'gw_0014_1', 'Interac', '1687'), -- order 14: Accepted payment
(15, 1, '45.92', '2026-07-08 10:33:00', 'Accepted', 'gw_0015_1', 'Interac', '2812'), -- order 15: Accepted payment
(16, 4, '50.58', '2026-07-19 15:18:00', 'Accepted', 'gw_0016_1', NULL, NULL), -- order 16: Accepted payment
(17, 1, '47.39', '2026-07-30 11:58:00', 'Accepted', 'gw_0017_1', 'Mastercard', '2596'), -- order 17: Accepted payment
(18, 3, '17.56', '2026-08-05 12:33:00', 'Refunded', 'gw_0018_1', NULL, NULL), -- order 18: Refunded payment
(19, 2, '35.92', '2026-08-13 17:08:00', 'Accepted', 'gw_0019_1', 'Mastercard', '3202'), -- order 19: Accepted payment
(20, 5, '46.95', '2026-08-27 09:43:00', 'Accepted', 'gc_0020_1', NULL, NULL), -- order 20: Accepted payment
(21, 1, '58.09', '2026-09-09 14:03:00', 'Accepted', 'gw_0021_1', 'Amex', '2849'), -- order 21: Accepted payment
(22, 4, '53.32', '2026-09-23 18:32:00', 'Rejected', 'gw_0022_1', NULL, NULL), -- order 22: Rejected payment
(22, 4, '53.32', '2026-09-23 18:36:00', 'Accepted', 'gw_0022_2', NULL, NULL), -- order 22: Accepted payment (retry after a rejected attempt)
(23, 5, '54.87', '2026-10-06 12:18:00', 'Accepted', 'gc_0023_1', NULL, NULL), -- order 23: Accepted payment
(24, 1, '32.02', '2026-10-20 10:08:00', 'Accepted', 'gw_0024_1', 'Mastercard', '3895'), -- order 24: Accepted payment
(25, 1, '54.65', '2026-10-29 16:48:00', 'Accepted', 'gw_0025_1', 'Amex', '2417'), -- order 25: Accepted payment
(26, 5, '54.15', '2026-11-05 13:23:00', 'Accepted', 'gc_0026_1', NULL, NULL), -- order 26: Accepted payment
(27, 2, '46.74', '2026-11-12 19:13:00', 'Accepted', 'gw_0027_1', 'Mastercard', '2338'), -- order 27: Accepted payment
(28, 2, '16.26', '2026-11-14 18:18:00', 'Pending', 'gw_0028_1', 'Interac', '4285'), -- order 28: Pending payment
(29, 4, '22.06', '2026-11-18 20:43:00', 'Rejected', 'gw_0029_1', NULL, NULL), -- order 29: Rejected payment
(30, 4, '12.97', '2026-11-20 09:08:00', 'Pending', 'gw_0030_1', NULL, NULL); -- order 30: Pending payment
GO -- sends query to server

-- Quick sanity check: row count of every table after the Phase 6 load.
SELECT 'Category' AS table_name, COUNT(*) AS row_count FROM dbo.Category -- categories loaded
UNION ALL SELECT 'Subcategory', COUNT(*) FROM dbo.Subcategory -- Subcategory rows loaded
UNION ALL SELECT 'Brand', COUNT(*) FROM dbo.Brand -- Brand rows loaded
UNION ALL SELECT 'Unit_Of_Measure', COUNT(*) FROM dbo.Unit_Of_Measure -- Unit_Of_Measure rows loaded
UNION ALL SELECT 'Country', COUNT(*) FROM dbo.Country -- Country rows loaded
UNION ALL SELECT 'Organic_Certification', COUNT(*) FROM dbo.Organic_Certification -- Organic_Certification rows loaded
UNION ALL SELECT 'Product', COUNT(*) FROM dbo.Product -- Product rows loaded
UNION ALL SELECT 'Supplier', COUNT(*) FROM dbo.Supplier -- Supplier rows loaded
UNION ALL SELECT 'Supplier_Product', COUNT(*) FROM dbo.Supplier_Product -- Supplier_Product rows loaded
UNION ALL SELECT 'Promotion', COUNT(*) FROM dbo.Promotion -- Promotion rows loaded
UNION ALL SELECT 'Product_Promotion', COUNT(*) FROM dbo.Product_Promotion -- Product_Promotion rows loaded
UNION ALL SELECT 'Product_Price_History', COUNT(*) FROM dbo.Product_Price_History -- Product_Price_History rows loaded
UNION ALL SELECT 'Inventory', COUNT(*) FROM dbo.Inventory -- Inventory rows loaded
UNION ALL SELECT 'Customer', COUNT(*) FROM dbo.Customer -- Customer rows loaded
UNION ALL SELECT 'Customer_Address', COUNT(*) FROM dbo.Customer_Address -- Customer_Address rows loaded
UNION ALL SELECT 'Customer_Order', COUNT(*) FROM dbo.Customer_Order -- Customer_Order rows loaded
UNION ALL SELECT 'Order_Item', COUNT(*) FROM dbo.Order_Item -- Order_Item rows loaded
UNION ALL SELECT 'Payment_Method', COUNT(*) FROM dbo.Payment_Method -- Payment_Method rows loaded
UNION ALL SELECT 'Payment', COUNT(*) FROM dbo.Payment; -- Payment rows loaded
GO -- sends query to server

-- edge case checks: one select per phase 6 condition, the comment says how many rows prove it
DECLARE @CheckDate DATE = '2026-12-15'; -- instructor database check date, change it to yours
DECLARE @StartDate DATE = '2026-03-01'; -- challenge date range start
DECLARE @EndDate DATE = '2026-08-31'; -- challenge date range end
DECLARE @Country VARCHAR(100) = 'Spain'; -- target country

-- edge 1: at least two customers with no completed order
SELECT c.customer_id, c.first_name, c.last_name -- the customer
FROM dbo.Customer AS c -- all customers
WHERE NOT EXISTS (SELECT 1 FROM dbo.Customer_Order AS co WHERE co.customer_id = c.customer_id AND co.order_status = 'Completed'); -- no completed order, need 2 or more rows

-- edge 2: at least three active products never purchased in a completed order
SELECT p.product_id, p.product_name -- the product
FROM dbo.Product AS p -- all products
WHERE p.is_active = 1 -- active only
  AND NOT EXISTS (SELECT 1 FROM dbo.Order_Item AS oi JOIN dbo.Customer_Order AS co ON co.order_id = oi.order_id WHERE oi.product_id = p.product_id AND co.order_status = 
  'Completed'); -- never in a completed order, need 3 or more rows


-- edge 3: at least one supplier supplying eight or more products
SELECT s.supplier_id, s.supplier_name, COUNT(*) AS ProductsSupplied -- supplier and its product count
FROM dbo.Supplier AS s JOIN dbo.Supplier_Product AS sp ON sp.supplier_id = s.supplier_id -- supplier product rows
GROUP BY s.supplier_id, s.supplier_name -- one row per supplier
HAVING COUNT(*) >= 8; -- eight or more, need 1 or more rows

-- edge 4: every product has at least one supplier_product row, an empty result proves it
SELECT p.product_id, p.product_name -- products with no supplier
FROM dbo.Product AS p -- all products
WHERE NOT EXISTS (SELECT 1 FROM dbo.Supplier_Product AS sp WHERE sp.product_id = p.product_id); -- must return 0 rows

-- edge 5: at least three products supplied by more than one supplier
SELECT sp.product_id, COUNT(*) AS Suppliers -- product and its supplier count
FROM dbo.Supplier_Product AS sp -- supplier product rows
GROUP BY sp.product_id -- one row per product
HAVING COUNT(*) > 1; -- more than one supplier, need 3 or more rows

-- edge 6: at least one brand with six or more active products
SELECT b.brand_id, b.brand_name, COUNT(*) AS ActiveProducts -- brand and its count
FROM dbo.Brand AS b JOIN dbo.Product AS p ON p.brand_id = b.brand_id -- brand products
WHERE p.is_active = 1 -- active only
GROUP BY b.brand_id, b.brand_name -- one row per brand
HAVING COUNT(*) >= 6; -- six or more, need 1 or more rows

-- edge 7: at least two categories with six or more active products
SELECT cat.category_id, cat.category_name, COUNT(*) AS ActiveProducts -- category and its count
FROM dbo.Category AS cat JOIN dbo.Subcategory AS s ON s.category_id = cat.category_id JOIN dbo.Product AS p ON p.subcategory_id = s.subcategory_id -- category down to product
WHERE p.is_active = 1 -- active only
GROUP BY cat.category_id, cat.category_name -- one row per category
HAVING COUNT(*) >= 6; -- six or more, need 2 or more rows

-- edge 8: both organic and non organic products exist
SELECT is_organic, COUNT(*) AS Products -- count per organic flag
FROM dbo.Product GROUP BY is_organic; -- need one row for 0 and one for 1

-- edge 9: at least four unbranded products
SELECT product_id, product_name -- the product
FROM dbo.Product WHERE brand_id IS NULL; -- no brand, need 4 or more rows

-- edge 10: at least two expired and two current promotions on the check date
SELECT promotion_id, promotion_name, start_date, end_date, -- promotion and its dates
       CASE WHEN end_date < @CheckDate THEN 'Expired' WHEN start_date <= @CheckDate THEN 'Current' ELSE 'Future' END AS StatusOnCheckDate -- status on the check date, need 2 Expired and 2 Current
FROM dbo.Promotion ORDER BY promotion_id; -- fixed order

-- edge 11: at least one completed order item with an applied promotion and a nonzero discount
SELECT oi.order_id, oi.line_number, oi.promotion_id, oi.line_discount -- the item
FROM dbo.Order_Item AS oi JOIN dbo.Customer_Order AS co ON co.order_id = oi.order_id -- its order
WHERE co.order_status = 'Completed' AND oi.promotion_id IS NOT NULL AND oi.line_discount <> 0; -- need 1 or more rows

-- edge 12: at least five products with more than one historical selling price
SELECT ph.product_id, COUNT(*) AS PriceRows -- product and its price rows
FROM dbo.Product_Price_History AS ph GROUP BY ph.product_id -- one row per product
HAVING COUNT(*) > 1; -- more than one price, need 5 or more rows

-- edge 13: at least three customers with two or more addresses
SELECT a.customer_id, COUNT(*) AS Addresses -- customer and address count
FROM dbo.Customer_Address AS a GROUP BY a.customer_id -- one row per customer
HAVING COUNT(*) >= 2; -- two or more, need 3 or more rows

-- edge 14: at least two completed orders with six or more different products
SELECT oi.order_id, COUNT(DISTINCT oi.product_id) AS DifferentProducts -- order and its distinct products
FROM dbo.Order_Item AS oi JOIN dbo.Customer_Order AS co ON co.order_id = oi.order_id -- its order
WHERE co.order_status = 'Completed' -- completed only
GROUP BY oi.order_id -- one row per order
HAVING COUNT(DISTINCT oi.product_id) >= 6; -- six or more, need 2 or more rows

-- edge 15: at least four products at or below reorder level
SELECT i.product_id, i.quantity_on_hand, i.reorder_level -- stock and reorder level
FROM dbo.Inventory AS i WHERE i.quantity_on_hand <= i.reorder_level; -- at or below, need 4 or more rows

-- edge 16: at least one active supplier that supplies no active product
SELECT s.supplier_id, s.supplier_name -- the supplier
FROM dbo.Supplier AS s -- all suppliers
WHERE s.is_active = 1 -- active suppliers only
  AND NOT EXISTS (SELECT 1 FROM dbo.Supplier_Product AS sp JOIN dbo.Product AS p ON p.product_id = sp.product_id WHERE sp.supplier_id = s.supplier_id AND p.is_active = 1); -- supplies no active product, need 1 or more rows

  
DECLARE @CheckDate DATE = '2026-12-15'; -- instructor database check date, change it to yours
DECLARE @StartDate DATE = '2026-03-01'; -- challenge date range start
DECLARE @EndDate DATE = '2026-08-31'; -- challenge date range end
DECLARE @Country VARCHAR(100) = 'Spain'; -- target country

-- edge 17: an organic product without a current certification and a certified organic product
SELECT p.product_id, p.product_name, oc.expiry_date, -- product and certificate expiry
       CASE WHEN oc.certification_id IS NULL THEN 'No certification' WHEN oc.expiry_date < @CheckDate THEN 'Expired certification' ELSE 'Certified' END AS CertificationStatus -- need at least one without a current certificate and one Certified
FROM dbo.Product AS p LEFT JOIN dbo.Organic_Certification AS oc ON oc.certification_id = p.certification_id -- certificate if there is one
WHERE p.is_organic = 1; -- organic products only

-- edge 18: at least one product from the target country
SELECT p.product_id, p.product_name, cn.country_name -- product and its country
FROM dbo.Product AS p JOIN dbo.Country AS cn ON cn.country_id = p.country_id -- origin country
WHERE cn.country_name = @Country; -- need 1 or more rows

-- edge 19: at least five completed orders inside the date range and five outside
SELECT CASE WHEN co.order_date >= @StartDate AND co.order_date < DATEADD(DAY, 1, @EndDate) THEN 'Inside range' ELSE 'Outside range' END AS RangeGroup, COUNT(*) AS CompletedOrders -- count per group, need 5 or more in each
FROM dbo.Customer_Order AS co WHERE co.order_status = 'Completed' -- completed only
GROUP BY CASE WHEN co.order_date >= @StartDate AND co.order_date < DATEADD(DAY, 1, @EndDate) THEN 'Inside range' ELSE 'Outside range' END; -- group by the same expression
GO -- sends query to server


-- Phase 7

-- Part A

-- insert 1: brand new customer, customer has no parents so it goes first
INSERT INTO dbo.Customer (first_name, last_name, email, phone) -- columns we fill, customer_id is identity
VALUES ('Jordan', 'Mercier', 'jordan.mercier@mailbox.test', '514-555-0301'); -- new email so the unique constraint is happy
GO -- sends query to server

-- insert 2: address for that customer, child row so the customer has to exist first
INSERT INTO dbo.Customer_Address (customer_id, address_type, street, city, province, postal_code, is_default) -- address columns
SELECT c.customer_id, 'Home', '120 Rue Sherbrooke', 'Montreal', 'QC', 'H3A1B2', 0 -- grab the fk by email instead of typing an id
FROM dbo.Customer AS c -- read the customer we just added
WHERE c.email = 'jordan.mercier@mailbox.test'; -- only that customer
GO -- sends query to server

-- insert 3: two brands, the second one is only here so delete can work later
INSERT INTO dbo.Brand (brand_name) -- brand is just a name plus the identity key
VALUES ('Orchard Lane'), -- brand for the new organic product
       ('Temporary Test Brand'); -- throwaway brand, deleted in 7C
GO -- sends query to server

-- insert 4: new active supplier
INSERT INTO dbo.Supplier (supplier_name, contact_email, phone, is_active) -- supplier columns
VALUES ('Saint-Laurent Produce Co', 'orders@stlaurentproduce.test', '514-555-0302', 1); -- unique name, active
GO -- sends query to server

-- insert 5: new promotion, not linked to anything yet so it can be deleted later
INSERT INTO dbo.Promotion (promotion_name, discount_type, discount_value, start_date, end_date) -- promotion columns
VALUES ('Holiday Pantry Savings', 'PERCENT', 10.00, '2026-12-01', '2026-12-31'); -- passes the type, value and date checks
GO -- sends query to server

-- insert 6: new organic product with a brand, lookups by name so no hard coded ids
INSERT INTO dbo.Product (product_name, sku, is_organic, is_active, subcategory_id, unit_id, country_id, brand_id, certification_id) -- product columns
SELECT 'Organic Clementines 1.36kg', 'FRU-P7A', 1, 1, -- name, sku, organic, active
       (SELECT subcategory_id FROM dbo.Subcategory WHERE subcategory_name = 'Fresh Fruit'), -- fk to fresh fruit
       (SELECT unit_id FROM dbo.Unit_Of_Measure WHERE unit_name = 'Kilogram'), -- fk to kilogram
       (SELECT country_id FROM dbo.Country WHERE country_name = 'Spain'), -- fk to country of origin
       (SELECT brand_id FROM dbo.Brand WHERE brand_name = 'Orchard Lane'), -- fk to the brand from insert 3
       NULL; -- organic but no certification yet, nullable fk
GO -- sends query to server

-- insert 7: new unbranded product, null brand tests the optional relationship
INSERT INTO dbo.Product (product_name, sku, is_organic, is_active, subcategory_id, unit_id, country_id, brand_id, certification_id) -- product columns
SELECT 'Sourdough Loaf', 'BAK-P7B', 0, 1, -- name, sku, not organic, active
       (SELECT subcategory_id FROM dbo.Subcategory WHERE subcategory_name = 'Breads'), -- fk to breads
       (SELECT unit_id FROM dbo.Unit_Of_Measure WHERE unit_name = 'Each'), -- fk to each
       (SELECT country_id FROM dbo.Country WHERE country_name = 'Canada'), -- fk to canada
       NULL, NULL; -- unbranded and not certified
GO -- sends query to server

-- extra rows so both new products follow the one supplier, one current price, one inventory row rules
INSERT INTO dbo.Supplier_Product (supplier_id, product_id, supplier_sku, supplier_price, lead_time_days, min_order_qty) -- composite pk table
SELECT s.supplier_id, p.product_id, 'SLP-CLEM-01', 2.80, 2, 10 -- supplier terms for the clementines
FROM dbo.Supplier AS s CROSS JOIN dbo.Product AS p -- pair one supplier with one product
WHERE s.supplier_name = 'Saint-Laurent Produce Co' AND p.sku = 'FRU-P7A'; -- filters so only one pair comes out
INSERT INTO dbo.Supplier_Product (supplier_id, product_id, supplier_sku, supplier_price, lead_time_days, min_order_qty) -- same table again
SELECT s.supplier_id, p.product_id, 'SLP-SOUR-01', 3.10, 1, 6 -- supplier terms for the sourdough
FROM dbo.Supplier AS s CROSS JOIN dbo.Product AS p -- pair one supplier with one product
WHERE s.supplier_name = 'Saint-Laurent Produce Co' AND p.sku = 'BAK-P7B'; -- filters so only one pair comes out
INSERT INTO dbo.Product_Price_History (product_id, effective_from, selling_price, effective_to) -- price history rows
SELECT product_id, '2026-12-01', 5.49, NULL FROM dbo.Product WHERE sku = 'FRU-P7A'; -- current price (null end) for the clementines
INSERT INTO dbo.Product_Price_History (product_id, effective_from, selling_price, effective_to) -- price history rows
SELECT product_id, '2026-12-01', 6.99, NULL FROM dbo.Product WHERE sku = 'BAK-P7B'; -- current price (null end) for the sourdough
INSERT INTO dbo.Inventory (product_id, quantity_on_hand, reorder_level, reorder_quantity, last_restock_date, preferred_supplier_id, last_supplier_id) -- stock rows
SELECT p.product_id, 50, 20, 60, '2026-12-01', s.supplier_id, s.supplier_id -- stock above reorder level
FROM dbo.Product AS p CROSS JOIN dbo.Supplier AS s -- pair the product with the supplier
WHERE p.sku = 'FRU-P7A' AND s.supplier_name = 'Saint-Laurent Produce Co'; -- only one pair
INSERT INTO dbo.Inventory (product_id, quantity_on_hand, reorder_level, reorder_quantity, last_restock_date, preferred_supplier_id, last_supplier_id) -- stock rows
SELECT p.product_id, 30, 10, 40, '2026-12-01', s.supplier_id, s.supplier_id -- stock above reorder level
FROM dbo.Product AS p CROSS JOIN dbo.Supplier AS s -- pair the product with the supplier
WHERE p.sku = 'BAK-P7B' AND s.supplier_name = 'Saint-Laurent Produce Co'; -- only one pair
GO -- sends query to server

-- show what the inserts created
SELECT customer_id, first_name, last_name, email FROM dbo.Customer WHERE email = 'jordan.mercier@mailbox.test'; -- the new customer
SELECT product_id, product_name, sku, brand_id FROM dbo.Product WHERE sku IN ('FRU-P7A', 'BAK-P7B'); -- new products, the sourdough shows a null brand
GO -- sends query to server

-- Part b

-- update 1: fix the new customer's phone number
UPDATE dbo.Customer -- table we change
SET phone = '514-555-0399' -- new number
WHERE email = 'jordan.mercier@mailbox.test'; -- only the new customer
GO -- sends query to server

-- update 2: make the new address the default one
UPDATE dbo.Customer_Address -- table we change
SET is_default = 1 -- flip the default flag on
WHERE customer_id = (SELECT customer_id FROM dbo.Customer WHERE email = 'jordan.mercier@mailbox.test'); -- only that customer's address
GO -- sends query to server

-- update 3: extend the new promotion by two weeks
UPDATE dbo.Promotion -- table we change
SET end_date = '2027-01-15' -- later than the start date so the check still passes
WHERE promotion_name = 'Holiday Pantry Savings'; -- only the new promotion
GO -- sends query to server

-- update 4: new contact email for the new supplier
UPDATE dbo.Supplier -- table we change
SET contact_email = 'purchasing@stlaurentproduce.test' -- new contact
WHERE supplier_name = 'Saint-Laurent Produce Co'; -- only the new supplier
GO -- sends query to server

-- update 5: restock the clementines, adds to the current value
UPDATE dbo.Inventory -- table we change
SET quantity_on_hand = quantity_on_hand + 40, last_restock_date = '2026-12-10' -- add stock and save the date
WHERE product_id = (SELECT product_id FROM dbo.Product WHERE sku = 'FRU-P7A'); -- only the clementines
GO -- sends query to server

-- update 6: make the sourdough name more specific
UPDATE dbo.Product -- table we change
SET product_name = 'Sourdough Loaf 800g' -- new name
WHERE sku = 'BAK-P7B'; -- sku is unique so only one row
GO -- sends query to server

-- Part C

-- delete 1 (works): nothing references this promotion
DELETE FROM dbo.Promotion -- table we change
WHERE promotion_name = 'Holiday Pantry Savings'; -- only the unused promotion
GO -- sends query to server

-- delete 2 (works): no product uses the throwaway brand
DELETE FROM dbo.Brand -- table we change
WHERE brand_name = 'Temporary Test Brand'; -- only the unused brand
GO -- sends query to server

-- delete 3 (rejected): fruits still has subcategories so FK_Subcategory_Category blocks it
DELETE FROM dbo.Category -- parent table
WHERE category_name = 'Fruits'; -- parent row that has child subcategories
GO -- sends query to server

-- delete 4 (rejected): this product is used by order items, supplier rows, inventory and price history
DELETE FROM dbo.Product -- parent table
WHERE sku = 'FRU-001'; -- gala apples, copy the exact constraint name from the error message into the report
GO -- sends query to server

-- delete 5 (rejected): this customer has addresses and orders pointing at it
DELETE FROM dbo.Customer -- parent table
WHERE email = 'amelie.tremblay@mailbox.test'; -- customer 1 from the phase 6 data
GO -- sends query to server

-- Part D

-- rejected insert: negative price breaks CK_Price_History_Price
INSERT INTO dbo.Product_Price_History (product_id, effective_from, selling_price, effective_to) -- price history row
SELECT product_id, '2026-12-05', -1.00, NULL FROM dbo.Product WHERE sku = 'BAK-P7B'; -- price has to be above 0
GO -- sends query to server

-- rejected insert: duplicate email breaks UQ_Customer_Email
INSERT INTO dbo.Customer (first_name, last_name, email, phone) -- customer columns
VALUES ('Jordan', 'Copy', 'jordan.mercier@mailbox.test', NULL); -- this email is already taken
GO -- sends query to server

-- rejected update: negative stock breaks CK_Inventory_Quantity
UPDATE dbo.Inventory -- table we change
SET quantity_on_hand = -5 -- stock cant go below 0
WHERE product_id = (SELECT product_id FROM dbo.Product WHERE sku = 'BAK-P7B'); -- the sourdough row
GO -- sends query to server

-- Part E

-- before: one current price row
SELECT ph.product_id, ph.effective_from, ph.selling_price, ph.effective_to -- price history columns
FROM dbo.Product_Price_History AS ph JOIN dbo.Product AS p ON p.product_id = ph.product_id -- link history to product
WHERE p.sku = 'BAK-P7B' ORDER BY ph.effective_from; -- only the sourdough, oldest first
GO -- sends query to server

BEGIN TRANSACTION; -- both price steps have to work together or not at all

UPDATE ph -- close the old price so there is still only one current row
SET ph.effective_to = '2026-12-14' -- last day of the old price
FROM dbo.Product_Price_History AS ph JOIN dbo.Product AS p ON p.product_id = ph.product_id -- find the row through the sku
WHERE p.sku = 'BAK-P7B' AND ph.effective_to IS NULL; -- only the open row

-- in between: no current price exists right now inside the transaction
SELECT ph.effective_from, ph.selling_price, ph.effective_to -- price history columns
FROM dbo.Product_Price_History AS ph JOIN dbo.Product AS p ON p.product_id = ph.product_id -- link history to product
WHERE p.sku = 'BAK-P7B' ORDER BY ph.effective_from; -- oldest first

INSERT INTO dbo.Product_Price_History (product_id, effective_from, selling_price, effective_to) -- open the new price
SELECT product_id, '2026-12-15', 7.49, NULL FROM dbo.Product WHERE sku = 'BAK-P7B'; -- new current price

COMMIT TRANSACTION; -- make both changes permanent
GO -- sends query to server

-- after: old row closed, new row current, and it stays after the commit
SELECT ph.effective_from, ph.selling_price, ph.effective_to -- price history columns
FROM dbo.Product_Price_History AS ph JOIN dbo.Product AS p ON p.product_id = ph.product_id -- link history to product
WHERE p.sku = 'BAK-P7B' ORDER BY ph.effective_from; -- oldest first
GO -- sends query to server

-- Part F

-- before: clementine stock and no temp customer
SELECT i.quantity_on_hand FROM dbo.Inventory AS i JOIN dbo.Product AS p ON p.product_id = i.product_id WHERE p.sku = 'FRU-P7A'; -- stock right now
SELECT COUNT(*) AS temp_customers FROM dbo.Customer WHERE email = 'temp.rollback@mailbox.test'; -- should be 0
GO -- sends query to server

BEGIN TRANSACTION; -- start the work we plan to cancel

UPDATE i -- zero out the stock by mistake
SET i.quantity_on_hand = 0 -- pretend data entry error
FROM dbo.Inventory AS i JOIN dbo.Product AS p ON p.product_id = i.product_id -- find the row through the sku
WHERE p.sku = 'FRU-P7A'; -- clementines only

INSERT INTO dbo.Customer (first_name, last_name, email, phone) -- add a temp customer
VALUES ('Temp', 'Rollback', 'temp.rollback@mailbox.test', NULL); -- this row should disappear

-- in between: both changes are visible inside the open transaction
SELECT i.quantity_on_hand FROM dbo.Inventory AS i JOIN dbo.Product AS p ON p.product_id = i.product_id WHERE p.sku = 'FRU-P7A'; -- shows 0
SELECT COUNT(*) AS temp_customers FROM dbo.Customer WHERE email = 'temp.rollback@mailbox.test'; -- shows 1

ROLLBACK TRANSACTION; -- undo everything since the begin
GO -- sends query to server

-- after: stock is back and the customer is gone, the identity number it used is not reused
SELECT i.quantity_on_hand FROM dbo.Inventory AS i JOIN dbo.Product AS p ON p.product_id = i.product_id WHERE p.sku = 'FRU-P7A'; -- original stock
SELECT COUNT(*) AS temp_customers FROM dbo.Customer WHERE email = 'temp.rollback@mailbox.test'; -- back to 0
GO -- sends query to server

-- Part G

DECLARE @CustomerID INT = (SELECT customer_id FROM dbo.Customer WHERE email = 'jordan.mercier@mailbox.test'); -- customer placing the order
DECLARE @AddressID INT = (SELECT TOP 1 address_id FROM dbo.Customer_Address WHERE customer_id = @CustomerID ORDER BY address_id); -- an address that belongs to that customer
DECLARE @ProductA INT = (SELECT product_id FROM dbo.Product WHERE sku = 'FRU-P7A'); -- product for line 1
DECLARE @ProductB INT = (SELECT product_id FROM dbo.Product WHERE sku = 'BAK-P7B'); -- product for line 2
DECLARE @OrderID INT; -- will hold the new order id

-- before: stock for both products and no orders for this customer
SELECT p.sku, i.quantity_on_hand FROM dbo.Inventory AS i JOIN dbo.Product AS p ON p.product_id = i.product_id WHERE p.product_id IN (@ProductA, @ProductB); -- stock right now
SELECT COUNT(*) AS orders_for_customer FROM dbo.Customer_Order WHERE customer_id = @CustomerID; -- should be 0

BEGIN TRANSACTION; -- one unit of work for the whole order

INSERT INTO dbo.Customer_Order (customer_id, shipping_address_id, order_status, total_amount) -- order_date uses its default
VALUES (@CustomerID, @AddressID, 'Pending', 0); -- real total gets filled in once the lines are final
SET @OrderID = SCOPE_IDENTITY(); -- read the new order id instead of hard coding it

INSERT INTO dbo.Order_Item (order_id, line_number, product_id, quantity, unit_price, line_discount, promotion_id) -- line 1
SELECT @OrderID, 1, @ProductA, 2, ph.selling_price, 0, NULL -- price copied from the current price row, no promotion
FROM dbo.Product_Price_History AS ph WHERE ph.product_id = @ProductA AND ph.effective_to IS NULL; -- current price only

UPDATE dbo.Inventory SET quantity_on_hand = quantity_on_hand - 2 WHERE product_id = @ProductA; -- take line 1 out of stock

SAVE TRANSACTION AfterLineOne; -- savepoint, everything above survives a rollback to here

INSERT INTO dbo.Order_Item (order_id, line_number, product_id, quantity, unit_price, line_discount, promotion_id) -- line 2
SELECT @OrderID, 2, @ProductB, 1, ph.selling_price, 0, NULL -- price copied from the current price row
FROM dbo.Product_Price_History AS ph WHERE ph.product_id = @ProductB AND ph.effective_to IS NULL; -- current price only

UPDATE dbo.Inventory SET quantity_on_hand = quantity_on_hand - 1 WHERE product_id = @ProductB; -- take line 2 out of stock

-- in between 1: both lines exist and both stocks are reduced
SELECT order_id, line_number, product_id, quantity, unit_price FROM dbo.Order_Item WHERE order_id = @OrderID ORDER BY line_number; -- 2 rows
SELECT p.sku, i.quantity_on_hand FROM dbo.Inventory AS i JOIN dbo.Product AS p ON p.product_id = i.product_id WHERE p.product_id IN (@ProductA, @ProductB); -- both reduced

ROLLBACK TRANSACTION AfterLineOne; -- undoes only line 2 and its stock change, transaction stays open

-- in between 2: line 1 and its stock change are still there, line 2 is gone
SELECT order_id, line_number, product_id, quantity, unit_price FROM dbo.Order_Item WHERE order_id = @OrderID ORDER BY line_number; -- 1 row
SELECT p.sku, i.quantity_on_hand FROM dbo.Inventory AS i JOIN dbo.Product AS p ON p.product_id = i.product_id WHERE p.product_id IN (@ProductA, @ProductB); -- sourdough stock back to normal

UPDATE dbo.Customer_Order -- fill in the real total now that the lines are final
SET total_amount = (SELECT SUM(quantity * unit_price - line_discount) FROM dbo.Order_Item WHERE order_id = @OrderID) -- same revenue formula as the assignment
WHERE order_id = @OrderID; -- only this order

COMMIT TRANSACTION; -- explicit end, keeps the order with its one line

-- after: the committed order, its one line and the final stock
SELECT order_id, customer_id, order_status, total_amount FROM dbo.Customer_Order WHERE order_id = @OrderID; -- the order
SELECT order_id, line_number, product_id, quantity FROM dbo.Order_Item WHERE order_id = @OrderID; -- one line left
SELECT p.sku, i.quantity_on_hand FROM dbo.Inventory AS i JOIN dbo.Product AS p ON p.product_id = i.product_id WHERE p.product_id IN (@ProductA, @ProductB); -- final stock
GO -- sends query to server


-- phase 5 test evidence: four rules enforced by week 9 constraints

-- rule 1: order status must be one of the allowed values, expect an error naming CK_Order_Status
INSERT INTO dbo.Customer_Order (customer_id, shipping_address_id, order_status, total_amount) -- try an order with a bad status
SELECT TOP 1 a.customer_id, a.address_id, 'Shipped', 10.00 FROM dbo.Customer_Address AS a; -- valid customer and address, only the status is invalid
GO -- sends query to server

-- rule 2: order total cannot be negative, expect an error naming CK_Order_Total
INSERT INTO dbo.Customer_Order (customer_id, shipping_address_id, order_status, total_amount) -- try an order with a negative total
SELECT TOP 1 a.customer_id, a.address_id, 'Pending', -5.00 FROM dbo.Customer_Address AS a; -- only the total is invalid
GO -- sends query to server

-- rule 3: two orders cannot share a reference number, expect an error naming UQ_Order_Reference
INSERT INTO dbo.Customer_Order (customer_id, shipping_address_id, order_reference, order_status, total_amount) -- give the reference by hand
SELECT TOP 1 a.customer_id, a.address_id, 10001, 'Pending', 10.00 FROM dbo.Customer_Address AS a; -- 10001 already belongs to the first order
GO -- sends query to server

-- rule 4: order date is filled in by DF_Order_Date when none is given, done inside a transaction and undone
BEGIN TRANSACTION; -- so the test row does not stay
INSERT INTO dbo.Customer_Order (customer_id, shipping_address_id, order_status, total_amount) -- no order_date given
SELECT TOP 1 a.customer_id, a.address_id, 'Pending', 10.00 FROM dbo.Customer_Address AS a; -- valid row
SELECT TOP 1 order_id, order_date FROM dbo.Customer_Order ORDER BY order_id DESC; -- shows the date was filled by the default
ROLLBACK TRANSACTION; -- removes the test row
GO -- sends query to server

-- rule 6: quantity 0, expect CK_Order_Item_Quantity
UPDATE TOP (1) dbo.Order_Item SET quantity = 0; -- quantity must be above 0
GO -- sends query to server
-- rule 7: negative discount, expect CK_Order_Item_Discount
UPDATE TOP (1) dbo.Order_Item SET line_discount = -1; -- discount cant be negative
GO -- sends query to server
-- rule 8: payment amount 0, expect CK_Payment_Amount
UPDATE TOP (1) dbo.Payment SET amount = 0; -- amount must be above 0
GO -- sends query to server
-- rule 9: bad payment status, expect CK_Payment_Status
UPDATE TOP (1) dbo.Payment SET payment_status = 'Paid'; -- not an allowed status
GO -- sends query to server
-- rule 10: negative stock, expect CK_Inventory_Quantity
UPDATE TOP (1) dbo.Inventory SET quantity_on_hand = -1; -- stock cant be negative
GO -- sends query to server
-- rule 11: promotion ends before it starts, expect CK_Promotion_Dates
INSERT INTO dbo.Promotion (promotion_name, discount_type, discount_value, start_date, end_date) -- promotion columns
VALUES ('Bad dates test', 'PERCENT', 5.00, '2026-12-31', '2026-12-01'); -- end date before start date
GO -- sends query to server
-- rule 12: price 0, expect CK_Price_History_Price
UPDATE TOP (1) dbo.Product_Price_History SET selling_price = 0; -- price must be above 0
GO -- sends query to server
-- rule 13: line for a product that does not exist, expect FK_Order_Item_Product
UPDATE TOP (1) dbo.Order_Item SET product_id = -1; -- no such product
GO -- sends query to server
-- rule 14: delete a product that has order history, expect a foreign key error
DELETE FROM dbo.Product WHERE sku = 'FRU-002'; -- this product appears in orders
GO -- sends query to server

-- Phase 8 below
-- advanced queries: all 10 queries

-- challenge values here
DECLARE @CategoryA VARCHAR(100) = 'Fruits'; -- target category a (example value)
DECLARE @CategoryB VARCHAR(100) = 'Dairy'; -- target category b (example value)
DECLARE @Country VARCHAR(100) = 'Spain'; -- target country (example value)
DECLARE @Supplier VARCHAR(150) = 'Valley Fresh Distributors'; -- target supplier (example value)
DECLARE @StartDate DATE = '2026-03-01'; -- date range start, inclusive (example value)
DECLARE @EndDate DATE = '2026-08-31'; -- date range end, inclusive (example value)
DECLARE @MinOrders INT = 2; -- minimum order threshold, read here as a number of completed orders (confirm with the instructor)
DECLARE @MinProducts INT = 3; -- minimum distinct product threshold (example value)

-- query 1: IN with a subquery (uses category a and the date range)
-- active category a products that were sold in a completed order inside the date range
SELECT p.product_id, p.product_name -- id first then the name
FROM dbo.Product AS p -- start from product
WHERE p.is_active = 1 -- only active products
  AND p.subcategory_id IN ( -- keep products whose subcategory is in category a
        SELECT sc.subcategory_id -- subcategory ids that belong to category a
        FROM dbo.Subcategory AS sc -- read the subcategories
        JOIN dbo.Category AS c ON c.category_id = sc.category_id -- link each subcategory to its category
        WHERE c.category_name = @CategoryA) -- only the assigned category a
  AND p.product_id IN ( -- keep products that appear in a qualifying order line
        SELECT oi.product_id -- products that were sold
        FROM dbo.Order_Item AS oi -- read the order lines
        JOIN dbo.Customer_Order AS o ON o.order_id = oi.order_id -- link each line to its order
        WHERE o.order_status = 'Completed' -- completed orders only
          AND o.order_date >= @StartDate -- on or after the start date
          AND o.order_date < DATEADD(DAY, 1, @EndDate)) -- up to the end of the end date, so a time of day on that date still counts
ORDER BY p.product_id; -- fixed order so results are repeatable

-- query 2: NOT IN with null handling
-- promotions that were never applied to an order line, order_item.promotion_id is nullable so the subquery must filter nulls
SELECT pr.promotion_id, pr.promotion_name, pr.start_date, pr.end_date -- promotion details
FROM dbo.Promotion AS pr -- start from promotions
WHERE pr.promotion_id NOT IN ( -- keep promotions missing from the list below
        SELECT oi.promotion_id -- promotion ids that were applied to a line
        FROM dbo.Order_Item AS oi -- read the order lines
        WHERE oi.promotion_id IS NOT NULL) -- drop nulls, one NULL in a NOT IN list makes every comparison unknown and the result empty
ORDER BY pr.promotion_id; -- fixed order

-- query 3: EXISTS (uses the target supplier and the date range)
-- customers who bought, in a completed order inside the date range, a product that the target supplier supplies
SELECT c.customer_id, c.first_name, c.last_name -- customer id first then the name
FROM dbo.Customer AS c -- start from customer
WHERE EXISTS ( -- true when at least one matching purchase exists
        SELECT 1 -- the value does not matter, only whether a row exists
        FROM dbo.Customer_Order AS o -- read the orders
        JOIN dbo.Order_Item AS oi ON oi.order_id = o.order_id -- link orders to their lines
        JOIN dbo.Supplier_Product AS sp ON sp.product_id = oi.product_id -- link each sold product to its suppliers
        JOIN dbo.Supplier AS s ON s.supplier_id = sp.supplier_id -- get the supplier name
        WHERE o.customer_id = c.customer_id -- correlation, only this customer's orders
          AND o.order_status = 'Completed' -- completed orders only
          AND o.order_date >= @StartDate -- on or after the start date
          AND o.order_date < DATEADD(DAY, 1, @EndDate) -- through the whole end date
          AND s.supplier_name = @Supplier) -- only the target supplier
ORDER BY c.customer_id; -- fixed order

-- query 4: NOT EXISTS
-- active suppliers that currently supply no active product
SELECT s.supplier_id, s.supplier_name -- supplier id first then the name
FROM dbo.Supplier AS s -- start from supplier
WHERE s.is_active = 1 -- only active suppliers
  AND NOT EXISTS ( -- keep the supplier only when the subquery finds nothing
        SELECT 1 -- only existence matters
        FROM dbo.Supplier_Product AS sp -- read the supplier product rows
        JOIN dbo.Product AS p ON p.product_id = sp.product_id -- get the product so we can test is_active
        WHERE sp.supplier_id = s.supplier_id -- correlation, only this supplier's rows
          AND p.is_active = 1) -- only active products
ORDER BY s.supplier_id; -- fixed order

-- query 5: ANY (uses category b)
-- active products priced above at least one current price in category b, so above the cheapest category b price
SELECT p.product_id, p.product_name, ph.selling_price AS current_price -- id, name and price
FROM dbo.Product AS p -- start from product
JOIN dbo.Product_Price_History AS ph ON ph.product_id = p.product_id AND ph.effective_to IS NULL -- link to the current price row only
WHERE p.is_active = 1 -- only active products
  AND ph.selling_price > ANY ( -- true when greater than at least one value from the subquery
        SELECT ph2.selling_price -- current prices of category b products
        FROM dbo.Product AS p2 -- read the products again for category b
        JOIN dbo.Product_Price_History AS ph2 ON ph2.product_id = p2.product_id AND ph2.effective_to IS NULL -- current price rows only
        JOIN dbo.Subcategory AS sc2 ON sc2.subcategory_id = p2.subcategory_id -- go up to the subcategory
        JOIN dbo.Category AS c2 ON c2.category_id = sc2.category_id -- go up to the category
        WHERE p2.is_active = 1 -- only active products
          AND c2.category_name = @CategoryB) -- only the assigned category b
ORDER BY p.product_id; -- fixed order

-- query 6: ALL
-- completed orders inside the date range with a total bigger than every cancelled order total
-- if the subquery returned no rows ALL would be true for every order, so with no cancelled orders every completed order would qualify
SELECT o.order_id, o.customer_id, o.order_date, o.total_amount -- order details
FROM dbo.Customer_Order AS o -- start from orders
WHERE o.order_status = 'Completed' -- completed orders only
  AND o.order_date >= @StartDate -- on or after the start date
  AND o.order_date < DATEADD(DAY, 1, @EndDate) -- through the whole end date
  AND o.total_amount > ALL ( -- must beat every value from the subquery
        SELECT x.total_amount -- totals of cancelled orders
        FROM dbo.Customer_Order AS x -- read the orders again
        WHERE x.order_status = 'Cancelled') -- only cancelled orders
ORDER BY o.order_id; -- fixed order

-- query 7: correlated subquery 1 (average per subcategory)
-- active products priced above the average current price of active products in their own subcategory
SELECT p.product_id, p.product_name, ph.selling_price AS current_price -- id, name and price
FROM dbo.Product AS p -- start from product
JOIN dbo.Product_Price_History AS ph ON ph.product_id = p.product_id AND ph.effective_to IS NULL -- current price row only
WHERE p.is_active = 1 -- only active products
  AND ph.selling_price > ( -- compare against the subcategory average
        SELECT AVG(ph2.selling_price) -- average current price
        FROM dbo.Product AS p2 -- read the products again
        JOIN dbo.Product_Price_History AS ph2 ON ph2.product_id = p2.product_id AND ph2.effective_to IS NULL -- current price rows only
        WHERE p2.is_active = 1 -- only active products
          AND p2.subcategory_id = p.subcategory_id) -- correlation, same subcategory as the outer product
ORDER BY p.product_id; -- fixed order

-- query 8: correlated subquery 2 (average per customer)
-- completed orders whose total is above that same customer's own average completed order total
SELECT o.order_id, o.customer_id, o.order_date, o.total_amount -- order details
FROM dbo.Customer_Order AS o -- start from orders
WHERE o.order_status = 'Completed' -- completed orders only
  AND o.total_amount > ( -- compare against this customer's average
        SELECT AVG(o2.total_amount) -- average completed order total
        FROM dbo.Customer_Order AS o2 -- read the orders again
        WHERE o2.customer_id = o.customer_id -- correlation, same customer as the outer order
          AND o2.order_status = 'Completed') -- completed orders only
ORDER BY o.customer_id, o.order_id; -- fixed order, customer first

-- query 9: nested subquery over more than three tables (uses the target country)
-- customers who bought a product from the target country, goes customer > order > order item > product > country
SELECT c.customer_id, c.first_name, c.last_name -- customer id first then the name
FROM dbo.Customer AS c -- start from customer
WHERE c.customer_id IN ( -- customers that have a matching order
        SELECT o.customer_id -- customer on the order
        FROM dbo.Customer_Order AS o -- orders
        WHERE o.order_status = 'Completed' -- completed orders only
          AND o.order_id IN ( -- orders that have a matching line
                SELECT oi.order_id -- order of the line
                FROM dbo.Order_Item AS oi -- order lines
                WHERE oi.product_id IN ( -- lines whose product comes from the country
                        SELECT p.product_id -- products from the country
                        FROM dbo.Product AS p -- products
                        WHERE p.country_id IN ( -- product origin matches the country below
                                SELECT co.country_id -- id of the target country
                                FROM dbo.Country AS co -- countries
                                WHERE co.country_name = @Country)))) -- only the assigned country
ORDER BY c.customer_id; -- fixed order

-- query 10: GROUP BY, HAVING and a subquery 
-- customers with enough completed orders and distinct products whose total spending beats the average customer total
SELECT c.customer_id, c.first_name, c.last_name, -- customer id and name
       COUNT(DISTINCT o.order_id) AS completed_orders, -- how many different completed orders
       COUNT(DISTINCT oi.product_id) AS distinct_products, -- how many different products
       SUM(oi.quantity * oi.unit_price - oi.line_discount) AS total_spent -- spending after discounts
FROM dbo.Customer AS c -- start from customer
JOIN dbo.Customer_Order AS o ON o.customer_id = c.customer_id -- link customers to orders
JOIN dbo.Order_Item AS oi ON oi.order_id = o.order_id -- link orders to lines
WHERE o.order_status = 'Completed' -- completed orders only
GROUP BY c.customer_id, c.first_name, c.last_name -- one row per customer
HAVING COUNT(DISTINCT o.order_id) >= @MinOrders -- enough completed orders
   AND COUNT(DISTINCT oi.product_id) >= @MinProducts -- enough different products
   AND SUM(oi.quantity * oi.unit_price - oi.line_discount) > ( -- spending above the average of customer totals
        SELECT AVG(t.customer_total) -- average of the per customer totals, not of single lines
        FROM ( -- derived table with one total per customer
              SELECT SUM(oi2.quantity * oi2.unit_price - oi2.line_discount) AS customer_total -- total for one customer
              FROM dbo.Customer_Order AS o2 -- orders
              JOIN dbo.Order_Item AS oi2 ON oi2.order_id = o2.order_id -- their lines
              WHERE o2.order_status = 'Completed' -- completed orders only
              GROUP BY o2.customer_id) AS t) -- one total per customer
ORDER BY c.customer_id; -- fixed order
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

CREATE VIEW dbo.vw_OrganicCategoryA AS -- updates the view for Fruits
SELECT p.product_id,p.product_name,p.is_organic,p.is_active,p.subcategory_id -- only product table columns so its updateable
FROM dbo.Product AS p -- start from product
JOIN dbo.Subcategory AS sc ON sc.subcategory_id=p.subcategory_id -- get the subcategory
JOIN dbo.Category AS c ON c.category_id=sc.category_id -- get the category
WHERE p.is_active=1 AND p.is_organic=1 AND c.category_name='Fruits' -- active organic products in Fruits
WITH CHECK OPTION; -- blocks changes that make a row leave the view
GO -- sends query to server

-- Displays the products inside the view.
SELECT * -- every column the view exposes
FROM dbo.vw_OrganicCategoryA; -- read through the view not the base table
GO

-- view demo accepted update: rename an organic fruit through the view, the row still fits the view filter
UPDATE dbo.vw_OrganicCategoryA -- modify through the view, the change lands in product
SET product_name = 'Organic Gala Apples 1.36kg' -- only a product column changes, row stays organic activeand in fruits
WHERE product_name = 'Organic Gala Apples'; -- target one row by its current name
GO -- sends query to server

-- view demo check: prove the accepted change reached the base table
SELECT product_id, product_name, sku, is_organic, is_active -- base table columns
FROM dbo.Product -- read the base table directly
WHERE sku = 'FRU-002'; -- the organic gala apples, sku is unique
GO -- sends query to server

-- view demo restore: put the original name back before continuing
UPDATE dbo.vw_OrganicCategoryA -- modify through the view again
SET product_name = 'Organic Gala Apples' -- original name restored
WHERE product_name = 'Organic Gala Apples 1.36kg'; -- the row changed above
GO -- sends query to server

-- view demo rejected update: is_organic = 0 would make the row leave the view so with check option rejects it
UPDATE dbo.vw_OrganicCategoryA -- modify through the view
SET is_organic = 0 -- row would no longer satisfy p.is_organic=1 in the view where clause
WHERE product_name = 'Organic Gala Apples'; -- same row as before, expect error 550
GO -- sends query to server

-- view demo final check: nothing changed after the rejected update and the restore worked
SELECT product_id, product_name, is_organic, is_active -- columns to compare
FROM dbo.vw_OrganicCategoryA -- row must still be visible so it is still organic
ORDER BY product_id; -- fixed order for the screenshot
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

-- TEST

--VIEWS

-- Display product details.
SELECT * FROM dbo.vw_ProductDetails; -- read every row of the product details view
GO -- sends query to server

-- Display current product prices.
SELECT * FROM dbo.vw_CurrentProductPrice; -- read the current price view
GO -- sends query to server

-- Display active products.
SELECT * FROM dbo.vw_ActiveProducts; -- read the active products view
GO -- sends query to server

-- Display sales by category.
SELECT * FROM dbo.vw_CategorySales; -- read one summary row per category
GO -- sends query to server

-- Display the management reorder report.
SELECT * FROM dbo.vw_ManagementReorderReport; -- read the reorder report for active products
GO -- sends query to server

-- Display organic products from Challenge A.
SELECT * FROM dbo.vw_OrganicCategoryA; -- read active organic fruits, name must be back to the original
GO -- sends query to server

--SEQUENCE

-- Generate the next order reference number.
SELECT NEXT VALUE FOR dbo.OrderReferenceSequence AS OrderReferenceNumber; -- takes the next number, it is used up
GO -- sends query to server

-- Generate another order reference number.
SELECT NEXT VALUE FOR dbo.OrderReferenceSequence AS OrderReferenceNumber; -- takes the following number
GO -- sends query to server

-- show the reference numbers the sequence filled into customer_order
SELECT order_id, order_reference, order_status -- order id next to its reference
FROM dbo.Customer_Order -- table whose default calls next value for
ORDER BY order_id; -- references should rise with the order ids
GO -- sends query to server

-- alter sequence: restart numbering at 20001 as a new reference range
ALTER SEQUENCE dbo.OrderReferenceSequence RESTART WITH 20001 INCREMENT BY 1; -- next number is 20001, no clash since existing ones are lower
GO -- sends query to server

-- next value after the alter, must be 20001
SELECT NEXT VALUE FOR dbo.OrderReferenceSequence AS OrderReferenceAfterAlter; -- proves the restart worked
GO -- sends query to server

-- sequence settings stored by sql server
SELECT name, start_value, increment, current_value -- definition and last number handed out
FROM sys.sequences -- catalog view listing sequences
WHERE name = 'OrderReferenceSequence'; -- only our sequence
GO -- sends query to server

--INDEXE

-- Display indexes created for the Product table.
EXEC sp_helpindex 'dbo.Product'; -- list the indexes and key columns on product
GO -- sends query to server

-- Display indexes created for the Customer_Order table.
EXEC sp_helpindex 'dbo.Customer_Order'; -- list the indexes and key columns on customer_order
GO -- sends query to server

-- Display indexes created for the Order_Item table.
EXEC sp_helpindex 'dbo.Order_Item'; -- list the indexes and key columns on order_item
GO -- sends query to server


--check to see 6 nonclustered
SELECT -- start of the index check
    t.name AS Table_Name, -- table that owns the index
    i.name AS Index_Name, -- index name
    i.type_desc AS Index_Type -- clustered or nonclustered
FROM sys.indexes i -- catalog view of every index
INNER JOIN sys.tables t -- join to the tables to get table names
    ON i.object_id = t.object_id -- match each index to its table
WHERE i.name IN -- keep only our six nonclustered indexes
(
    'IX_Product_Subcategory_Active',
    'IX_SupplierProduct_Product_Supplier',
    'IX_Order_Customer_Status_Date',
    'IX_OrderItem_Product_Order',
    'IX_PriceHistory_Current',
    'IX_Inventory_Reorder'
)
ORDER BY t.name; -- group the result by table
