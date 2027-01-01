-- 99_revertir.sql · Deshace 01 a 03. Ejecutar como postgres en la base s33.
-- Antes, quita de pg_hba.conf las líneas de pg_hba_s33.conf.
BEGIN;
ALTER DEFAULT PRIVILEGES FOR ROLE s33_dba GRANT EXECUTE ON ROUTINES TO PUBLIC;
DROP ROLE cta_s33_app, cta_s33_consulta, cta_s33_respaldo, cta_s33_admin;
DROP OWNED BY rol_s33_app, rol_s33_consulta, rol_s33_respaldo, rol_s33_admin;
DROP ROLE rol_s33_app, rol_s33_consulta, rol_s33_respaldo, rol_s33_admin;
ALTER PROCEDURE operativo.sp_registrar_reserva(int, int, int, date, date, int, int[], int, numeric)
   SECURITY INVOKER RESET search_path;
GRANT EXECUTE ON ALL ROUTINES IN SCHEMA operativo, analitico TO PUBLIC;
GRANT CONNECT, TEMPORARY ON DATABASE s33 TO PUBLIC;
COMMIT;
