use ecomm;

select * from customer_churn;

select distinct WarehouseToHome from customer_churn;
select count(*) from customer_churn;
select avg(tenure) from customer_churn;
select avg(WarehouseToHome) from customer_churn;
select churn, count(*) from customer_churn group by churn;

-- disable safe updates--
set sql_safe_updates = 0;

set @WarehouseToHome_avg = (select avg(WarehouseToHome) from customer_churn);
select @WarehouseToHome_avg;

UPDATE customer_churn
SET WarehouseToHome = @WarehouseToHome_avg
WHERE WarehouseToHome IS  NULL;

set @HourSpendOnApp_avg = (select avg(HourSpendOnApp) from customer_churn);
select @HourSpendOnApp_avg;

UPDATE customer_churn
SET HourSpendOnApp = @HourSpendOnApp_avg
WHERE HourSpendOnApp IS  NULL;

set @OrderAmountHikeFromlastYear_avg = (select avg(OrderAmountHikeFromlastYear) from customer_churn);
select @OrderAmountHikeFromlastYear_avg;

UPDATE customer_churn
SET  OrderAmountHikeFromlastYear= @OrderAmountHikeFromlastYear_avg
WHERE OrderAmountHikeFromlastYear IS  NULL;

set @DaySinceLastOrder_avg = (select avg(DaySinceLastOrder) from customer_churn);
select @DaySinceLastOrder_avg;

UPDATE customer_churn
SET DaySinceLastOrder = @DaySinceLastOrder_avg
WHERE DaySinceLastOrder IS  NULL;

set @Tenure_mode = (select Tenure from customer_churn group by Tenure order by count(*) desc limit 1);
select @Tenure_mode;

-- Tenure--
 UPDATE customer_churn
 set Tenure = @Tenure_mode
 where Tenure is null;
 
 -- Couponused--
 UPDATE customer_churn
SET CouponUsed = (
    SELECT CouponUsed
    FROM (
        SELECT CouponUsed, COUNT(*) AS freq
        FROM customer_churn
        WHERE CouponUsed IS NOT NULL
        GROUP BY CouponUsed
        ORDER BY freq DESC
        LIMIT 1
    ) AS mode_val
)
WHERE CouponUsed IS NULL;

-- Ordercount--
UPDATE customer_churn
SET OrderCount = (
    SELECT OrderCount
    FROM (
        SELECT OrderCount, COUNT(*) AS freq
        FROM customer_churn
        WHERE OrderCount IS NOT NULL
        GROUP BY OrderCount
        ORDER BY freq DESC
        LIMIT 1
    ) AS mode_val
)
WHERE OrderCount IS NULL;

-- delete 'WarehouseToHome > 100'--
DELETE FROM customer_churn
WHERE WarehouseToHome > 100;

-- Dealing with Inconsistencies--

-- Update 'Phone' to 'Mobile Phone' in PreferredLoginDevice
UPDATE customer_churn
SET PreferredLoginDevice = 'Mobile Phone'
WHERE PreferredLoginDevice = 'Phone';

-- Update 'Mobile' to 'Mobile Phone' in PreferedOrderCat
UPDATE customer_churn
SET PreferedOrderCat = 'Mobile Phone'
WHERE PreferedOrderCat = 'Mobile';

-- Replace 'COD' with 'Cash on Delivery'
UPDATE customer_churn
SET PreferredPaymentMode = 'Cash on Delivery'
WHERE PreferredPaymentMode = 'COD';

-- Replace 'CC' with 'Credit Card'
UPDATE customer_churn
SET PreferredPaymentMode = 'Credit Card'
WHERE PreferredPaymentMode = 'CC';

-- Data Transformation--

-- Column Renaming--
ALTER TABLE customer_churn
RENAME COLUMN PreferedOrderCat TO PreferredOrderCat;

ALTER TABLE customer_churn
RENAME COLUMN HourSpendOnApp TO HoursSpentOnApp;

-- Creating New Columns--

-- ComplaintReceived column
ALTER TABLE customer_churn
ADD COLUMN ComplaintReceived VARCHAR(3);

UPDATE customer_churn
SET ComplaintReceived = CASE
    WHEN Complain = 1 THEN 'Yes'
    ELSE 'No'
END;

-- ChurnStatus column
ALTER TABLE customer_churn
ADD COLUMN ChurnStatus VARCHAR(8);

UPDATE customer_churn
SET ChurnStatus = CASE
    WHEN Churn = 1 THEN 'Churned'
    ELSE 'Active'
END;

-- Column Dropping--
ALTER TABLE customer_churn
DROP COLUMN Churn;

ALTER TABLE customer_churn
DROP COLUMN Complain;

--  count of churned and active customers --
SELECT ChurnStatus, COUNT(*) AS CustomerCount
FROM customer_churn
GROUP BY ChurnStatus;

-- average tenure and total cashback amount of customers --
SELECT 
  ROUND(AVG(Tenure), 2) AS AvgTenure,
  SUM(CashbackAmount) AS TotalCashback
FROM customer_churn
WHERE ChurnStatus = 'Churned';

--  percentage of churned customers who complained--
SELECT 
  ROUND(
    100.0 * COUNT(*) / 
    (SELECT COUNT(*) FROM customer_churn WHERE ChurnStatus = 'Churned'),
  2) AS ComplaintPercentage
FROM customer_churn
WHERE ChurnStatus = 'Churned' AND ComplaintReceived = 'Yes';

-- city tier with  highest churn in  Laptop & Accessory category--
SELECT CityTier, COUNT(*) AS ChurnedCount
FROM customer_churn
WHERE ChurnStatus = 'Churned' AND PreferredOrderCat = 'Laptop & Accessory'
GROUP BY CityTier
ORDER BY ChurnedCount DESC
LIMIT 1;

-- Most preferred payment mode among active customers
SELECT PreferredPaymentMode, COUNT(*) AS Count
FROM customer_churn
WHERE ChurnStatus = 'Active'
GROUP BY PreferredPaymentMode
ORDER BY Count DESC
LIMIT 1;

-- Total order amount hike for single mobile-ordering customers
SELECT SUM(OrderAmountHikeFromlastYear) AS TotalHike
FROM customer_churn
WHERE MaritalStatus = 'Single' AND PreferredLoginDevice = 'Mobile Phone';

-- Average number of devices for UPI users
SELECT AVG(NumberOfDeviceRegistered) AS AvgDevices
FROM customer_churn
WHERE PreferredPaymentMode = 'UPI';

-- City tier with highest number of customers
SELECT CityTier, COUNT(*) AS Count
FROM customer_churn
GROUP BY CityTier
ORDER BY Count DESC
LIMIT 1;

-- Gender with highest coupon usage
SELECT Gender, SUM(CouponUsed) AS TotalCoupons
FROM customer_churn
GROUP BY Gender
ORDER BY TotalCoupons DESC
LIMIT 1;

-- Number of customers and max app hours per order category
SELECT PreferredOrderCat, COUNT(*) AS CustomerCount, MAX(HoursSpentOnApp) AS MaxHours
FROM customer_churn
GROUP BY PreferredOrderCat;

-- Total order count for credit card users with max satisfaction
SELECT SUM(OrderCount) AS TotalOrders
FROM customer_churn
WHERE PreferredPaymentMode = 'Credit Card'
  AND SatisfactionScore = (SELECT MAX(SatisfactionScore) FROM customer_churn);

-- Average satisfaction score of customers who complained
SELECT AVG(SatisfactionScore) AS AvgSatisfaction
FROM customer_churn
WHERE ComplaintReceived = 'Yes';

-- Preferred order category among customers using >5 coupons
SELECT PreferredOrderCat, COUNT(*) AS Count
FROM  customer_churn
WHERE CouponUsed > 5
GROUP BY PreferredOrderCat
ORDER BY Count DESC
LIMIT 1;

-- Top 3 order categories by average cashback
SELECT PreferredOrderCat, AVG(CashbackAmount) AS AvgCashback
FROM  customer_churn
GROUP BY PreferredOrderCat
ORDER BY AvgCashback DESC
LIMIT 3;

-- Preferred payment modes for customers with avg tenure = 10 and >500 orders
SELECT PreferredPaymentMode, COUNT(*) AS Count
FROM  customer_churn
WHERE Tenure = 10 AND OrderCount > 500
GROUP BY PreferredPaymentMode;

-- Churn status by warehouse-home distance category
SELECT
  CASE
    WHEN WarehouseToHome <= 5 THEN 'Very Close Distance'
    WHEN WarehouseToHome <= 10 THEN 'Close Distance'
    WHEN WarehouseToHome <= 15 THEN 'Moderate Distance'
    ELSE 'Far Distance'
  END AS DistanceCategory,
  ChurnStatus,
  COUNT(*) AS Count
FROM customer_churn
GROUP BY DistanceCategory, ChurnStatus;

-- Order details for married Tier-1 customers with above-average orders
SELECT *
FROM customer_churn
WHERE MaritalStatus = 'Married'
  AND CityTier = 1
  AND OrderCount > (SELECT AVG(OrderCount) FROM customer_churn);
  
    
--  a) Create a ‘customer_returns’ table

-- Create the table

CREATE Table customer_churn_returns (
  ReturnID INT PRIMARY KEY,
  CustomerID INT,
  ReturnDate DATE,
  RefundAmount INT
);

INSERT INTO customer_churn_returns (ReturnID, CustomerID, ReturnDate, RefundAmount) VALUES
(1001, 50022, '2023-01-01', 2130),
(1002, 50316, '2023-01-23', 2000),
(1003, 51099, '2023-02-14', 2290),
(1004, 52321, '2023-03-08', 2510),
(1005, 52928, '2023-03-20', 3000),
(1006, 53749, '2023-04-17', 1740),
(1007, 54206, '2023-04-21', 3250),
(1008, 54838, '2023-04-30', 1990);

SELECT 
    ReturnID,
    CustomerID,
    ReturnDate,
    RefundAmount
FROM 
   customer_churn_returns  
JOIN 
  customer_churn ON CustomerID = CustomerID
WHERE 
    ChurnStatus = 'Churned' AND 
    ComplaintReceived = 'Yes';










