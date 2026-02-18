SOURCE views.sql;

-- JSON 1
SELECT JSON_ARRAYAGG(
    JSON_OBJECT(
    'Customer Name',CONCAT(firstName,' ',lastName),
    'Full Address', CONCAT(address1, IFNULL(CONCAT('\n',address2), ''), '\n', city,', ',state,', ', Customer.zip)
)
) AS JSON_ARRAY

FROM Customer
INNER JOIN City
    ON City.zip = Customer.zip
INTO OUTFILE 'cust1.json';

-- JSON 2
SELECT JSON_OBJECT(
    'product_id',Product.id,
    'current_price',Product.currentPrice,
    'product_name',Product.name,
    'customers_list',JSON_ARRAYAGG(JSON_OBJECT('customer_id', Customer.id,'customer_name', CONCAT(Customer.firstName,' ',Customer.lastName)))
)

FROM Product
INNER JOIN Orderline
    ON Orderline.product_id = Product.id
INNER JOIN `Order`
    ON `Order`.id = Orderline.order_id
INNER JOIN Customer
    ON Customer.id = `Order`.customer_id
GROUP BY Product.id
INTO OUTFILE 'prod.json';

-- JSON 3
SELECT JSON_OBJECT(
    'order_id', `Order`.id,
    'date_placed', `Order`.datePlaced,
    'date_shipped', `Order`.dateShipped,
    'buyer_details', JSON_OBJECT('customer_id', Customer.id,'customer_name', CONCAT(Customer.firstName, ' ', Customer.lastName)),
    'products_details', JSON_ARRAYAGG(JSON_OBJECT('product_id', Product.id,'product_name', Product.name,'current_price', Product.currentPrice,'quantity', Orderline.quantity))
)

FROM `Order`
INNER JOIN Customer
    ON Customer.id = `Order`.customer_id 
INNER JOIN Orderline
    ON Orderline.order_id = `Order`.id
INNER JOIN Product
    ON Product.id = Orderline.product_id
GROUP BY `Order`.id
INTO OUTFILE 'ord.json';

-- JSON 4
SELECT JSON_OBJECT(
        'Customer Name', CONCAT(Customer.firstName,' ', Customer.lastName),
        'Full Address', CONCAT(Customer.address1,IFNULL(CONCAT('\n', Customer.address2), ''),'\n', City.city, ', ', City.state, ', ', Customer.zip),
        'customer_orders', (SELECT JSON_ARRAYAGG(
            JSON_OBJECT('order_total', (SELECT SUM(Orderline.quantity * Product.currentPrice) FROM Orderline INNER JOIN Product ON Product.id = Orderline.product_id WHERE Orderline.order_id = `Order`.id),
                    'order_date_placed', `Order`.datePlaced,
                    'order_date_shipped', `Order`.dateShipped,
                    'items', (SELECT JSON_ARRAYAGG(JSON_OBJECT('product_id', Product.id,'product_name', Product.name,'orderline_quantity', Orderline.quantity)) FROM Orderline INNER JOIN Product ON Orderline.product_id = Product.id WHERE Orderline.order_id = `Order`.id)
                )
            )
            FROM `Order`
            WHERE `Order`.customer_id = Customer.id
    )
)
FROM Customer
INNER JOIN City ON City.zip = Customer.zip
INTO OUTFILE 'cust2.json';

-- JSON 5
/*
Top 10 most expensive products bought by customers - custom aggregate
*/

SELECT JSON_OBJECT(
        'product_id', Product.id,
        'product_name', Product.name,
        'current_price', Product.currentPrice,
        'purchasing_customers', (
            SELECT JSON_ARRAYAGG(JSON_OBJECT('customer_id', Customer.id,'customer_name', CONCAT(Customer.firstName, ' ', Customer.lastName),'email', Customer.email,'order_id', `Order`.id,'order_date', `Order`.datePlaced,'quantity_purchased', Orderline.quantity))
            FROM `Order` INNER JOIN Orderline ON Orderline.order_id = `Order`.id INNER JOIN Customer ON Customer.id = `Order`.customer_id WHERE Orderline.product_id = Product.id)
)
FROM Product
WHERE Product.id IN (SELECT DISTINCT Orderline.product_id FROM Orderline)
ORDER BY Product.currentPrice DESC
LIMIT 10
INTO OUTFILE 'custom.json';