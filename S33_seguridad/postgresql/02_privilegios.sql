-- 02_privilegios.sql · S33 · Privilegios mínimos por rol. Ejecutar como postgres en la base s33.
\set ON_ERROR_STOP on
BEGIN;

-- 1. Cerrar lo que PostgreSQL concede a PUBLIC por defecto
REVOKE CONNECT, TEMPORARY ON DATABASE s33 FROM PUBLIC;
REVOKE EXECUTE ON ALL ROUTINES IN SCHEMA operativo, analitico FROM PUBLIC;
GRANT  CONNECT ON DATABASE s33
   TO rol_s33_app, rol_s33_consulta, rol_s33_respaldo, rol_s33_admin;

-- 2. Aplicación
GRANT USAGE ON SCHEMA operativo TO rol_s33_app;
-- 2.1 Catálogos y oferta: solo lectura
GRANT SELECT ON operativo.provincias, operativo.paises, operativo.cantones, operativo.origenes,
                operativo.hoteles, operativo.tipos_habitacion, operativo.habitaciones,
                operativo.temporadas, operativo.tarifas, operativo.canales, operativo.metodos_pago
   TO rol_s33_app;
-- 2.2 Reservas: las lee, pero solo las crea con el procedimiento (RF-01)
GRANT SELECT ON operativo.reservas, operativo.detalle_reserva, operativo.pagos TO rol_s33_app;
GRANT UPDATE (estado) ON operativo.pagos TO rol_s33_app;      -- resultado del cobro; el monto no
GRANT EXECUTE ON FUNCTION operativo.fn_habitacion_libre(int, date, date) TO rol_s33_app;
-- El procedimiento corre con los permisos de su dueño (s33_dba, sin superusuario) y search_path fijo
ALTER PROCEDURE operativo.sp_registrar_reserva(int, int, int, date, date, int, int[], int, numeric)
   SECURITY DEFINER SET search_path = operativo, pg_temp;
GRANT EXECUTE ON PROCEDURE
   operativo.sp_registrar_reserva(int, int, int, date, date, int, int[], int, numeric) TO rol_s33_app;
-- 2.3 Huéspedes: los registra, pero no lee documento, documento_hash ni fecha_nacimiento
GRANT INSERT (origen_id, nombres, apellidos, tipo_documento, documento, documento_hash,
              fecha_nacimiento, email) ON operativo.huespedes TO rol_s33_app;
GRANT SELECT (id, origen_id, nombres, apellidos, email) ON operativo.huespedes TO rol_s33_app;

-- 3. Consulta: solo el esquema analítico, que no contiene datos personales
GRANT USAGE  ON SCHEMA analitico TO rol_s33_consulta;
GRANT SELECT ON ALL TABLES IN SCHEMA analitico TO rol_s33_consulta;     -- incluye las vistas

-- 4. Respaldo: lectura de tablas y secuencias de los dos esquemas del sistema
GRANT USAGE  ON SCHEMA operativo, analitico TO rol_s33_respaldo;
GRANT SELECT ON ALL TABLES    IN SCHEMA operativo, analitico TO rol_s33_respaldo;
GRANT SELECT ON ALL SEQUENCES IN SCHEMA operativo, analitico TO rol_s33_respaldo;

-- 5. Objetos futuros (E1): valen para lo que cree s33_dba, el dueño del esquema
ALTER DEFAULT PRIVILEGES FOR ROLE s33_dba IN SCHEMA analitico
   GRANT SELECT ON TABLES TO rol_s33_consulta, rol_s33_respaldo;
ALTER DEFAULT PRIVILEGES FOR ROLE s33_dba IN SCHEMA operativo
   GRANT SELECT ON TABLES TO rol_s33_respaldo;
ALTER DEFAULT PRIVILEGES FOR ROLE s33_dba IN SCHEMA operativo, analitico
   GRANT SELECT ON SEQUENCES TO rol_s33_respaldo;
-- El EXECUTE de PUBLIC solo se puede quitar de forma global (sin IN SCHEMA)
ALTER DEFAULT PRIVILEGES FOR ROLE s33_dba REVOKE EXECUTE ON ROUTINES FROM PUBLIC;
-- rol_s33_app no recibe nada por defecto en operativo: una tabla nueva podría tener datos personales.
COMMIT;
