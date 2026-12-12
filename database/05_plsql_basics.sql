-- Module 05 - PL/SQL BASICS

-- 1. Anonymous block: declarations, comments, executable and exception sections
/* Multi-line comment:
   counts the salesmen and prints the result */
DECLARE
    v_total NUMBER; -- single-line comment: holds the count
BEGIN
    SELECT COUNT(*) INTO v_total FROM SALESMAN;
    DBMS_OUTPUT.PUT_LINE('Total Salesmen: ' || v_total);
EXCEPTION
    WHEN OTHERS THEN
        DBMS_OUTPUT.PUT_LINE('Error: ' || SQLERRM);
END;
/

-- 2. IF / ELSIF / ELSE: give target 6 (Amit, 2025-26) a performance band
DECLARE
    v_sales  SALES_TARGET.Actual_Sales%TYPE;
    v_target SALES_TARGET.Target_Amount%TYPE;
    v_pct    NUMBER;
BEGIN
    SELECT Actual_Sales, Target_Amount
    INTO   v_sales, v_target
    FROM   SALES_TARGET
    WHERE  Target_ID = 6;

    IF v_sales IS NULL OR v_target = 0 THEN
        DBMS_OUTPUT.PUT_LINE('Target 6: cannot evaluate');
    ELSE
        v_pct := ROUND(v_sales * 100 / v_target, 2);

        IF v_pct >= 100 THEN
            DBMS_OUTPUT.PUT_LINE('Target 6: ' || v_pct || '% - Achieved');
        ELSIF v_pct >= 80 THEN
            DBMS_OUTPUT.PUT_LINE('Target 6: ' || v_pct || '% - Near target');
        ELSE
            DBMS_OUTPUT.PUT_LINE('Target 6: ' || v_pct || '% - Below target');
        END IF;
    END IF;
END;
/

-- 3. Basic LOOP with EXIT WHEN: print the three financial years
DECLARE
    v_year NUMBER := 2024;
BEGIN
    LOOP
        DBMS_OUTPUT.PUT_LINE('Financial year ' || v_year || '-' || MOD(v_year + 1, 100));
        v_year := v_year + 1;
        EXIT WHEN v_year > 2026;
    END LOOP;
END;
/

-- 4. WHILE loop: years needed to double sales at 8% (company) and 15% (market)
DECLARE
    v_sales NUMBER := 100;
    v_years NUMBER := 0;
BEGIN
    WHILE v_sales < 200 LOOP
        v_sales := v_sales * 1.08;
        v_years := v_years + 1;
    END LOOP;
    DBMS_OUTPUT.PUT_LINE('At 8% growth sales double in ' || v_years || ' years');

    v_sales := 100;
    v_years := 0;
    WHILE v_sales < 200 LOOP
        v_sales := v_sales * 1.15;
        v_years := v_years + 1;
    END LOOP;
    DBMS_OUTPUT.PUT_LINE('At 15% growth sales double in ' || v_years || ' years');
END;
/

-- 5. FOR loop: list every 2025-26 target with its variance
BEGIN
    FOR r IN (SELECT Salesman_Name, Target_Amount, Actual_Sales, Variance
              FROM V_PERFORMANCE
              WHERE FY_ID = '2025-26'
              ORDER BY Salesman_ID) LOOP
        DBMS_OUTPUT.PUT_LINE(r.Salesman_Name || ': target ' || r.Target_Amount
                             || ', sales ' || r.Actual_Sales
                             || ', variance ' || r.Variance);
    END LOOP;
END;
/

-- 6. Records: table-based (%ROWTYPE) and programmer-defined (TYPE ... RECORD)
DECLARE
    r_salesman SALESMAN%ROWTYPE;

    TYPE t_year_summary IS RECORD (
        fy_id        VARCHAR2(7),
        total_target NUMBER,
        total_sales  NUMBER
    );
    r_summary t_year_summary;
BEGIN
    SELECT * INTO r_salesman FROM SALESMAN WHERE Salesman_ID = 'S005';
    DBMS_OUTPUT.PUT_LINE('Salesman record: ' || r_salesman.Salesman_ID || ' '
                         || r_salesman.Salesman_Name || ', joined '
                         || TO_CHAR(r_salesman.Join_Date, 'DD-MM-YYYY'));

    SELECT FY_ID, SUM(Target_Amount), SUM(Actual_Sales)
    INTO   r_summary.fy_id, r_summary.total_target, r_summary.total_sales
    FROM   SALES_TARGET
    WHERE  FY_ID = '2025-26'
    GROUP BY FY_ID;
    DBMS_OUTPUT.PUT_LINE('Year record: ' || r_summary.fy_id || ' target '
                         || r_summary.total_target || ', sales ' || r_summary.total_sales);
END;
/
