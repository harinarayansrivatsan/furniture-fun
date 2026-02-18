// MongoDB Queries for SQL to NoSQL Pipeline

// ============================================
// 1. Geographic Analysis: Customers in Texas
// ============================================
db.Customers.find(
    { "Full Address": { $regex: ", TX" } },
    { "Customer Name": 1, "Full Address": 1, _id: 0 }
);

// ============================================
// 2. Customer Analytics: Best Customer
// ============================================
db.CustomerOrders.aggregate([
    { $unwind: "$customer_orders" },
    { 
        $group: { 
            _id: "$Customer Name", 
            totalSpent: { $sum: "$customer_orders.order_total" }
        }
    },
    { $sort: { totalSpent: -1 } },
    { $limit: 1 }
]);

// ============================================
// 3. Product Performance: Best Product
// ============================================
db.Products.aggregate([
    { 
        $project: { 
            product_id: 1, 
            product_name: 1, 
            totalCustomers: { $size: "$customers_list" }, 
            _id: 0 
        }
    },
    { $sort: { totalCustomers: -1 } },
    { $limit: 1 }
]);

// ============================================
// 4. Inventory Optimization: Products to Discontinue
// ============================================
db.Products.aggregate([
    { 
        $project: { 
            product_id: 1, 
            product_name: 1, 
            totalCustomers: { $size: "$customers_list" } 
        }
    },
    { 
        $group: { 
            _id: "$totalCustomers", 
            products: { 
                $push: { 
                    product_id: "$product_id", 
                    product_name: "$product_name" 
                } 
            } 
        }
    },
    { $sort: { "_id": 1 } },
    { $limit: 1 },
    { $unwind: "$products" },
    { 
        $project: { 
            totalCustomers: "$_id", 
            product_id: "$products.product_id", 
            product_name: "$products.product_name", 
            _id: 0 
        }
    }
]);

// ============================================
// 5. Product Recall: Find Customers by Product
// ============================================
// Example: Find all customers who purchased product ID 321
db.Orders.aggregate([
    { $unwind: "$buyer_details.products_details" },
    { $match: { "buyer_details.products_details.product_id": 321 } },
    { 
        $project: { 
            customer_id: "$buyer_details.customer_id", 
            customer_name: "$buyer_details.customer_name", 
            _id: 0 
        }
    }
]);

// ============================================
// 6. Fraud Detection: Unusual Bulk Purchases
// ============================================
db.Orders.aggregate([
    { $unwind: "$buyer_details.products_details" },
    { 
        $group: { 
            _id: { 
                order_id: "$order_id", 
                product_id: "$buyer_details.products_details.product_id" 
            },
            customer_id: { $first: "$buyer_details.customer_id" },
            customer_name: { $first: "$buyer_details.customer_name" },
            product_name: { $first: "$buyer_details.products_details.product_name" },
            total_quantity: { $sum: "$buyer_details.products_details.quantity" }
        }
    },
    { $match: { total_quantity: { $gt: 5 } } },
    { $sort: { total_quantity: -1 } },
    { 
        $project: { 
            order_id: "$_id.order_id",
            product_id: "$_id.product_id",
            customer_id: 1,
            customer_name: 1,
            product_name: 1,
            total_quantity: 1,
            _id: 0 
        }
    }
]);

// ============================================
// 7. Premium Customer Analysis: Top Customers for Expensive Products
// ============================================
db.Products.aggregate([
    { $sort: { current_price: -1 } },
    { $limit: 10 },
    { 
        $project: { 
            product_id: 1,
            product_name: 1,
            current_price: 1,
            purchasing_customers: "$customers_list",
            _id: 0 
        }
    }
]);

// ============================================
// Data Import Commands
// ============================================
// Use these commands to import JSON data into MongoDB:
/*
mongoimport --db furniture_fun --collection Customers --file cust1.json --jsonArray
mongoimport --db furniture_fun --collection CustomerOrders --file cust2.json --jsonArray
mongoimport --db furniture_fun --collection Orders --file ord.json --jsonArray
mongoimport --db furniture_fun --collection Products --file prod.json --jsonArray
mongoimport --db furniture_fun --collection TopProducts --file custom.json --jsonArray
*/
