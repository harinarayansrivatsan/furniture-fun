SOURCE /home/harinarayan/proc.sql; -- Load previous script that creates database, tables, loads data and creates views

DELIMITER //

CREATE OR REPLACE TRIGGER tr_pricehistory_after_upd
AFTER UPDATE 
ON Product 
FOR EACH ROW
BEGIN
-- Trigger that sets pricehistory after a row is updated in product
END //

CREATE OR REPLACE TRIGGER tr_unitprice_subtotal_quantity_salestax_mv_after_ins
AFTER INSERT
ON Orderline
FOR EACH ROW
BEGIN
-- Trigger that sets unitprice, subtotal, quantity, salestax and the materialized views after a row is inserted in orderline
END //

CREATE OR REPLACE TRIGGER tr_subtotal_quantity_after_upd
AFTER UPDATE
ON Orderline
FOR EACH ROW
BEGIN
--  Trigger that sets subtotal and quantity after a row is updated in orderline
END //

CREATE OR REPLACE TRIGGER tr_subtotal_quantity_salestax_mv_after_del
AFTER DELETE
ON Orderline
FOR EACH ROW
BEGIN
-- Trigger that sets subtotal, quantity, salestax and the materialized views after a row is deleted from orderline
END //

CREATE OR REPLACE TRIGGER tr_quantity_before_ins
BEFORE INSERT
ON Orderline
FOR EACH ROW
BEGIN
-- Trigger that sets quantity before a row is inserted in orderline
END //

DELIMITER ;