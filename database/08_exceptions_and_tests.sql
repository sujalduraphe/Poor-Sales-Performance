-- Module 08 - EXCEPTION HANDLING AND TEST CASES

-- PART A: EXCEPTION HANDLING

-- A1. Predefined exception NO_DATA_FOUND: salesman S999 does not exist
DECLARE
    v_name SALESMAN.Salesman_Name%TYPE;
BEGIN
    SELECT Salesman_Name INTO v_name FROM SALESMAN WHERE Salesman_ID = 'S999';
    DBMS_OUTPUT.PUT_LINE(v_name);
EXCEPTION
    WHEN NO_DATA_FOUND THEN
        DBMS_OUTPUT.PUT_LINE('NO_DATA_FOUND: Salesman S999 Not Found');
END;
/

-- A2. Predefined exception ZERO_DIVIDE: target 16 has a zero target
DECLARE
    v_sales  NUMBER;
    v_target NUMBER;
    v_pct    NUMBER;
BEGIN
    SELECT Actual_Sales, Target_Amount INTO v_sales, v_target
    FROM SALES_TARGET WHERE Target_ID = 16;

    v_pct := v_sales * 100 / v_target;
    DBMS_OUTPUT.PUT_LINE('Achievement: ' || v_pct);
EXCEPTION
    WHEN ZERO_DIVIDE THEN
        DBMS_OUTPUT.PUT_LINE('ZERO_DIVIDE: Target 16 has zero target - not evaluated');
END;
/

-- A3. Predefined exception TOO_MANY_ROWS: S001 has three targets
DECLARE
    v_target_id SALES_TARGET.Target_ID%TYPE;
BEGIN
    SELECT Target_ID INTO v_target_id FROM SALES_TARGET WHERE Salesman_ID = 'S001';
EXCEPTION
    WHEN TOO_MANY_ROWS THEN
        DBMS_OUTPUT.PUT_LINE('TOO_MANY_ROWS: S001 has more than one target - filter by year');
END;
/

-- A4. User-defined exception e_above_potential: Thane target vs potential
DECLARE
    v_target    NUMBER;
    v_potential NUMBER;
    e_above_potential EXCEPTION;
BEGIN
    SELECT SUM(Target_Amount) INTO v_target
    FROM SALES_TARGET WHERE Territory_ID = 'T002' AND FY_ID = '2026-27';

    SELECT Projected_Potential INTO v_potential
    FROM TERRITORY_POTENTIAL WHERE Study_ID = 102 AND Territory_ID = 'T002';

    IF v_target > v_potential THEN
        RAISE e_above_potential;
    END IF;
    DBMS_OUTPUT.PUT_LINE('Thane target is within potential');
EXCEPTION
    WHEN e_above_potential THEN
        DBMS_OUTPUT.PUT_LINE('e_above_potential: Thane target ' || v_target
                             || ' is above potential ' || v_potential);
END;
/

-- PART B: BOUNDARY TEST
-- Expected: 99 = below target, 100 = exactly achieved, 101 = above
SELECT ACHIEVEMENT_PCT(99000, 100000)  AS Just_Below,
       ACHIEVEMENT_PCT(100000, 100000) AS Exactly_At,
       ACHIEVEMENT_PCT(101000, 100000) AS Just_Above
FROM DUAL;

-- PART C: INVALID INPUT TESTS (errors EXPECTED)

-- C1. Duplicate primary key S001 -> expect ORA-00001 (PK_SALESMAN)
INSERT INTO SALESMAN VALUES ('S001', 'Duplicate Salesman', SYSDATE, 'Active');

-- C2. Target for unknown salesman S999 -> expect ORA-02291 (FK_ST_SALESMAN)
INSERT INTO SALES_TARGET VALUES (99, 'S999', 'T001', '2026-27', 500000, 400000);

-- C3. Negative target -> expect ORA-02290 (CK_ST_TARGET)
INSERT INTO SALES_TARGET VALUES (99, 'S006', 'T001', '2025-26', -500000, 400000);

-- C4. Second target for same salesman, territory and year -> expect ORA-00001 (UQ_ST_SM_TERR_FY)
INSERT INTO SALES_TARGET VALUES (99, 'S001', 'T001', '2024-25', 500000, 400000);

-- C5. Delete a salesman who has targets -> expect ORA-02292 (child record found)
DELETE FROM SALESMAN WHERE Salesman_ID = 'S001';

-- C6. Year that ends before it starts -> expect ORA-02290 (CK_FY_DATES)
INSERT INTO FINANCIAL_YEAR VALUES ('2027-28', DATE '2028-03-31', DATE '2027-04-01', NULL);

-- C7. Invalid date 31-Feb -> expect ORA-01839
SELECT TO_DATE('31-02-2026', 'DD-MM-YYYY') FROM DUAL;

-- C8. Missing salesman name (NULL) -> expect ORA-01400
INSERT INTO SALESMAN VALUES ('S009', NULL, SYSDATE, 'Active');

-- C9. Invalid status 'Retired' -> expect ORA-02290 (CK_SALESMAN_STATUS)
INSERT INTO SALESMAN VALUES ('S009', 'Test Person', SYSDATE, 'Retired');

-- C10. REVISE_TARGET with negative value -> expect ORA-20001
EXEC REVISE_TARGET(11, -5000)

-- C11. REVISE_TARGET with unknown target ID -> expect ORA-20002
EXEC REVISE_TARGET(999, 500000)

-- C12. REVISE_TARGET on closed year 2025-26 -> expect ORA-20003
EXEC REVISE_TARGET(6, 450000)

-- C13. Overlapping assignment for S002 -> expect ORA-20004 (trigger)
INSERT INTO TERRITORY_ASSIGNMENT VALUES (8, 'S002', 'T003', DATE '2025-01-01', NULL);

-- Failed statements change nothing - the counts are the same as before
SELECT COUNT(*) AS Salesmen    FROM SALESMAN;
SELECT COUNT(*) AS Targets     FROM SALES_TARGET;
SELECT COUNT(*) AS Assignments FROM TERRITORY_ASSIGNMENT;
SELECT COUNT(*) AS Revisions   FROM TARGET_REVISION;
