-- Sistema S33 · Rol dueño y base vacía. Se ejecuta como postgres, dentro de la MV.
-- Si la base s33 ya existe, falla y no borra nada.
\encoding UTF8
\set ON_ERROR_STOP on
SELECT 'CREATE ROLE s33_dba LOGIN'
WHERE NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 's33_dba') \gexec
ALTER ROLE s33_dba LOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE;
CREATE DATABASE s33 OWNER s33_dba ENCODING 'UTF8' TEMPLATE template0;
ALTER ROLE s33_dba IN DATABASE s33 SET search_path = operativo, analitico, public;
\echo 'Escribe la contraseña de s33_dba:'
\password s33_dba
