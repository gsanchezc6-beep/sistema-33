-- E4 · cta_s33_admin
SELECT current_user, rolsuper, rolcreaterole FROM pg_roles WHERE rolname = current_user;
-- RECHAZADO: sin SET ROLE no lee datos personales
SELECT nombres FROM operativo.huespedes LIMIT 1;
-- PERMITIDO: asume el rol del dueño de forma explícita y cambia la estructura
BEGIN;
SET LOCAL ROLE s33_dba;
ALTER TABLE operativo.hoteles ADD COLUMN telefono varchar(20);
SELECT current_user, session_user;
ROLLBACK;
-- RECHAZADO: no administra el servidor
CREATE ROLE intruso SUPERUSER;
SELECT rolname, rolpassword FROM pg_authid LIMIT 1;
