#!/bin/sh
# E4 · cta_s33_respaldo. Se ejecuta en el propio servidor; la clave sale de PGPASSFILE, no del script.
C="-h 127.0.0.1 -U cta_s33_respaldo -d s33"
echo "-- PERMITIDO: respaldo lógico de los dos esquemas"
pg_dump $C -Fc -n operativo -n analitico -f /tmp/s33_prueba.dump && echo "pg_dump terminó con código $?"
echo "tablas con datos en el respaldo: $(pg_restore -l /tmp/s33_prueba.dump | grep -c 'TABLE DATA')"
echo "-- RECHAZADO: escribir"
psql $C -c "INSERT INTO operativo.canales (nombre, tipo) VALUES ('x', 'x')"
psql $C -c "TRUNCATE operativo.pagos"
rm -f /tmp/s33_prueba.dump
