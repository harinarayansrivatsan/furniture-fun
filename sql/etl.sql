SOURCE /home/harinarayan/inf.sql; -- Load previous script that creates database and tables

LOAD DATA LOCAL INFILE '/home/harinarayan/products.csv' -- MariaDB command to load data from rows in a text file
INTO TABLE Product
COLUMNS TERMINATED BY ',' -- It is from a CSV file in this case
OPTIONALLY ENCLOSED BY '"' -- Some values for price are enclosed in double quotes
LINES TERMINATED BY '\n' -- Every record is separated by a newline character
IGNORE 1 LINES -- First line of CSV containing metadata will be ignored
(id, name, @temp_price, availableQuantity) -- Setting column names in the table as per CSV
SET currentPrice = CAST(REPLACE(REPLACE(@temp_price, '$', ''), ',', '') AS DECIMAL (6,2)); -- Modifying currentPrice value as per need