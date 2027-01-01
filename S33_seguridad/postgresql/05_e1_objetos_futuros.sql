-- 05_e1_objetos_futuros.sql · E1. Ejecutar como postgres. Termina en ROLLBACK: no deja tablas.
\pset null '-'
BEGIN;
SET LOCAL ROLE s33_dba;                               -- el dueño crea, como en producción
CREATE TABLE analitico.e1_resumen_mensual (mes date, ocupacion numeric);
CREATE TABLE operativo.e1_preferencias_huesped (huesped_id int, alergias text);
CREATE FUNCTION operativo.e1_fn() RETURNS int LANGUAGE sql RETURN 1;
RESET ROLE;
CREATE TABLE analitico.e1_creada_por_postgres (x int); -- control: la crea otro rol

-- No se ejecutó ningún GRANT sobre estos objetos
SELECT t.tabla, r.cuenta, has_table_privilege(r.cuenta, t.tabla, 'SELECT') AS puede_leer
FROM (VALUES ('analitico.e1_resumen_mensual'), ('operativo.e1_preferencias_huesped'),
             ('analitico.e1_creada_por_postgres')) t(tabla)
CROSS JOIN (VALUES ('cta_s33_app'), ('cta_s33_consulta'), ('cta_s33_respaldo')) r(cuenta)
ORDER BY t.tabla DESC, r.cuenta;
SELECT has_function_privilege('cta_s33_app', 'operativo.e1_fn()', 'EXECUTE') AS app_ejecuta_funcion_nueva;

-- Lectura real, no solo el catálogo
SET LOCAL ROLE cta_s33_consulta;
SELECT count(*) AS filas FROM analitico.e1_resumen_mensual;
ROLLBACK;
