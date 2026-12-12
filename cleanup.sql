-- CLEANUP - removes the project user and everything it owns.

ALTER SESSION SET CONTAINER = FREEPDB1;
DROP USER IF EXISTS PESTOMJI CASCADE;
