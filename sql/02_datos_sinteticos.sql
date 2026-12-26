-- Sistema S33 · Datos sintéticos. Todos los datos son ficticios.
-- La clave que cifra el documento se lee de la variable de entorno S33_CLAVE_DOC:
-- no se escribe en el repositorio.
\encoding UTF8
\getenv clave_doc S33_CLAVE_DOC
\if :{?clave_doc}
\else
  DO $$ BEGIN RAISE EXCEPTION 'Falta la variable de entorno S33_CLAVE_DOC'; END $$;
\endif
SET search_path = operativo, analitico, public;
SET timezone = 'America/Guayaquil';

-- ---------------------------------------------------------------------
-- 7. DATOS FICTICIOS DEL MODELO OPERATIVO
-- ---------------------------------------------------------------------
INSERT INTO provincias (nombre) VALUES
  ('Los Ríos'), ('Guayas'), ('Pichincha'), ('Azuay'),
  ('Manabí'), ('Tungurahua'), ('Esmeraldas'), ('Santa Elena');

INSERT INTO paises (codigo_iso, nombre, es_local) VALUES
  ('EC', 'Ecuador', true), ('CO', 'Colombia', false), ('PE', 'Perú', false),
  ('US', 'Estados Unidos', false), ('ES', 'España', false), ('AR', 'Argentina', false);

INSERT INTO cantones (provincia_id, nombre) VALUES
  (1, 'Quevedo'), (2, 'Guayaquil'), (3, 'Quito'), (4, 'Cuenca'),
  (5, 'Manta'), (6, 'Baños de Agua Santa'), (7, 'Atacames'), (8, 'Salinas');

-- 13 orígenes: 8 nacionales (uno por provincia, ids 1-8) y 5 extranjeros (ids 9-13)
INSERT INTO origenes (pais_id, provincia_id)
SELECT 1, id FROM provincias ORDER BY id;
INSERT INTO origenes (pais_id, provincia_id)
SELECT id, NULL FROM paises WHERE NOT es_local ORDER BY id;

-- 8 hoteles ficticios, uno por cantón; el 8 está inactivo
INSERT INTO hoteles (canton_id, nombre, categoria, estrellas, direccion, estado) VALUES
  (1, 'Hotel Río Quevedo (ficticio)',        'HOTEL',    3, 'Av. Principal y Calle Cuarta',   'ACTIVO'),
  (2, 'Gran Hotel del Estero (ficticio)',    'HOTEL',    5, 'Malecón 101',                    'ACTIVO'),
  (3, 'Hostal Centro Colonial (ficticio)',   'HOSTAL',   2, 'Calle Real 45',                  'ACTIVO'),
  (4, 'Hostería Cuatro Ríos (ficticia)',     'HOSTERIA', 4, 'Vía a la parroquia km 3',        'ACTIVO'),
  (5, 'Hotel Brisa del Pacífico (ficticio)', 'HOTEL',    4, 'Av. de la Playa y Calle 20',     'ACTIVO'),
  (6, 'Lodge Cascada Alta (ficticio)',       'LODGE',    3, 'Vía al Oriente km 2',            'ACTIVO'),
  (7, 'Resort Costa Verde (ficticio)',       'RESORT',   5, 'Vía costera km 1',               'ACTIVO'),
  (8, 'Hotel Brisa Salinera (ficticio)',     'HOTEL',    3, 'Av. del Mar 12',                 'INACTIVO');

INSERT INTO tipos_habitacion (nombre, capacidad_max) VALUES
  ('Sencilla', 1), ('Doble', 2), ('Triple', 3), ('Suite', 4);

-- 48 habitaciones: 6 por hotel (101-103 y 201-203). Tipos por posición:
-- 1 Sencilla, 2 Doble, 3 Doble, 4 Triple, 5 Suite, 6 Doble.
-- La habitación 6 de cada hotel se reserva solo junto con otra (N:M).
INSERT INTO habitaciones (hotel_id, tipo_habitacion_id, numero, piso, estado)
SELECT h, (ARRAY[1, 2, 2, 3, 4, 2])[k],
       ((1 + (k - 1) / 3) * 100 + 1 + (k - 1) % 3)::text,
       1 + (k - 1) / 3,
       CASE WHEN h = 8 AND k = 1 THEN 'MANTENIMIENTO' ELSE 'DISPONIBLE' END
FROM generate_series(1, 8) AS h CROSS JOIN generate_series(1, 6) AS k
ORDER BY h, k;

INSERT INTO temporadas (nombre, fecha_inicio, fecha_fin) VALUES
  ('Alta · enero-abril 2026',          DATE '2026-01-01', DATE '2026-04-30'),
  ('Media · mayo-agosto 2026',         DATE '2026-05-01', DATE '2026-08-31'),
  ('Baja · septiembre-noviembre 2026', DATE '2026-09-01', DATE '2026-11-30'),
  ('Alta · diciembre 2026',            DATE '2026-12-01', DATE '2026-12-31');

-- 128 tarifas (8 hoteles x 4 tipos x 4 temporadas): según estrellas, tipo y temporada
INSERT INTO tarifas (hotel_id, tipo_habitacion_id, temporada_id, precio_noche)
SELECT h.id, t.id, s.id,
       round((15 + 12 * h.estrellas) * (ARRAY[0.80, 1.00, 1.25, 2.00])[t.id]
             * CASE WHEN s.nombre LIKE 'Alta%' THEN 1.30 WHEN s.nombre LIKE 'Media%' THEN 1.00 ELSE 0.85 END, 2)
FROM hoteles h CROSS JOIN tipos_habitacion t CROSS JOIN temporadas s
ORDER BY h.id, t.id, s.id;

INSERT INTO canales (nombre, tipo, comision_pct) VALUES
  ('Recepción', 'DIRECTO', 0), ('Web del hotel', 'DIRECTO', 0),
  ('OTA Viajes Andinos (ficticia)', 'OTA', 15), ('Agencia Costa y Sierra (ficticia)', 'AGENCIA', 10),
  ('Convenio corporativo', 'CORPORATIVO', 5);

INSERT INTO metodos_pago (nombre) VALUES ('EFECTIVO'), ('TARJETA'), ('TRANSFERENCIA');

-- Listas de nombres y apellidos para combinar (datos ficticios)
CREATE TEMP TABLE nombres (i int, n text);
CREATE TEMP TABLE apellidos (i int, n text);
INSERT INTO nombres SELECT row_number() OVER (), x FROM unnest(ARRAY['María','José','Ana','Luis','Lucía','Carlos','Carmen','Jorge','Valeria','Miguel','Daniela','Andrés','Gabriela','Diego','Paola','Fernando','Camila','Javier','Sofía','Mateo']) x;
INSERT INTO apellidos SELECT row_number() OVER (), x FROM unnest(ARRAY['Zambrano','Mendoza','Cedeño','Vera','Macías','Moreira','Bravo','Loor','Intriago','Alcívar','Vélez','Mera','Pincay','Chávez','Ponce','Andrade','Muñoz','Torres','Castro','Rivera']) x;

-- 40 huéspedes: 30 nacionales con cédula 99... y 10 extranjeros con pasaporte PX...
INSERT INTO huespedes (origen_id, nombres, apellidos, tipo_documento, documento, documento_hash, fecha_nacimiento, email)
SELECT CASE WHEN g % 4 = 0 THEN 9 + (g / 4) % 5 ELSE 1 + (g * 3) % 8 END,
       (SELECT n FROM nombres WHERE i = 1 + (g * 7) % 20),
       (SELECT n FROM apellidos WHERE i = 1 + (g * 3) % 20) || ' ' ||
       (SELECT n FROM apellidos WHERE i = 1 + (g * 3 + 1 + (g * 11) % 19) % 20),   -- nunca igual al primero
       x.tipo,
       pgp_sym_encrypt(x.doc, :'clave_doc'),
       digest(x.tipo || x.doc, 'sha256'),
       DATE '1955-01-01' + (g * 487) % 22000,
       CASE WHEN g % 5 = 0 THEN NULL ELSE 'huesped' || g || '@correo.ficticio' END
FROM generate_series(1, 40) AS g
CROSS JOIN LATERAL (
  SELECT CASE WHEN g % 4 = 0 THEN 'PASAPORTE' ELSE 'CEDULA' END AS tipo,
         CASE WHEN g % 4 = 0 THEN 'PX' || lpad((g * 7919)::text, 7, '0')
                             ELSE '99' || lpad((10000000 + g * 7919)::text, 8, '0') END AS doc
) AS x
ORDER BY g;

-- 100 reservas sin solapamientos: 35 habitaciones (posiciones 1-5 de los 7 hoteles
-- activos) x 3 turnos de 25 días a partir del 5 de octubre de 2026.
-- El estado se deriva de la fecha de referencia del caso: 2026-12-02.
CREATE TEMP TABLE plan_reservas AS
SELECT p.g, p.hotel_id, p.habitacion_id, p.fecha_checkin, p.fecha_checkin + p.noches AS fecha_checkout,
       CASE WHEN p.fecha_checkin + p.noches <= DATE '2026-12-02'
              THEN CASE WHEN p.g % 13 = 0 THEN 'CANCELADA' WHEN p.g % 17 = 0 THEN 'NO_SHOW' ELSE 'FINALIZADA' END
            WHEN p.fecha_checkin <= DATE '2026-12-02' THEN 'EN_CURSO'
            WHEN p.g = 93 THEN 'PENDIENTE' ELSE 'CONFIRMADA' END AS estado
FROM (SELECT g,
             (g - 1) % 35 / 5 + 1 AS hotel_id,
             ((g - 1) % 35 / 5) * 6 + (g - 1) % 5 + 1 AS habitacion_id,
             DATE '2026-10-05' + ((g - 1) / 35) * 25 + (g * 3) % 10 AS fecha_checkin,
             1 + g % 4 AS noches
      FROM generate_series(1, 100) AS g) AS p;

INSERT INTO reservas (hotel_id, huesped_id, canal_id, fecha_reserva, fecha_checkin, fecha_checkout, num_huespedes, estado)
SELECT p.hotel_id, 1 + (p.g * 7) % 40, 1 + p.g % 5,
       (p.fecha_checkin - (2 + p.g % 20)) + TIME '10:00',
       p.fecha_checkin, p.fecha_checkout,
       LEAST(t.capacidad_max, 1 + p.g % 3),
       p.estado
FROM plan_reservas p
JOIN habitaciones ha ON ha.id = p.habitacion_id
JOIN tipos_habitacion t ON t.id = ha.tipo_habitacion_id
ORDER BY p.g;   -- el id de la reserva coincide con g

-- 110 líneas de detalle: una habitación por reserva y una segunda habitación
-- (posición 6, Doble) en las reservas múltiplos de 10. El convenio corporativo
-- tiene 10 % de descuento sobre la tarifa.
INSERT INTO detalle_reserva (reserva_id, habitacion_id, tarifa_id, precio_aplicado)
SELECT l.reserva_id, l.habitacion_id, ta.id,
       round(ta.precio_noche * CASE WHEN r.canal_id = 5 THEN 0.90 ELSE 1.00 END, 2)
FROM (SELECT g AS reserva_id, habitacion_id FROM plan_reservas
      UNION ALL
      SELECT g, (hotel_id - 1) * 6 + 6 FROM plan_reservas WHERE g % 10 = 0) AS l
JOIN reservas r       ON r.id = l.reserva_id
JOIN habitaciones ha  ON ha.id = l.habitacion_id
JOIN temporadas te    ON r.fecha_checkin BETWEEN te.fecha_inicio AND te.fecha_fin
JOIN tarifas ta       ON ta.hotel_id = ha.hotel_id AND ta.tipo_habitacion_id = ha.tipo_habitacion_id
                     AND ta.temporada_id = te.id
ORDER BY l.reserva_id, l.habitacion_id;

-- Pagos: total si la estadía terminó o está en curso; 30 % de anticipo si está
-- confirmada; una noche si no se presentó; reembolso si se canceló. Sin pago si está pendiente.
INSERT INTO pagos (reserva_id, metodo_pago_id, monto, fecha, estado)
SELECT r.id, 1 + r.id % 3,
       CASE r.estado WHEN 'CONFIRMADA' THEN round(x.por_noche * x.noches * 0.30, 2)
                     WHEN 'NO_SHOW'    THEN x.por_noche
                     ELSE x.por_noche * x.noches END,
       r.fecha_reserva + INTERVAL '15 minutes',
       CASE r.estado WHEN 'CANCELADA' THEN 'REEMBOLSADO' ELSE 'APROBADO' END
FROM reservas r
CROSS JOIN LATERAL (SELECT sum(d.precio_aplicado) AS por_noche, r.fecha_checkout - r.fecha_checkin AS noches
                    FROM detalle_reserva d WHERE d.reserva_id = r.id) AS x
WHERE r.estado <> 'PENDIENTE'
ORDER BY r.id;

DROP TABLE nombres, apellidos, plan_reservas;

-- ---------------------------------------------------------------------
-- 9. CARGA DEL MODELO ANALÍTICO (simula la carga diaria MySQL -> Impala)
-- ---------------------------------------------------------------------
INSERT INTO analitico.dim_hotel
SELECT h.id, h.id, h.nombre, h.categoria, h.estrellas, c.nombre, p.nombre,
       (SELECT count(*) FROM habitaciones x WHERE x.hotel_id = h.id)
FROM hoteles h
JOIN cantones c   ON c.id = h.canton_id
JOIN provincias p ON p.id = c.provincia_id
ORDER BY h.id;

INSERT INTO analitico.dim_origen
SELECT origen_id, pais, provincia, tipo_origen FROM v_origen ORDER BY origen_id;

-- Feriados nacionales del periodo según el calendario oficial.
-- [PENDIENTE] confirmar traslados por decreto antes de la entrega.
INSERT INTO analitico.dim_tiempo
SELECT to_char(d, 'YYYYMMDD')::int, d,
       extract(year FROM d)::smallint, extract(quarter FROM d)::smallint,
       extract(month FROM d)::smallint, extract(isodow FROM d)::smallint,
       d IN (DATE '2026-10-09', DATE '2026-11-02', DATE '2026-11-03', DATE '2026-12-25'),
       te.nombre
FROM (SELECT DATE '2026-10-01' + k AS d FROM generate_series(0, 91) AS k) AS x
JOIN temporadas te ON x.d BETWEEN te.fecha_inicio AND te.fecha_fin
ORDER BY d;

-- Noches-habitación ya ocupadas (estadías finalizadas o en curso, hasta la noche anterior a «hoy»)
CREATE TEMP TABLE noches_vendidas AS
SELECT r.hotel_id, hu.origen_id, r.id AS reserva_id, r.fecha_checkin,
       d.habitacion_id, d.precio_aplicado, n.fecha
FROM reservas r
JOIN detalle_reserva d ON d.reserva_id = r.id
JOIN huespedes hu      ON hu.id = r.huesped_id
CROSS JOIN LATERAL (SELECT r.fecha_checkin + k AS fecha
                    FROM generate_series(0, r.fecha_checkout - r.fecha_checkin - 1) AS k) AS n
WHERE r.estado IN ('FINALIZADA', 'EN_CURSO') AND n.fecha < DATE '2026-12-02';

INSERT INTO analitico.hechos_ocupacion
SELECT hotel_id, origen_id, to_char(fecha, 'YYYYMMDD')::int,
       count(*),
       count(DISTINCT reserva_id) FILTER (WHERE fecha = fecha_checkin),
       sum(precio_aplicado)
FROM noches_vendidas
GROUP BY hotel_id, origen_id, fecha;

-- Simplificación: las habitaciones disponibles se toman del estado actual de cada habitación
INSERT INTO analitico.hechos_disponibilidad
SELECT h.id, t.sk_tiempo,
       (SELECT count(*) FROM habitaciones x WHERE x.hotel_id = h.id AND x.estado = 'DISPONIBLE'),
       (SELECT count(*) FROM noches_vendidas n WHERE n.hotel_id = h.id AND n.fecha = t.fecha)
FROM hoteles h CROSS JOIN analitico.dim_tiempo t
WHERE h.estado = 'ACTIVO' AND t.fecha < DATE '2026-12-02'
ORDER BY h.id, t.sk_tiempo;

DROP TABLE noches_vendidas;
