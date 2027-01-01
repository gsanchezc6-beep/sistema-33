-- 01_roles.sql · S33 · Un rol por función. Ejecutar como postgres en la base s33.
-- Los roles por función son NOLOGIN: agrupan privilegios y nadie inicia sesión con ellos.
\set ON_ERROR_STOP on
BEGIN;
CREATE ROLE rol_s33_app       NOLOGIN;
CREATE ROLE rol_s33_consulta  NOLOGIN;
CREATE ROLE rol_s33_respaldo  NOLOGIN;
CREATE ROLE rol_s33_admin     NOLOGIN;

COMMENT ON ROLE rol_s33_app      IS 'S33: aplicación de reservas de los hoteles';
COMMENT ON ROLE rol_s33_consulta IS 'S33: cámara de turismo, solo indicadores sin datos personales';
COMMENT ON ROLE rol_s33_respaldo IS 'S33: proceso pg_dump, solo lectura';
COMMENT ON ROLE rol_s33_admin    IS 'S33: administración de la base s33, sin superusuario';

-- El administrador puede convertirse en el dueño (SET), pero no hereda sus privilegios (INHERIT).
-- Así trabaja sin poder por defecto, y lo que crea pertenece a s33_dba.
GRANT s33_dba    TO rol_s33_admin WITH INHERIT FALSE, SET TRUE;
GRANT pg_monitor TO rol_s33_admin;
COMMIT;
