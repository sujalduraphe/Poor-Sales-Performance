-- Module 03 - DATABASE OBJECTS: SEQUENCE, VIEW, INDEX, SYNONYM

CREATE SEQUENCE REVISION_SEQ START WITH 1 INCREMENT BY 1 NOCACHE;
CREATE SEQUENCE TRAINING_SEQ START WITH 1 INCREMENT BY 1 NOCACHE;

SELECT SEQUENCE_NAME, INCREMENT_BY, LAST_NUMBER FROM USER_SEQUENCES;

CREATE OR REPLACE VIEW V_PERFORMANCE AS
SELECT S.Salesman_ID,
       S.Salesman_Name,
       T.Territory_Name,
       A.Target_ID,
       A.FY_ID,
       A.Target_Amount,
       A.Actual_Sales,
       ROUND(A.Actual_Sales * 100 / NULLIF(A.Target_Amount, 0), 2) AS Achievement,
       A.Actual_Sales - A.Target_Amount AS Variance
FROM SALESMAN S
JOIN SALES_TARGET A ON S.Salesman_ID = A.Salesman_ID
JOIN TERRITORY T    ON A.Territory_ID = T.Territory_ID;

CREATE OR REPLACE VIEW V_TRAINING AS
SELECT S.Salesman_ID,
       S.Salesman_Name,
       P.Previous_Target,
       P.Previous_Sales,
       C.Current_Target
FROM SALESMAN S
JOIN (SELECT Salesman_ID,
             SUM(Target_Amount) AS Previous_Target,
             SUM(Actual_Sales)  AS Previous_Sales
      FROM SALES_TARGET
      WHERE FY_ID = '2025-26'
      GROUP BY Salesman_ID
      HAVING COUNT(Actual_Sales) = COUNT(*)) P
  ON S.Salesman_ID = P.Salesman_ID
JOIN (SELECT Salesman_ID,
             SUM(Target_Amount) AS Current_Target
      FROM SALES_TARGET
      WHERE FY_ID = '2026-27'
      GROUP BY Salesman_ID) C
  ON S.Salesman_ID = C.Salesman_ID
WHERE P.Previous_Sales < P.Previous_Target
AND   C.Current_Target > P.Previous_Target;

CREATE INDEX IDX_TARGET_YEAR ON SALES_TARGET (FY_ID);

CREATE SYNONYM PERFORMANCE_REPORT FOR V_PERFORMANCE;

SELECT * FROM V_PERFORMANCE ORDER BY Salesman_ID, FY_ID;
SELECT * FROM PERFORMANCE_REPORT WHERE FY_ID = '2025-26';
SELECT * FROM V_TRAINING;
SELECT INDEX_NAME, TABLE_NAME FROM USER_INDEXES WHERE INDEX_NAME = 'IDX_TARGET_YEAR';
SELECT SYNONYM_NAME, TABLE_NAME FROM USER_SYNONYMS;
