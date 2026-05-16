CREATE DATABASE IF NOT EXISTS sakila_dwh;
USE sakila_dwh;

CREATE TABLE IF NOT EXISTS Dim_Date
(
    date_key        INT PRIMARY KEY,          
    full_date       DATE NOT NULL,
    day_of_week     VARCHAR(15) NOT NULL,      
    day_number      INT NOT NULL,              
    month_name      VARCHAR(15) NOT NULL,      
    month_number    INT NOT NULL,              
    quarter         INT NOT NULL,              
    year            INT NOT NULL
);

CREATE TABLE IF NOT EXISTS Dim_Customer 
(
    customer_key    INT AUTO_INCREMENT PRIMARY KEY,  
    customer_id     INT NOT NULL,                    
    full_name       VARCHAR(100) NOT NULL,
    email           VARCHAR(50),
    active_status   VARCHAR(10) NOT NULL,            
    city            VARCHAR(50),
    country         VARCHAR(50)
);

CREATE TABLE IF NOT EXISTS Dim_Film 
(
    film_key        INT AUTO_INCREMENT PRIMARY KEY,  
    film_id         INT NOT NULL,                    
    title           VARCHAR(255) NOT NULL,
    release_year    INT,
    rental_rate     DECIMAL(4,2),
    rental_duration INT,                             
    length          INT,                            
    rating          VARCHAR(10),                     
    category_name   VARCHAR(25),
    language_name   CHAR(20)
);

CREATE TABLE IF NOT EXISTS Dim_Store_Staff 
(
    store_staff_key INT AUTO_INCREMENT PRIMARY KEY,  
    staff_id        INT NOT NULL,                    
    staff_full_name VARCHAR(100) NOT NULL,
    store_id        INT NOT NULL,
    store_city      VARCHAR(50),
    store_country   VARCHAR(50)
);

CREATE TABLE IF NOT EXISTS Fact_Rental 
(
    rental_key      INT AUTO_INCREMENT PRIMARY KEY,
    rental_id       INT NOT NULL,                   
    customer_key    INT NOT NULL,
    film_key        INT NOT NULL,
    store_staff_key INT NOT NULL,
    rental_date_key INT NOT NULL,                   

    rental_count    INT NOT NULL DEFAULT 1,         
    actual_duration INT,                           
    is_late         TINYINT(1) DEFAULT 0,           

    CONSTRAINT fk_rental_customer    FOREIGN KEY (customer_key)    REFERENCES Dim_Customer(customer_key),
    CONSTRAINT fk_rental_film        FOREIGN KEY (film_key)        REFERENCES Dim_Film(film_key),
    CONSTRAINT fk_rental_staff       FOREIGN KEY (store_staff_key) REFERENCES Dim_Store_Staff(store_staff_key),
    CONSTRAINT fk_rental_date        FOREIGN KEY (rental_date_key) REFERENCES Dim_Date(date_key)
);

CREATE TABLE IF NOT EXISTS Fact_Payment 
(
    payment_key     INT AUTO_INCREMENT PRIMARY KEY,
    payment_id      INT NOT NULL,                   
    customer_key    INT NOT NULL,
    film_key        INT NOT NULL,
    store_staff_key INT NOT NULL,
    payment_date_key INT NOT NULL,                  

    
    payment_amount  DECIMAL(5,2) NOT NULL,

    
    CONSTRAINT fk_payment_customer   FOREIGN KEY (customer_key)    REFERENCES Dim_Customer(customer_key),
    CONSTRAINT fk_payment_film       FOREIGN KEY (film_key)        REFERENCES Dim_Film(film_key),
    CONSTRAINT fk_payment_staff      FOREIGN KEY (store_staff_key) REFERENCES Dim_Store_Staff(store_staff_key),
    CONSTRAINT fk_payment_date       FOREIGN KEY (payment_date_key) REFERENCES Dim_Date(date_key)
);


-- Sample Analytical Queries (to validate the design)


-- Q1: Which films are rented most frequently?

-- SELECT f.title, SUM(r.rental_count) AS total_rentals
-- FROM Fact_Rental r JOIN Dim_Film f ON r.film_key = f.film_key
-- GROUP BY f.title ORDER BY total_rentals DESC LIMIT 10;


-- Q2: Which stores generate the highest revenue?

-- SELECT s.store_id, s.store_city, SUM(p.payment_amount) AS total_revenue
-- FROM Fact_Payment p JOIN Dim_Store_Staff s ON p.store_staff_key = s.store_staff_key
-- GROUP BY s.store_id, s.store_city ORDER BY total_revenue DESC;


-- Q3: Revenue by month and year

-- SELECT d.year, d.month_name, SUM(p.payment_amount) AS monthly_revenue
-- FROM Fact_Payment p JOIN Dim_Date d ON p.payment_date_key = d.date_key
-- GROUP BY d.year, d.month_number, d.month_name ORDER BY d.year, d.month_number;


-- Q4: Which film categories are most popular?

-- SELECT f.category_name, COUNT(*) AS rental_count
-- FROM Fact_Rental r JOIN Dim_Film f ON r.film_key = f.film_key
-- GROUP BY f.category_name ORDER BY rental_count DESC;


-- Q5: Late return analysis

-- SELECT f.title, SUM(r.is_late) AS late_returns
-- FROM Fact_Rental r JOIN Dim_Film f ON r.film_key = f.film_key
-- GROUP BY f.title HAVING late_returns > 0 ORDER BY late_returns DESC;
