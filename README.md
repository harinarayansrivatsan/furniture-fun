# SQL to NoSQL Pipeline

This repository contains an academic project where I designed, built, and deployed an end-to-end data pipeline migrating an e-commerce relational database (MariaDB) to a document store (MongoDB). The project demonstrates advanced database management concepts including ETL processes, database triggers, transaction management, and NoSQL integration.

Through multiple milestones, this project walked through the complete data lifecycle: from setting up cloud infrastructure and ingesting CSV data to designing normalized relational schemas, automating business logic with triggers, implementing secure transactions with prepared statements, and finally migrating to a NoSQL environment for analytical queries.

---

## Table of Contents
- [Business Context](#business-context)
- [Database Schema](#database-schema)
- [Project Components](#project-components)
- [How It All Works Together](#how-it-all-works-together)
- [Methodology](#methodology)
- [Technologies Used](#technologies-used)
- [Repository Structure](#repository-structure)

---

# Business Context

## About the Business

The source dataset comes from an e-commerce furniture retailer specializing in colorful, modern furniture pieces for every room in the home. The business distinguishes itself through unique, vibrant color-coded product names.

### Product Catalog

The database manages over **200 unique furniture products** across multiple categories:

**Seating Collection:**
- Loveseats ($669.99) - "Blaze orange Loveseat", "Amber Loveseat"
- Sectionals ($1,039.99) - "Mellow apricot Sectional"
- Sleeper Sofas ($1,279.99) - "Wild Strawberry Sleeper Sofa" (highest-priced items)
- Reclining Loveseats ($1,023.99) - "Blue yonder Reclining Loveseat"
- Daybeds ($711.99) - "Honolulu blue Daybed"
- Chaise Lounges ($235.99) - "Lavender blush Chaise Lounge"

**Bedroom Furniture:**
- Beds ($389.99), Cribs ($289.00), Dressers ($599.99)

**Tables & Surfaces:**
- Dining Tables ($800.00), Coffee Tables ($222.95), End Tables ($99.99)

**Accent Furniture:**
- Ottomans ($92.99), Benches ($114.99), Storage Benches ($194.99), Stools ($54.99), Plant Stands ($42.99)

### Business Scale
- **8,000+ customers** across multiple states
- **24,000+ orders** processed (2005-2012)
- **200+ unique SKUs** with creative color-coded names
- **Price range**: $42.99 - $1,279.99

---

# Database Schema

## Entity-Relationship Diagram

```mermaid
erDiagram
    Customer ||--o{ Order : places
    Customer }o--|| City : "lives in"
    Order ||--|{ Orderline : "is comprised of"
    Product ||--o{ Orderline : "is for"
    Product ||--o{ PriceHistory : tracks
    
    Customer {
        Serial id PK
        Varchar32 firstName
        Varchar30 lastName
        Varchar128 email
        Varchar100 address1
        Varchar50 address2
        Varchar32 phone
        Date birthdate
        Decimal5 zip FK
    }
    
    City {
        Decimal5 zip PK
        Varchar32 city
        Varchar4 state
    }
    
    Order {
        Serial id PK
        Date datePlaced
        Date dateShipped
        Bigint customerId FK
    }
    
    Orderline {
        Bigint orderId PK "also FK"
        Bigint productId PK "also FK"
        Integer quantity
    }
    
    Product {
        Serial id PK
        Varchar128 name
        Decimal62 currentPrice
        Integer availableQuantity
    }
    
    PriceHistory {
        Serial id PK
        Decimal62 oldPrice
        Decimal62 newPrice
        Timestamp ts
        Bigint productId FK
    }
```

## Schema Overview

The schema is designed around six core tables:

**Customer** - Stores customer information including name, email, contact details, and shipping address. Links to City via ZIP code for normalized geographic data.

**City** - Contains ZIP code, city name, and state. Enables efficient address management and geographic analysis.

**Order** - Tracks customer orders with placement and shipping dates. Each order belongs to one customer.

**Orderline** - Junction table with composite primary key (orderId, productId). Represents individual items within an order with quantities.

**Product** - Furniture catalog with unique color-coded names, current pricing, and inventory levels.

**PriceHistory** - Audit trail for price changes. Automatically populated by triggers when product prices are updated.

This normalized design ensures referential integrity, eliminates data redundancy, and supports complex business logic for e-commerce operations.

---

# Project Components

## 1. ETL (Extract, Transform, Load)

**File**: `sql/etl.sql`

**Purpose**: Import and transform raw CSV data into the normalized database schema.

**What It Does**:
- Loads 200+ furniture products from CSV file
- Cleans price data (removes $, commas)
- Converts strings to proper data types (DECIMAL(6,2))
- Maps CSV columns to database fields
- Handles optional fields and null values

**Key Code**:
```sql
LOAD DATA LOCAL INFILE '/home/harinarayan/products.csv'
INTO TABLE Product
COLUMNS TERMINATED BY ','
OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(id, name, @temp_price, availableQuantity)
SET currentPrice = CAST(REPLACE(REPLACE(@temp_price, '$', ''), ',', '') AS DECIMAL (6,2));
```

**Why It Matters**: Real-world data is messy. This script demonstrates data cleaning, transformation, and validation before loading into production systems.

---

## 2. Database Triggers

**File**: `sql/trig.sql`

**Purpose**: Automate business logic at the database level to maintain data integrity.

**Triggers Implemented**:

### `tr_pricehistory_after_upd`
- **Event**: AFTER UPDATE on Product
- **Action**: Logs price changes to PriceHistory table
- **Business Value**: Maintains audit trail for pricing decisions

### `tr_quantity_before_ins`
- **Event**: BEFORE INSERT on Orderline
- **Action**: Sets default quantity = 1 if not provided
- **Business Value**: Prevents invalid orders

### `tr_unitprice_subtotal_quantity_salestax_mv_after_ins`
- **Event**: AFTER INSERT on Orderline
- **Action**: Calculates order totals and updates materialized views
- **Business Value**: Real-time order calculations

### `tr_subtotal_quantity_after_upd`
- **Event**: AFTER UPDATE on Orderline
- **Action**: Recalculates aggregates when quantities change
- **Business Value**: Keeps order totals accurate

### `tr_subtotal_quantity_salestax_mv_after_del`
- **Event**: AFTER DELETE on Orderline
- **Action**: Updates aggregates when items are removed
- **Business Value**: Maintains data consistency

**Why It Matters**: Triggers enforce business rules automatically, reducing application complexity and preventing data inconsistencies.

---

## 3. Transactions & Prepared Statements

**Purpose**: Ensure data consistency and security in concurrent environments.

### Transaction Management

**What I Did**:
- Implemented ACID-compliant transactions for critical operations
- Tested COMMIT and ROLLBACK scenarios
- Verified transaction isolation across multiple sessions
- Demonstrated that TRUNCATE cannot be rolled back (DDL auto-commits)

**Example**:
```sql
START TRANSACTION;
INSERT INTO Orderline (order_id, product_id, quantity) VALUES (2222, 1111, 1);
COMMIT;  -- Makes changes permanent

-- Or rollback to undo
START TRANSACTION;
DELETE FROM Orderline WHERE product_id = 1111 AND order_id = 2222;
ROLLBACK;  -- Reverts the deletion
```

**Key Insights**:
- Uncommitted changes are invisible to other sessions (isolation)
- Transactions ensure atomicity - all operations succeed or all fail
- Critical for maintaining data integrity in concurrent e-commerce operations

### Prepared Statements

**What I Did**:
- Created parameterized queries to prevent SQL injection
- Demonstrated performance benefits for bulk inserts (25+ customers)
- Simulated SQL injection attack and showed how prepared statements block it

**Example**:
```sql
PREPARE add_new_customer FROM
'INSERT INTO Customer (firstName, lastName, id) VALUES (?, ?, ?)';
SET @firstName = 'Bob';
SET @lastName = 'Dole';
SET @customerID = 109999;
EXECUTE add_new_customer USING @firstName, @lastName, @customerID;
DEALLOCATE PREPARE add_new_customer;
```

**Why It Matters**:
- **Security**: Input values are treated as data, not executable code
- **Performance**: Query is parsed once, executed many times
- **Maintainability**: Cleaner, more readable code

---

## 4. JSON Export for NoSQL

**File**: `sql/json.sql`

**Purpose**: Export relational data to JSON format for NoSQL migration and API integration.

**Five JSON Exports Created**:

### 1. Customer Directory (`cust1.json`)
- Simple customer list with names and full addresses
- Used for: Customer lookup, mailing lists

### 2. Products with Customers (`prod.json`)
- Each product with array of customers who purchased it
- Used for: Product popularity analysis, customer segmentation

### 3. Order Details (`ord.json`)
- Complete order information with nested buyer and product details
- Used for: Order management, fulfillment tracking

### 4. Customer Order History (`cust2.json`)
- Customers with complete purchase history embedded
- Used for: Customer lifetime value analysis, personalized marketing

### 5. Top 10 Expensive Products (`custom.json`)
- Premium furniture items with purchasing customer details
- Used for: Luxury product marketing, VIP customer identification

**Key SQL Technique**:
```sql
SELECT JSON_ARRAYAGG(
    JSON_OBJECT(
        'Customer Name', CONCAT(firstName,' ',lastName),
        'Full Address', CONCAT(address1, IFNULL(CONCAT('\n',address2), ''), 
                              '\n', city,', ',state,', ', Customer.zip)
    )
) AS JSON_ARRAY
FROM Customer
INNER JOIN City ON City.zip = Customer.zip
INTO OUTFILE 'cust1.json';
```

**Why It Matters**: Demonstrates denormalization strategy for transitioning from SQL to NoSQL, essential for modern hybrid architectures.

---

## 5. MongoDB Integration

**File**: `mongodb/queries.js`

**Purpose**: Migrate data to NoSQL and perform analytical queries using MongoDB's aggregation framework.

**What I Did**:
- Imported all 5 JSON files into MongoDB collections
- Wrote 7 business intelligence queries using aggregation pipelines
- Compared SQL vs NoSQL approaches for same business questions

### Key Queries Implemented:

**1. Geographic Analysis**: "Who are my customers in Texas?"
```javascript
db.Customers.find(
    { "Full Address": { $regex: ", TX" } },
    { "Customer Name": 1, "Full Address": 1, _id: 0 }
);
```
- **Technique**: Regex pattern matching on embedded documents
- **Business Value**: Targeted regional marketing

**2. Customer Analytics**: "Who is my best customer?"
```javascript
db.CustomerOrders.aggregate([
    { $unwind: "$customer_orders" },
    { $group: { _id: "$Customer Name", totalSpent: { $sum: "$customer_orders.order_total" }}},
    { $sort: { totalSpent: -1 } },
    { $limit: 1 }
]);
```
- **Technique**: Aggregation pipeline with $unwind, $group, $sum, $sort
- **Business Value**: VIP customer identification

**3. Product Performance**: "What is my best product?"
```javascript
db.Products.aggregate([
    { $project: { product_id: 1, product_name: 1, totalCustomers: { $size: "$customers_list" }}},
    { $sort: { totalCustomers: -1 } },
    { $limit: 1 }
]);
```
- **Technique**: Using $size on embedded arrays
- **Business Value**: Inventory planning, marketing focus

**4. Inventory Optimization**: "Which products should I discontinue?"
- Identifies low-performing furniture items
- Groups by purchase count, flags items with fewest sales

**5. Product Recall**: "Find all customers who purchased product X"
```javascript
db.Orders.aggregate([
    { $unwind: "$buyer_details.products_details" },
    { $match: { "buyer_details.products_details.product_id": 321 } },
    { $project: { customer_id: "$buyer_details.customer_id", customer_name: "$buyer_details.customer_name", _id: 0 }}
]);
```
- **Technique**: Nested document querying with $unwind and $match
- **Business Value**: Critical for safety recalls

**6. Fraud Detection**: "Detect unusual bulk purchases"
- Flags orders with quantities > 5 units
- Aggregates quantities per product per order

**7. Premium Customer Analysis**: "Top customers for expensive products"
- Analyzes purchasing patterns for items > $1,000
- Enables luxury product marketing

**Denormalization Strategy**:
- Embedded customer lists within product documents
- Nested order details within customer documents
- Trade-off: Faster reads, some data redundancy
- Result: Eliminated joins, improved query performance

---

# How It All Works Together

## The Complete Data Flow

```
1. DATABASE SETUP (not included)
   ├── structure.sql - Creates tables with proper constraints
   ├── views.sql - Creates views for reporting
   └── proc.sql - Creates stored procedures

2. DATA LOADING (ETL)
   └── etl.sql - Imports 200+ products from CSV
       ├── Cleans price data
       ├── Transforms data types
       └── Loads into Product table

3. AUTOMATION (Triggers)
   └── trig.sql - Implements business logic
       ├── Tracks price changes automatically
       ├── Calculates order totals
       ├── Updates inventory
       └── Maintains materialized views

4. SECURITY & CONSISTENCY (Transactions)
   ├── ACID transactions for order processing
   ├── Prepared statements prevent SQL injection
   └── Isolation ensures concurrent access safety

5. DATA EXPORT (JSON)
   └── json.sql - Exports to 5 JSON files
       ├── Denormalizes relational data
       ├── Creates nested documents
       └── Prepares for NoSQL migration

6. NOSQL ANALYTICS (MongoDB)
   └── queries.js - Business intelligence
       ├── Imports JSON into MongoDB
       ├── Runs aggregation pipelines
       └── Answers business questions
```

## Integration Points

**ETL → Triggers**: Once data is loaded, triggers automatically maintain data integrity for all future operations.

**Triggers → Transactions**: Triggers fire within transaction boundaries, ensuring ACID compliance.

**SQL → JSON**: Relational data is denormalized into JSON documents, bridging SQL and NoSQL worlds.

**JSON → MongoDB**: JSON files are imported into MongoDB, enabling document-based queries.

**SQL ↔ NoSQL**: Same business questions answered using different paradigms:
- SQL: JOINs across normalized tables
- NoSQL: Aggregation pipelines on embedded documents

---

# Methodology

## Database Design Approach

**Normalization (SQL)**:
- Eliminated data redundancy
- Enforced referential integrity with foreign keys
- Optimized for transactional operations (OLTP)
- Used triggers to maintain consistency

**Denormalization (NoSQL)**:
- Embedded related data in single documents
- Eliminated need for joins
- Optimized for read-heavy analytical queries (OLAP)
- Accepted some data redundancy for performance

## Development Process

1. **Schema Design**: Analyzed business requirements, created normalized ERD
2. **Data Loading**: Built ETL pipeline to import and clean CSV data
3. **Automation**: Implemented triggers for business logic
4. **Security**: Added transactions and prepared statements
5. **Migration**: Exported to JSON and imported into MongoDB
6. **Analytics**: Developed queries for business intelligence

## SQL vs NoSQL Decision Framework

**Use SQL When**:
- Data has well-defined relationships
- ACID compliance is critical (financial transactions)
- Complex joins are required
- Schema is stable

**Use NoSQL When**:
- Schema evolves frequently
- Horizontal scaling needed
- Fast read performance critical
- Data is hierarchical/document-oriented

**This Project's Approach**:
- **SQL**: Transactional operations (order processing, inventory updates)
- **NoSQL**: Analytical queries (customer insights, product performance)
- **Hybrid Approach**: Leverages strengths of both systems

---

# Technologies Used

- **Database Systems**: MariaDB, MongoDB
- **Cloud Platform**: AWS EC2 (Amazon Linux 2023)
- **Languages**: SQL, JavaScript (MongoDB queries)
- **Data Formats**: CSV, JSON
- **Techniques**: ETL, Triggers, Transactions, Prepared Statements, Aggregation Pipelines
- **Tools**: Database triggers, stored procedures, materialized views

---

# Repository Structure

```
sql-to-nosql-pipeline/
├── sql/                    # SQL implementations
│   ├── etl.sql            # ETL data loading script
│   ├── trig.sql           # Database triggers
│   └── json.sql           # JSON export queries
├── mongodb/                # MongoDB implementations
│   └── queries.js         # Aggregation queries
├── json/                   # Exported JSON data
│   ├── cust1.json         # Customer directory
│   ├── cust2.json         # Customer order history
│   ├── ord.json           # Order details
│   ├── prod.json          # Products with customers
│   └── custom.json        # Top 10 expensive products
└── README.md               # This file
```

---

# Key Skills Demonstrated

1. **Database Design**: Normalized relational schemas, denormalized document models
2. **ETL Processes**: Data extraction, transformation, and loading
3. **Data Integrity**: Triggers, constraints, transaction management
4. **Security**: SQL injection prevention using prepared statements
5. **Cloud Infrastructure**: AWS EC2 deployment
6. **NoSQL Modeling**: Document design, embedding strategies
7. **Query Optimization**: Indexes, materialized views, aggregation pipelines
8. **Business Analytics**: Customer insights, product performance analysis
9. **JSON Processing**: Data export for APIs and integrations
10. **Hybrid Architectures**: Combining SQL and NoSQL

---

# Final Notes

This project demonstrates the complete lifecycle of building a production-ready e-commerce data system: from ETL and automation to security, transaction management, and NoSQL integration.

This pipeline showcases practical application of both SQL and NoSQL paradigms, demonstrating how modern applications can leverage the strengths of each technology to build scalable, secure, and performant data solutions.

**Note**: This repository contains selected components from a larger database project. Earlier components (database schema creation, views, stored procedures) were completed but are not included here. The included SQL scripts reference these prerequisite files (`inf.sql`, `views.sql`, `proc.sql`) which should be run first in a complete deployment.

---

**Author**: Hari Narayan Srivatsan
