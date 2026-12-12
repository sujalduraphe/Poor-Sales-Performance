# Poor Sales Performance - Sales Analysis Database (Group 8)

An Oracle SQL and PL/SQL project for **Pestomji and Co.**, a pharmaceutical distributor whose sales grew by 8% while the market grew by 15%. The database stores each salesman's targets and actual sales, keeps the history of which territory each salesman covered, compares targets with the market potential of each territory and lists the salesmen who need training.

DA Lab Group Project, MCA Semester I, KJSIM. Group 8: Loladia Tashfin Muzafar (23), Uranna Vaishnavi Sidramappa (57), Duraphe Sujal Avinash (5), Ghadshi Kaustubh Santosh (7), Shinde Sahil Babasaheb (60).

## System context

The Level 0 data flow diagram shows who gives data to the system and who receives reports.

![Level 0 data flow diagram](docs/diagrams/dfd-level-0.png)

## How it works

1. **Research** gives the market potential of each territory for the year (`RESEARCH_STUDY`, `TERRITORY_POTENTIAL`).
2. **Sales manager** sets a target for each salesman, territory and year, and later enters actual sales (`SALES_TARGET`). A new row is added each year, so old targets are never overwritten.
3. **Analysis** calculates achievement, variance and growth (`V_PERFORMANCE`, `ACHIEVEMENT_PCT`).
4. **Target revision** goes through `REVISE_TARGET`. The trigger `TRG_TARGET_CHANGE` saves the old and new value in `TARGET_REVISION`.
5. **Training** is recommended by `SALES_PKG.RECOMMEND_TRAINING` using the rule below.

![Level 1 data flow diagram](docs/diagrams/dfd-level-1-swimlane.png)

### Business rules

| Rule | Where it is enforced |
|---|---|
| A salesman or territory must exist before a target or assignment | Foreign keys |
| One target per salesman, territory and year | `UQ_ST_SM_TERR_FY` |
| Targets and sales cannot be negative | `CK_ST_TARGET`, `CK_ST_ACTUAL` |
| NULL sales = not entered yet (not zero) | Reports show "Sales not recorded" |
| A salesman works in one territory at a time | `TRG_ASSIGNMENT_OVERLAP` (ORA-20004) |
| Targets of a closed year cannot be changed | `REVISE_TARGET` (ORA-20003) |
| Every target change is recorded | `TRG_TARGET_CHANGE` |
| **Training rule:** missed last year's target AND current target is higher | `V_TRAINING` |
| Zero target is not evaluated (no division by zero) | `NULLIF`, `ACHIEVEMENT_PCT` |

Achievement bands: 100% or more = Achieved, 80% to 99.99% = Near target, below 80% = Below target.

## How the data is stored

![ER diagram](docs/diagrams/er-diagram.png)

| Table | Holds | Keys |
|---|---|---|
| `FINANCIAL_YEAR` | Years and market growth | PK `FY_ID` |
| `SALESMAN` | Sales staff | PK `Salesman_ID` |
| `TERRITORY` | Sales areas | PK `Territory_ID`, alternate key `Territory_Name` |
| `TERRITORY_ASSIGNMENT` | Who covered which territory, with dates (links SALESMAN and TERRITORY) | PK `Assignment_ID`, 2 FKs |
| `RESEARCH_STUDY` | One market study per year | PK `Study_ID`, FK + unique `FY_ID` |
| `TERRITORY_POTENTIAL` | Potential of each territory per study (links RESEARCH_STUDY and TERRITORY) | Composite PK `Study_ID + Territory_ID` |
| `SALES_TARGET` | Target and actual sales per salesman, territory, year | PK `Target_ID`, 3 FKs, candidate key `Salesman_ID + Territory_ID + FY_ID` |
| `TARGET_REVISION` | History of target changes | PK `Revision_ID` (from `REVISION_SEQ`), FK `Target_ID` |
| `TRAINING_RECOMMENDATION` | Training list per year | PK `Training_ID` (from `TRAINING_SEQ`), unique `Salesman_ID + FY_ID` |

Achievement, variance and growth are **not stored**; the views calculate them, so they are always correct. `Old_Target` and `New_Target` are stored on purpose as history, and the trigger writes them in the same transaction as the change.

## Run in SQL*Plus

Open a command prompt in this folder and log in as a DBA user:

```
sqlplus system
```

Run the modules in order at the `SQL>` prompt:

```sql
@database/00_create_user.sql
@database/01_tables.sql
@database/02_sample_data.sql
@database/03_db_objects.sql
@database/04_query_bank.sql
@database/05_plsql_basics.sql
@database/06_program_units.sql
@database/07_transactions.sql
@database/08_exceptions_and_tests.sql
@database/09_ddl_demo.sql
@database/10_verify.sql
```

Module 00 sets the display options, starts the spool, creates the project user and logs in as `PESTOMJI`. Module 10 ends the spool, so `05_Sujal_Duraphe_Team_8_Spool_File.txt` is written to this folder. If your pluggable database is not `FREEPDB1` (for example `XEPDB1` on Oracle XE), change the two `DEFINE` lines at the top of module 00.

**Errors in modules 08 and 09 are expected.** They are the failure tests (duplicate key, missing parent, invalid date and so on).

On the Mac with Oracle in Docker, `run_group8.command` runs the same modules inside the container and copies the spool here.

Running module 00 again starts fresh: it drops and recreates the project user. Modules 01 and 02 create tables and data, so run them only after module 00.

## SQL files

| File | What it does |
|---|---|
| [00_create_user.sql](database/00_create_user.sql) | Display settings, starts the spool, creates user `PESTOMJI` with GRANT and REVOKE, logs in as it (run as DBA) |
| [01_tables.sql](database/01_tables.sql) | 9 tables with PK, FK, NOT NULL, UNIQUE, CHECK |
| [02_sample_data.sql](database/02_sample_data.sql) | 49 rows of fictional sample data |
| [03_db_objects.sql](database/03_db_objects.sql) | Sequences, views, index, synonym |
| [04_query_bank.sql](database/04_query_bank.sql) | Functions, aggregates, subqueries, joins and case questions Q1-Q6 |
| [05_plsql_basics.sql](database/05_plsql_basics.sql) | Anonymous blocks, IF/ELSIF/ELSE, LOOP, WHILE, FOR, records |
| [06_program_units.sql](database/06_program_units.sql) | Function, 2 triggers, procedure, package (cursor + MERGE) |
| [07_transactions.sql](database/07_transactions.sql) | SAVEPOINT, ROLLBACK, COMMIT, MERGE, DML in PL/SQL |
| [08_exceptions_and_tests.sql](database/08_exceptions_and_tests.sql) | Exceptions, boundary test and 13 invalid-input tests |
| [09_ddl_demo.sql](database/09_ddl_demo.sql) | ALTER, constraint enable/disable, RENAME, TRUNCATE, DROP on a test copy |
| [10_verify.sql](database/10_verify.sql) | Checks all objects are VALID, shows the final data, ends the spool |
| [cleanup.sql](cleanup.sql) | Removes the project user completely |
| [run_group8.command](run_group8.command) | Mac only: runs modules 00-10 in the Oracle Docker container and copies the spool here |

## Guideline coverage checklist

| Syllabus area (from the guidelines) | Where |
|---|---|
| CREATE, ALTER, DROP, RENAME, TRUNCATE | 01, 09 |
| PK, FK, NOT NULL, UNIQUE, CHECK; add / drop / enable / disable a constraint | 01, 09 |
| INSERT, UPDATE, DELETE, MERGE | 02, 07, 06 (MERGE in package) |
| COMMIT, ROLLBACK, SAVEPOINT | 07 |
| All / specific columns, aliases, `||`, arithmetic, comparison / logical, ORDER BY | 04 Part A |
| Character, number, date, conversion, general functions | 04 Part A |
| COUNT, SUM, AVG, MIN, MAX, GROUP BY, HAVING | 04 Part B |
| Single-row and multiple-row subqueries | 04 B5, B6 |
| Joins including a multi-table join | 04 B7-B9, Q1-Q3 |
| Sequence, view, index, synonym | 03 |
| Anonymous block, declarations, comments, executable and exception sections | 05 |
| IF / ELSIF / ELSE, basic LOOP, WHILE, FOR | 05 |
| Explicit cursor OPEN, FETCH, EXIT, CLOSE with %FOUND/%NOTFOUND, %ROWCOUNT, %ISOPEN | 06 `SALES_PKG.PERFORMANCE_REPORT` |
| Table-based, cursor-based and programmer-defined records | 05 item 6, 06 |
| Function with arguments | 06 `ACHIEVEMENT_PCT` |
| Parameterized procedure | 06 `REVISE_TARGET` |
| Row-level and statement-level trigger | 06 |
| Package specification and body | 06 `SALES_PKG` |
| Predefined exceptions (NO_DATA_FOUND, ZERO_DIVIDE, TOO_MANY_ROWS) | 08 Part A |
| User-defined exceptions (e_closed_year, e_above_potential) | 06, 08 |
| DML through PL/SQL | 06 (MERGE), 07 T4 |
| GRANT / REVOKE | 00 |
| Normal, boundary, exceptional, missing / late / invalid data | 02, 08 |

## Answers to the practical questions

| Question | Answer in this database |
|---|---|
| Q1. Assignments over time | `TERRITORY_ASSIGNMENT` with start and end dates. Amit: Mumbai 01-Apr-2024 to 31-Mar-2026, then Thane |
| Q2. Targets without overwriting | One `SALES_TARGET` row per year; closed years locked; every change saved in `TARGET_REVISION` |
| Q3. Achievement, growth, variance, potential | Company growth 8% vs market 15%. Thane (1,200,000 vs 1,000,000) and Nagpur (500,000 vs 450,000) are above potential |
| Q4. Training rule | Missed last year's target AND higher current target: Amit Sharma and Rohan Mehta |
| Q5. Function, procedure, cursor, trigger | `ACHIEVEMENT_PCT`, `REVISE_TARGET`, `SALES_PKG.PERFORMANCE_REPORT`, `TRG_TARGET_CHANGE` |
| Q6. Zero or missing values | `NULLIF` and the function return NULL; reports show "Sales not recorded", "Zero target - not evaluated" or "No record for year" |

## Viva quick reference

**Examiner changes a territory potential** (for example Thane to 1,300,000):

```sql
UPDATE TERRITORY_POTENTIAL SET Projected_Potential = 1300000
WHERE Study_ID = 102 AND Territory_ID = 'T002';
```

Then rerun Q3f in module 04. Thane becomes "Within potential" and only Nagpur stays "Review". `ROLLBACK` undoes it.

**Examiner changes a target:**

```sql
EXEC REVISE_TARGET(15, 450000, 'Aligned to Nagpur potential')
SELECT * FROM TARGET_REVISION;
```

Nagpur's target then equals its potential (boundary). The history row is written by the trigger. A closed year (for example target 6) gives ORA-20003.

**Division by zero and NULL sales:** `NULLIF(Target_Amount, 0)` turns a zero target into NULL, and anything divided by NULL is NULL, so no error. `ACHIEVEMENT_PCT` returns NULL for a zero target or NULL sales. In PL/SQL the same division raises `ZERO_DIVIDE`, which module 08 handles.

**Sequence gaps:** sequence numbers are not rolled back, so after a `ROLLBACK` the next Revision_ID can skip a number. This is normal.

## Environment and assumptions

- Oracle Database 23ai/26ai Free (tested on 26ai Free 23.26.3 in Docker) or Oracle 21c XE, with SQL*Plus.
- A DBA login (SYS or SYSTEM) is needed only for module 00, which creates the project user.
- Sales are stored as yearly totals per salesman, territory and year; the case gives no order, product or customer data.
- One market study per year. 2024-25 and 2025-26 are closed years; 2026-27 is the current year.
- A zero target means a new salesman with no real target, so achievement is not calculated.
- All names and figures are fictional.

## Limitations

- Sales are yearly totals; there is no order, product or customer data (the case gives none).
- Report years are fixed in the views; the closed-year check uses today's date.
- Assignment-to-target match is checked by a query (Q1b), not a constraint.
- No screens or login; this is the database layer only.

The spool file for submission is `05_Sujal_Duraphe_Team_8_Spool_File.txt`.
