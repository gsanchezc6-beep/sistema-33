-- Sistema S33 · Conteo de filas por tabla contra lo esperado. Solo consulta.
\encoding UTF8
\pset pager off
WITH esperado (esquema, tabla, esperado) AS (VALUES
  ('operativo', 'provincias', 8), ('operativo', 'paises', 6), ('operativo', 'cantones', 8),
  ('operativo', 'origenes', 13), ('operativo', 'hoteles', 8), ('operativo', 'tipos_habitacion', 4),
  ('operativo', 'habitaciones', 48), ('operativo', 'temporadas', 4), ('operativo', 'tarifas', 128),
  ('operativo', 'canales', 5), ('operativo', 'huespedes', 40), ('operativo', 'reservas', 100),
  ('operativo', 'detalle_reserva', 110), ('operativo', 'metodos_pago', 3), ('operativo', 'pagos', 99),
  ('analitico', 'dim_hotel', 8), ('analitico', 'dim_origen', 13), ('analitico', 'dim_tiempo', 92),
  ('analitico', 'hechos_ocupacion', 196), ('analitico', 'hechos_disponibilidad', 434))
SELECT e.esquema, e.tabla, e.esperado, x.filas,
       CASE WHEN x.filas = e.esperado THEN 'OK' ELSE 'DISTINTO' END AS estado
FROM esperado e
CROSS JOIN LATERAL (
  SELECT (xpath('/row/n/text()', query_to_xml(format('SELECT count(*) AS n FROM %I.%I', e.esquema, e.tabla),
          false, true, '')))[1]::text::int AS filas) AS x
ORDER BY e.esquema DESC, e.tabla;
