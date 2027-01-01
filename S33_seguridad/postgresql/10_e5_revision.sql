-- 10_e5_revision.sql · E5. Revisión final. Ejecutar como postgres en la base s33.
\pset null '-'
\echo '== 1. Atributos: ninguna cuenta es superusuario ni crea roles o bases'
SELECT rolname, rolcanlogin AS login, rolsuper AS super, rolcreaterole AS crea_rol,
       rolcreatedb AS crea_bd, rolbypassrls AS omite_rls, rolconnlimit AS max_con
FROM pg_roles WHERE rolname ~ '^(rol|cta)_s33' ORDER BY 1;
\echo '== 2. Membresías'
\drg *_s33_*
\echo '== 3. Privilegios de tabla por rol'
SELECT grantee AS rol, table_schema AS esquema, privilege_type AS privilegio, count(*) AS objetos
FROM information_schema.role_table_grants WHERE grantee ~ '^rol_s33' GROUP BY 1, 2, 3 ORDER BY 1, 2, 3;
\echo '== 4. Privilegios de columna de la aplicación (sin SELECT de tabla completa)'
SELECT table_name AS tabla, privilege_type AS privilegio, string_agg(column_name, ', ' ORDER BY column_name) AS columnas
FROM information_schema.column_privileges c
WHERE grantee = 'rol_s33_app' AND NOT EXISTS (
  SELECT 1 FROM information_schema.role_table_grants t WHERE t.grantee = c.grantee
  AND t.table_schema = c.table_schema AND t.table_name = c.table_name AND t.privilege_type = c.privilege_type)
GROUP BY 1, 2 ORDER BY 1, 2;
\echo '== 5. Cuentas que pueden leer el documento cifrado del huésped'
SELECT r.rolname, has_column_privilege(r.oid, 'operativo.huespedes', 'documento', 'SELECT') AS lee_documento,
       has_any_column_privilege(r.oid, 'operativo.huespedes', 'SELECT') AS lee_algo_de_huespedes
FROM pg_roles r WHERE rolname ~ '^cta_s33' ORDER BY 1;
\echo '== 6. Privilegios por defecto'
\ddp
\echo '== 7. Reglas de acceso por host'
SELECT rule_number AS n, type, array_to_string(database, ',') AS base, u AS cuenta,
       address, netmask, auth_method AS metodo, error
FROM pg_hba_file_rules, unnest(user_name) u WHERE u ~ '^cta_s33' ORDER BY 1, 4;
