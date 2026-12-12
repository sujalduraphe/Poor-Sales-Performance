-- Module 07 - TRANSACTIONS: SAVEPOINT, ROLLBACK, COMMIT

-- T1. Unit of work: target update + its history row (written by the trigger)
SAVEPOINT BEFORE_REVISION;

EXEC REVISE_TARGET(11, 400000, 'Thane target exceeds potential')

SELECT * FROM SALES_TARGET WHERE Target_ID = 11;
SELECT * FROM TARGET_REVISION;

ROLLBACK TO BEFORE_REVISION;

-- After ROLLBACK: target 11 is back to 600000 and the history row is gone
SELECT * FROM SALES_TARGET WHERE Target_ID = 11;
SELECT * FROM TARGET_REVISION;

-- T2. Examiner change: Thane potential raised from 1,000,000 to 1,300,000
SAVEPOINT BEFORE_POTENTIAL_CHANGE;

UPDATE TERRITORY_POTENTIAL
SET    Projected_Potential = 1300000
WHERE  Study_ID = 102 AND Territory_ID = 'T002';

-- Now only Nagpur is above potential
SELECT T.Territory_Name, SUM(S.Target_Amount) AS Total_Target, P.Projected_Potential
FROM SALES_TARGET S
JOIN TERRITORY T           ON S.Territory_ID = T.Territory_ID
JOIN TERRITORY_POTENTIAL P ON S.Territory_ID = P.Territory_ID
WHERE S.FY_ID = '2026-27' AND P.Study_ID = 102
GROUP BY T.Territory_Name, P.Projected_Potential
HAVING SUM(S.Target_Amount) > P.Projected_Potential;

ROLLBACK TO BEFORE_POTENTIAL_CHANGE;

-- After ROLLBACK: Thane potential is 1,000,000 again
SELECT Projected_Potential FROM TERRITORY_POTENTIAL
WHERE Study_ID = 102 AND Territory_ID = 'T002';

-- T3. MERGE in SQL: upload mid-year sales for 2026-27
-- (updates rows that exist, inserts rows that do not)
SAVEPOINT BEFORE_SALES_UPLOAD;

MERGE INTO SALES_TARGET T
USING (SELECT 11 AS Target_ID, 'S001' AS Salesman_ID, 'T002' AS Territory_ID,
              '2026-27' AS FY_ID, 600000 AS Target_Amount, 150000 AS Actual_Sales FROM DUAL
       UNION ALL
       SELECT 17, 'S006', 'T002', '2026-27', 100000, 20000 FROM DUAL) U
ON (T.Target_ID = U.Target_ID)
WHEN MATCHED THEN
    UPDATE SET T.Actual_Sales = U.Actual_Sales
WHEN NOT MATCHED THEN
    INSERT (Target_ID, Salesman_ID, Territory_ID, FY_ID, Target_Amount, Actual_Sales)
    VALUES (U.Target_ID, U.Salesman_ID, U.Territory_ID, U.FY_ID, U.Target_Amount, U.Actual_Sales);

SELECT * FROM SALES_TARGET WHERE Target_ID IN (11, 17);

ROLLBACK TO BEFORE_SALES_UPLOAD;

-- After ROLLBACK: target 11 sales are NULL again and target 17 is gone
SELECT * FROM SALES_TARGET WHERE Target_ID IN (11, 17);

-- T4. INSERT, UPDATE and DELETE inside PL/SQL on a test salesman
SAVEPOINT BEFORE_DML;

BEGIN
    INSERT INTO SALESMAN VALUES ('S008', 'Test Salesman', SYSDATE, 'Active');
    DBMS_OUTPUT.PUT_LINE('Inserted rows: ' || SQL%ROWCOUNT);

    UPDATE SALESMAN SET Status = 'Inactive' WHERE Salesman_ID = 'S008';
    DBMS_OUTPUT.PUT_LINE('Updated rows: ' || SQL%ROWCOUNT);

    DELETE FROM SALESMAN WHERE Salesman_ID = 'S008';
    DBMS_OUTPUT.PUT_LINE('Deleted rows: ' || SQL%ROWCOUNT);
END;
/

ROLLBACK TO BEFORE_DML;

-- COMMIT: save the work done so far (the training rows from module 06)
COMMIT;

SELECT COUNT(*) AS Salesmen FROM SALESMAN;
SELECT COUNT(*) AS Targets  FROM SALES_TARGET;
