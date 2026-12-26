# Sistema 33 · Analítica de ocupación hotelera regional

Reconstruye la base `s33` en PostgreSQL 18 sobre Windows. Todos los datos son ficticios.

## Requisitos

- MV `Win11-PostgreSQL` (192.168.50.13) con PostgreSQL 18 y sin la base `s33`.
- MV cliente `Win11-MySQL` (192.168.50.12) con `psql`, en la misma red interna `red-bd`.
- Este repositorio copiado en las dos MV. Los comandos se ejecutan desde su carpeta raíz, en PowerShell.
- Si `psql` no se reconoce: `$env:Path += ';C:\Program Files\PostgreSQL\18\bin'`

## 1. Usuario y base (MV PostgreSQL)

Pide la contraseña de `postgres` y después la que tendrá `s33_dba`.

    psql -h localhost -U postgres -f sql/00_rol_y_base.sql

## 2. Acceso remoto (MV PostgreSQL, PowerShell como administrador)

    powershell -ExecutionPolicy Bypass -File config\acceso_postgresql.ps1

Limita la escucha, `pg_hba.conf` y el firewall. Guarda una copia de los archivos originales; con `-Deshacer` se restauran.

## 3. Esquema y datos (MV cliente)

La clave que cifra el documento de los huéspedes no está en el repositorio. Se define solo para la sesión:

    $env:S33_CLAVE_DOC = Read-Host 'Clave de cifrado'
    psql -h 192.168.50.13 -U s33_dba -d s33 -v ON_ERROR_STOP=1 -1 -f sql/01_esquema.sql
    psql -h 192.168.50.13 -U s33_dba -d s33 -v ON_ERROR_STOP=1 -1 -f sql/02_datos_sinteticos.sql

Cada script se aplica completo o no se aplica (`-1`).

## 4. Comprobación

    psql -h 192.168.50.13 -U s33_dba -d s33 -f sql/03_conteos.sql

Las 20 tablas deben mostrar `OK`.

## Contenido

| Archivo | Para qué sirve |
|---|---|
| `sql/00_rol_y_base.sql` | Usuario `s33_dba` y base vacía |
| `sql/01_esquema.sql` | 20 tablas, claves, restricciones, triggers y vistas |
| `sql/02_datos_sinteticos.sql` | Datos ficticios |
| `sql/03_conteos.sql` | Conteo por tabla contra lo esperado |
| `config/acceso_postgresql.ps1` | Escucha, `pg_hba.conf` y firewall |
| `config/pg_hba.fragmento.conf` | Reglas de acceso, sin secretos |
| `docs/ficha.md` | Ficha técnica |
| `docs/runbook.md` | Iniciar, detener y diagnosticar |
