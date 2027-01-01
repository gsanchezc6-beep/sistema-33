-- 03_cuentas.sql · S33 · Una cuenta por función. Ejecutar como postgres en la base s33.
-- Se crean SIN contraseña: con scram-sha-256 no pueden entrar hasta ejecutar 04_claves.sql.
\set ON_ERROR_STOP on
BEGIN;
CREATE ROLE cta_s33_app      LOGIN CONNECTION LIMIT 20 IN ROLE rol_s33_app;
CREATE ROLE cta_s33_consulta LOGIN CONNECTION LIMIT 5  IN ROLE rol_s33_consulta;
CREATE ROLE cta_s33_respaldo LOGIN CONNECTION LIMIT 2  IN ROLE rol_s33_respaldo;
CREATE ROLE cta_s33_admin    LOGIN CONNECTION LIMIT 2  IN ROLE rol_s33_admin;

ALTER ROLE cta_s33_app      IN DATABASE s33 SET search_path = operativo;
ALTER ROLE cta_s33_consulta IN DATABASE s33 SET search_path = analitico;
COMMIT;
