-- Module 04 - SQL QUERY BANK

-- PART A: SELECT, OPERATORS, FUNCTIONS

-- A1. All columns, then specific columns with an alias
SELECT * FROM SALESMAN;
SELECT Salesman_ID, Salesman_Name AS Name FROM SALESMAN;

-- A2. Comparison + AND: who missed the 2025-26 target?
SELECT * FROM SALES_TARGET
WHERE FY_ID = '2025-26'
AND Actual_Sales < Target_Amount;

-- A3. OR, IN, BETWEEN, LIKE
SELECT * FROM TERRITORY WHERE Territory_Name = 'Mumbai' OR Territory_Name = 'Thane';
SELECT * FROM TERRITORY WHERE Territory_Name IN ('Mumbai', 'Pune', 'Thane');
SELECT * FROM SALES_TARGET WHERE Target_Amount BETWEEN 400000 AND 600000 ORDER BY Target_ID;
SELECT * FROM SALESMAN WHERE Salesman_Name LIKE 'A%';

-- A4. ORDER BY: biggest targets first
SELECT * FROM SALES_TARGET ORDER BY Target_Amount DESC, Target_ID;

-- A5. Concatenation (||) and arithmetic
SELECT Salesman_ID || ' - ' || Salesman_Name AS Salesman_Details FROM SALESMAN;

SELECT Target_ID, Target_Amount, Actual_Sales,
       Actual_Sales - Target_Amount AS Variance
FROM SALES_TARGET;

-- A6. Character functions
SELECT Salesman_Name,
       UPPER(Salesman_Name)        AS Upper_Name,
       LOWER(Salesman_Name)        AS Lower_Name,
       LENGTH(Salesman_Name)       AS Name_Length,
       SUBSTR(Salesman_Name, 1, 4) AS Short_Name
FROM SALESMAN;

-- A7. Number functions
SELECT ROUND(77.567, 2) AS Round_Value,
       TRUNC(77.567, 2) AS Trunc_Value,
       MOD(17, 5)       AS Mod_Value
FROM DUAL;

SELECT Target_ID, ABS(Actual_Sales - Target_Amount) AS Gap_Amount FROM SALES_TARGET;

-- A8. Date functions: how long has each salesman worked?
SELECT Salesman_Name,
       Join_Date,
       ADD_MONTHS(Join_Date, 6)                   AS Probation_End,
       ROUND(MONTHS_BETWEEN(SYSDATE, Join_Date))  AS Months_Worked
FROM SALESMAN;

-- A9. Conversion functions: TO_CHAR, TO_DATE, TO_NUMBER
SELECT Salesman_Name, TO_CHAR(Join_Date, 'DD-MM-YYYY') AS Joined FROM SALESMAN;

SELECT TO_DATE('01-04-2026', 'DD-MM-YYYY') AS FY_Start,
       TO_NUMBER('500000')                 AS Number_Value
FROM DUAL;

-- A10. General functions: NVL, NVL2, NULLIF (missing sales, zero targets)
SELECT Target_ID,
       NVL(TO_CHAR(Actual_Sales), 'Not Recorded')   AS Sales,
       NVL2(Actual_Sales, 'Entered', 'Pending')      AS Entry_Status,
       Actual_Sales * 100 / NULLIF(Target_Amount, 0) AS Achievement
FROM SALES_TARGET;

-- PART B: AGGREGATES, SUBQUERIES, JOINS

-- B1. COUNT
SELECT COUNT(*) AS Total_Salesmen FROM SALESMAN;

-- B2. SUM, AVG, MIN, MAX of last year's sales
SELECT SUM(Actual_Sales) AS Total_Sales,
       AVG(Actual_Sales) AS Average_Sales,
       MIN(Actual_Sales) AS Lowest_Sales,
       MAX(Actual_Sales) AS Highest_Sales
FROM SALES_TARGET
WHERE FY_ID = '2025-26';

-- B3. GROUP BY: total sales per year
SELECT FY_ID, SUM(Actual_Sales) AS Total_Sales
FROM SALES_TARGET
GROUP BY FY_ID
ORDER BY FY_ID;

-- B4. HAVING: territories with a 2026-27 target above 5 lakh
SELECT Territory_ID, SUM(Target_Amount) AS Total_Target
FROM SALES_TARGET
WHERE FY_ID = '2026-27'
GROUP BY Territory_ID
HAVING SUM(Target_Amount) > 500000;

-- B5. Single-row subquery: who sold more than last year's average?
SELECT * FROM SALES_TARGET
WHERE FY_ID = '2025-26'
AND Actual_Sales > (SELECT AVG(Actual_Sales)
                    FROM SALES_TARGET
                    WHERE FY_ID = '2025-26');

-- B6. Multiple-row subquery (IN): salesmen who missed last year's target
SELECT * FROM SALESMAN
WHERE Salesman_ID IN (SELECT Salesman_ID
                      FROM SALES_TARGET
                      WHERE FY_ID = '2025-26'
                      AND Actual_Sales < Target_Amount);

-- B7. INNER JOIN: salesman name with each target
SELECT S.Salesman_Name, T.FY_ID, T.Target_Amount
FROM SALESMAN S
INNER JOIN SALES_TARGET T ON S.Salesman_ID = T.Salesman_ID
ORDER BY S.Salesman_ID, T.FY_ID;

-- B8. LEFT JOIN: every salesman, even with no 2025-26 record (Sneha shows NULL)
SELECT S.Salesman_Name, T.Actual_Sales
FROM SALESMAN S
LEFT JOIN SALES_TARGET T
       ON S.Salesman_ID = T.Salesman_ID
      AND T.FY_ID = '2025-26'
ORDER BY S.Salesman_ID;

-- B9. Multi-table join (3 tables): salesman, territory, target
SELECT S.Salesman_Name, T.Territory_Name, A.FY_ID, A.Target_Amount, A.Actual_Sales
FROM SALESMAN S
JOIN SALES_TARGET A ON S.Salesman_ID = A.Salesman_ID
JOIN TERRITORY T    ON A.Territory_ID = T.Territory_ID
ORDER BY S.Salesman_ID, A.FY_ID;

-- PART C: CASE QUESTIONS

-- Q1. Salesman assignments to territories over time (territory changes)
SELECT S.Salesman_Name,
       T.Territory_Name,
       A.Start_Date,
       NVL(TO_CHAR(A.End_Date, 'DD-MON-YY'), 'Current') AS End_Date
FROM TERRITORY_ASSIGNMENT A
JOIN SALESMAN S  ON A.Salesman_ID = S.Salesman_ID
JOIN TERRITORY T ON A.Territory_ID = T.Territory_ID
ORDER BY S.Salesman_Name, A.Start_Date;

-- Q1a. Who covered Mumbai on 15-Oct-2025? (expect Amit Sharma)
SELECT S.Salesman_Name
FROM TERRITORY_ASSIGNMENT A
JOIN SALESMAN S ON A.Salesman_ID = S.Salesman_ID
WHERE A.Territory_ID = 'T001'
AND DATE '2025-10-15' BETWEEN A.Start_Date AND NVL(A.End_Date, DATE '9999-12-31');

-- Q1b. Does every target match an assignment for that year? (expect no rows)
SELECT ST.Target_ID
FROM SALES_TARGET ST
JOIN FINANCIAL_YEAR F ON ST.FY_ID = F.FY_ID
WHERE NOT EXISTS (SELECT 1
                  FROM TERRITORY_ASSIGNMENT A
                  WHERE A.Salesman_ID  = ST.Salesman_ID
                  AND   A.Territory_ID = ST.Territory_ID
                  AND   A.Start_Date  <= F.End_Date
                  AND   NVL(A.End_Date, DATE '9999-12-31') >= F.Start_Date);

-- Q2. Last year's target, last year's sales and current target - nothing overwritten
SELECT S.Salesman_Name,
       P.Target_Amount AS Last_Target,
       P.Actual_Sales  AS Last_Sales,
       C.Target_Amount AS Current_Target
FROM SALESMAN S
LEFT JOIN SALES_TARGET P ON S.Salesman_ID = P.Salesman_ID AND P.FY_ID = '2025-26'
LEFT JOIN SALES_TARGET C ON S.Salesman_ID = C.Salesman_ID AND C.FY_ID = '2026-27'
ORDER BY S.Salesman_ID;

-- Q3a. Salesman achievement and variance, 2025-26
SELECT Salesman_Name, Territory_Name, Target_Amount, Actual_Sales, Achievement, Variance
FROM V_PERFORMANCE
WHERE FY_ID = '2025-26'
ORDER BY Salesman_ID;

-- Q3b. Territory achievement and variance, 2025-26
SELECT Territory_Name,
       SUM(Target_Amount) AS Total_Target,
       SUM(Actual_Sales)  AS Total_Sales,
       ROUND(SUM(Actual_Sales) * 100 / NULLIF(SUM(Target_Amount), 0), 2) AS Achievement,
       SUM(Actual_Sales) - SUM(Target_Amount) AS Variance
FROM V_PERFORMANCE
WHERE FY_ID = '2025-26'
GROUP BY Territory_Name
ORDER BY Territory_Name;

-- Q3c. Company growth vs market growth (expect market 15, company 8, gap 7)
SELECT F.Industry_Growth_Pct AS Market_Growth,
       ROUND((B.Sales - A.Sales) * 100 / NULLIF(A.Sales, 0), 2) AS Company_Growth,
       F.Industry_Growth_Pct - ROUND((B.Sales - A.Sales) * 100 / NULLIF(A.Sales, 0), 2) AS Gap
FROM FINANCIAL_YEAR F,
     (SELECT SUM(Actual_Sales) AS Sales FROM SALES_TARGET WHERE FY_ID = '2024-25') A,
     (SELECT SUM(Actual_Sales) AS Sales FROM SALES_TARGET WHERE FY_ID = '2025-26') B
WHERE F.FY_ID = '2025-26';

-- Q3d. Salesman-wise growth, 2024-25 to 2025-26
SELECT S.Salesman_Name,
       A.Actual_Sales AS Previous_Sales,
       B.Actual_Sales AS Latest_Sales,
       ROUND((B.Actual_Sales - A.Actual_Sales) * 100 / NULLIF(A.Actual_Sales, 0), 2) AS Growth
FROM SALESMAN S
JOIN SALES_TARGET A ON S.Salesman_ID = A.Salesman_ID AND A.FY_ID = '2024-25'
JOIN SALES_TARGET B ON S.Salesman_ID = B.Salesman_ID AND B.FY_ID = '2025-26'
ORDER BY S.Salesman_ID;

-- Q3e. Territory-wise growth, 2024-25 to 2025-26
SELECT T.Territory_Name,
       A.Actual_Sales AS Previous_Sales,
       B.Actual_Sales AS Latest_Sales,
       ROUND((B.Actual_Sales - A.Actual_Sales) * 100 / NULLIF(A.Actual_Sales, 0), 2) AS Growth
FROM TERRITORY T
JOIN SALES_TARGET A ON T.Territory_ID = A.Territory_ID AND A.FY_ID = '2024-25'
JOIN SALES_TARGET B ON T.Territory_ID = B.Territory_ID AND B.FY_ID = '2025-26'
ORDER BY T.Territory_Name;

-- Q3f. Current target vs market potential, 2026-27
SELECT T.Territory_Name,
       SUM(S.Target_Amount) AS Total_Target,
       P.Projected_Potential,
       CASE
           WHEN SUM(S.Target_Amount) > P.Projected_Potential THEN 'Review'
           WHEN SUM(S.Target_Amount) = P.Projected_Potential THEN 'Equal (boundary)'
           ELSE 'Within potential'
       END AS Status
FROM SALES_TARGET S
JOIN TERRITORY T           ON S.Territory_ID = T.Territory_ID
JOIN TERRITORY_POTENTIAL P ON S.Territory_ID = P.Territory_ID
WHERE S.FY_ID = '2026-27'
AND   P.Study_ID = 102
GROUP BY T.Territory_Name, P.Projected_Potential
ORDER BY T.Territory_Name;

-- Q4. Training list: missed last year's target AND higher current target
SELECT * FROM V_TRAINING;

-- Q6a. Zero target, NULL sales and no record - current year 2026-27
SELECT S.Salesman_Name,
       CASE
           WHEN A.Target_ID IS NULL    THEN 'No record for year'
           WHEN A.Actual_Sales IS NULL THEN 'Sales not recorded'
           WHEN A.Target_Amount = 0    THEN 'Zero target - not evaluated'
           ELSE ROUND(A.Actual_Sales * 100 / A.Target_Amount, 2) || '%'
       END AS Achievement_Status
FROM SALESMAN S
LEFT JOIN SALES_TARGET A ON S.Salesman_ID = A.Salesman_ID AND A.FY_ID = '2026-27'
ORDER BY S.Salesman_ID;

-- Q6b. Same report for 2025-26 (Sneha has no record that year)
SELECT S.Salesman_Name,
       CASE
           WHEN A.Target_ID IS NULL    THEN 'No record for year'
           WHEN A.Actual_Sales IS NULL THEN 'Sales not recorded'
           WHEN A.Target_Amount = 0    THEN 'Zero target - not evaluated'
           ELSE ROUND(A.Actual_Sales * 100 / A.Target_Amount, 2) || '%'
       END AS Achievement_Status
FROM SALESMAN S
LEFT JOIN SALES_TARGET A ON S.Salesman_ID = A.Salesman_ID AND A.FY_ID = '2025-26'
ORDER BY S.Salesman_ID;
