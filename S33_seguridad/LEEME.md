# S33 · Usuarios, roles y privilegios (Tarea 6)

Orden de ejecución, como `postgres` en la base `s33` (PostgreSQL 16 o superior; probado en 18.6):

Requisito: la base debe tener `operativo.sp_registrar_reserva` y `operativo.fn_habitacion_libre`. El esquema de `sql/` no los incluye; los crean los scripts de procedimientos y de mantenimiento del S33.

1. `psql -U postgres -d s33 -f postgresql/01_roles.sql`, y luego `02_privilegios.sql` y `03_cuentas.sql`.
2. En psql: `\i postgresql/04_claves.sql`. Las claves se escriben por teclado.
3. Haz una copia de `pg_hba.conf`, pega `pg_hba_s33.conf` al inicio, con las IP de tu red, y ejecuta `SELECT pg_reload_conf();`.
4. Evidencias:
   - `05` (E1) y `10` (E5), como `postgres`.
   - `06` (E2), como `cta_s33_app`; `07` (E3), como `cta_s33_consulta`; `09` (E4), como `cta_s33_admin`.
   - `08` (E4) usa `cta_s33_respaldo` y necesita un shell sh; en Windows, ejecuta sus comandos a mano.
   - Host (E4): intenta entrar con cada cuenta desde una IP no autorizada.
5. Parte D (E6): `mariadb_mysql/`, con `--force -vv`.

`99_revertir.sql` deshace todo. Si se recarga la base, repite `02_privilegios.sql`.
