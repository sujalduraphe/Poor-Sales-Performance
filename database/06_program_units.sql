-- Module 06 - STORED PROGRAM UNITS

CREATE OR REPLACE FUNCTION ACHIEVEMENT_PCT (
    P_Sales  IN NUMBER,
    P_Target IN NUMBER
) RETURN NUMBER
IS
BEGIN
    IF P_Target IS NULL OR P_Target = 0 OR P_Sales IS NULL THEN
        RETURN NULL;
    ELSE
        RETURN ROUND(P_Sales * 100 / P_Target, 2);
    END IF;
END;
/
SHOW ERRORS FUNCTION ACHIEVEMENT_PCT

CREATE OR REPLACE TRIGGER TRG_TARGET_CHANGE
AFTER UPDATE OF Target_Amount ON SALES_TARGET
FOR EACH ROW
BEGIN
    IF :OLD.Target_Amount <> :NEW.Target_Amount THEN
        INSERT INTO TARGET_REVISION
            (Revision_ID, Target_ID, Old_Target, New_Target,
             Revision_Date, Reason, Approved_By)
        VALUES
            (REVISION_SEQ.NEXTVAL,
             :OLD.Target_ID, :OLD.Target_Amount, :NEW.Target_Amount,
             SYSDATE, 'Target Revised', USER);
    END IF;
END;
/
SHOW ERRORS TRIGGER TRG_TARGET_CHANGE

CREATE OR REPLACE TRIGGER TRG_ASSIGNMENT_OVERLAP
AFTER INSERT OR UPDATE ON TERRITORY_ASSIGNMENT
DECLARE
    v_overlaps NUMBER;
BEGIN
    SELECT COUNT(*) INTO v_overlaps
    FROM TERRITORY_ASSIGNMENT A
    JOIN TERRITORY_ASSIGNMENT B
      ON  A.Salesman_ID = B.Salesman_ID
      AND A.Assignment_ID < B.Assignment_ID
      AND A.Start_Date <= NVL(B.End_Date, DATE '9999-12-31')
      AND B.Start_Date <= NVL(A.End_Date, DATE '9999-12-31');

    IF v_overlaps > 0 THEN
        RAISE_APPLICATION_ERROR(-20004,
            'Overlapping territory assignment for the same salesman');
    END IF;
END;
/
SHOW ERRORS TRIGGER TRG_ASSIGNMENT_OVERLAP

CREATE OR REPLACE PROCEDURE REVISE_TARGET (
    P_Target_ID  IN NUMBER,
    P_New_Target IN NUMBER,
    P_Reason     IN VARCHAR2 DEFAULT 'Target Revised'
)
IS
    v_old_target  SALES_TARGET.Target_Amount%TYPE;
    v_year_end    FINANCIAL_YEAR.End_Date%TYPE;
    v_revision_id TARGET_REVISION.Revision_ID%TYPE;
    e_closed_year EXCEPTION;
BEGIN
    IF P_New_Target IS NULL OR P_New_Target < 0 THEN
        RAISE_APPLICATION_ERROR(-20001, 'Invalid Target: cannot be NULL or negative');
    END IF;

    SELECT S.Target_Amount, F.End_Date
    INTO   v_old_target, v_year_end
    FROM   SALES_TARGET S
    JOIN   FINANCIAL_YEAR F ON S.FY_ID = F.FY_ID
    WHERE  S.Target_ID = P_Target_ID;

    IF v_year_end < TRUNC(SYSDATE) THEN
        RAISE e_closed_year;
    END IF;

    UPDATE SALES_TARGET
    SET    Target_Amount = P_New_Target
    WHERE  Target_ID = P_Target_ID;

    IF v_old_target <> P_New_Target THEN
        v_revision_id := REVISION_SEQ.CURRVAL;
        UPDATE TARGET_REVISION
        SET    Reason = P_Reason
        WHERE  Revision_ID = v_revision_id;
    END IF;

    DBMS_OUTPUT.PUT_LINE('Target ' || P_Target_ID || ' revised from '
                         || v_old_target || ' to ' || P_New_Target);
EXCEPTION
    WHEN NO_DATA_FOUND THEN
        RAISE_APPLICATION_ERROR(-20002, 'Target ID ' || P_Target_ID || ' Not Found');
    WHEN e_closed_year THEN
        RAISE_APPLICATION_ERROR(-20003, 'Year of target ' || P_Target_ID
                                || ' is closed - revision not allowed');
END;
/
SHOW ERRORS PROCEDURE REVISE_TARGET

CREATE OR REPLACE PACKAGE SALES_PKG AS
    c_current_fy  CONSTANT VARCHAR2(7) := '2026-27';
    c_previous_fy CONSTANT VARCHAR2(7) := '2025-26';

    FUNCTION  GET_ACHIEVEMENT (P_Target_ID IN NUMBER) RETURN NUMBER;
    PROCEDURE PERFORMANCE_REPORT (P_FY_ID IN VARCHAR2);
    PROCEDURE RECOMMEND_TRAINING;
END SALES_PKG;
/
SHOW ERRORS PACKAGE SALES_PKG

CREATE OR REPLACE PACKAGE BODY SALES_PKG AS

    FUNCTION GET_ACHIEVEMENT (P_Target_ID IN NUMBER) RETURN NUMBER
    IS
        r_target SALES_TARGET%ROWTYPE;
    BEGIN
        SELECT * INTO r_target FROM SALES_TARGET WHERE Target_ID = P_Target_ID;
        RETURN ACHIEVEMENT_PCT(r_target.Actual_Sales, r_target.Target_Amount);
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            RETURN NULL;
    END GET_ACHIEVEMENT;

    PROCEDURE PERFORMANCE_REPORT (P_FY_ID IN VARCHAR2)
    IS
        CURSOR c_perf IS
            SELECT Salesman_Name, Territory_Name, Achievement
            FROM   V_PERFORMANCE
            WHERE  FY_ID = P_FY_ID
            ORDER BY Salesman_ID;
        r_perf c_perf%ROWTYPE;
        v_band VARCHAR2(20);
    BEGIN
        OPEN c_perf;
        IF c_perf%ISOPEN THEN
            DBMS_OUTPUT.PUT_LINE('Performance report for ' || P_FY_ID);
        END IF;

        LOOP
            FETCH c_perf INTO r_perf;
            EXIT WHEN c_perf%NOTFOUND;

            IF r_perf.Achievement IS NULL THEN
                v_band := 'Not evaluated';
            ELSIF r_perf.Achievement >= 100 THEN
                v_band := 'Achieved';
            ELSIF r_perf.Achievement >= 80 THEN
                v_band := 'Near target';
            ELSE
                v_band := 'Below target';
            END IF;

            DBMS_OUTPUT.PUT_LINE(c_perf%ROWCOUNT || '. ' || r_perf.Salesman_Name
                || ' (' || r_perf.Territory_Name || '): '
                || NVL(TO_CHAR(r_perf.Achievement), '-') || '% - ' || v_band);
        END LOOP;

        DBMS_OUTPUT.PUT_LINE('Rows processed: ' || c_perf%ROWCOUNT);
        CLOSE c_perf;
    END PERFORMANCE_REPORT;

    PROCEDURE RECOMMEND_TRAINING
    IS
    BEGIN
        MERGE INTO TRAINING_RECOMMENDATION T
        USING (SELECT Salesman_ID FROM V_TRAINING) V
        ON (T.Salesman_ID = V.Salesman_ID AND T.FY_ID = c_current_fy)
        WHEN NOT MATCHED THEN
            INSERT (Training_ID, Salesman_ID, FY_ID, Reason, Program_Name, Status)
            VALUES (TRAINING_SEQ.NEXTVAL, V.Salesman_ID, c_current_fy,
                    'Missed ' || c_previous_fy || ' target; higher ' || c_current_fy || ' target',
                    'Sales Improvement', 'Pending');

        DBMS_OUTPUT.PUT_LINE(SQL%ROWCOUNT || ' training recommendation(s) added');
    END RECOMMEND_TRAINING;

END SALES_PKG;
/
SHOW ERRORS PACKAGE BODY SALES_PKG

-- RUNNING THE PROGRAM UNITS

-- Function: normal, zero sales, zero target, NULL sales, both zero
SELECT ACHIEVEMENT_PCT(400000, 500000) AS Normal,
       ACHIEVEMENT_PCT(0, 500000)      AS Zero_Sales,
       ACHIEVEMENT_PCT(400000, 0)      AS Zero_Target,
       ACHIEVEMENT_PCT(NULL, 500000)   AS Null_Sales,
       ACHIEVEMENT_PCT(0, 0)           AS Both_Zero
FROM DUAL;

-- Function inside a query: achievement of every target
SELECT Target_ID, ACHIEVEMENT_PCT(Actual_Sales, Target_Amount) AS Achievement
FROM SALES_TARGET
ORDER BY Target_ID;

-- Package function: target 7 (Rahul, 110%) and target 999 (does not exist)
SELECT SALES_PKG.GET_ACHIEVEMENT(7)   AS Target_7,
       SALES_PKG.GET_ACHIEVEMENT(999) AS Target_999
FROM DUAL;

-- Package procedure with explicit cursor: 2025-26 performance report
EXEC SALES_PKG.PERFORMANCE_REPORT('2025-26')

-- Package procedure with MERGE: training recommendations (expect S001, S005)
EXEC SALES_PKG.RECOMMEND_TRAINING
SELECT * FROM TRAINING_RECOMMENDATION;
COMMIT;

-- Run it again: MERGE must add 0 rows
EXEC SALES_PKG.RECOMMEND_TRAINING
