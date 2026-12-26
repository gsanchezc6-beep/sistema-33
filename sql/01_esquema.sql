-- Sistema S33 · Esquema: 20 tablas, 23 claves foráneas, triggers y vistas.
-- Se ejecuta como s33_dba sobre una base s33 VACÍA. Si los esquemas ya existen,
-- falla en CREATE SCHEMA y no borra nada.
\encoding UTF8
CREATE EXTENSION IF NOT EXISTS pgcrypto WITH SCHEMA public;
CREATE SCHEMA operativo;
CREATE SCHEMA analitico;
SET search_path = operativo, analitico, public;
SET timezone = 'America/Guayaquil';

-- ---------------------------------------------------------------------
-- 1. CATÁLOGOS GEOGRÁFICOS (operativo)
-- ---------------------------------------------------------------------
CREATE TABLE provincias (
  id      smallint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  nombre  varchar(60) NOT NULL UNIQUE
);

CREATE TABLE paises (
  id          smallint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  codigo_iso  char(2) NOT NULL UNIQUE,
  nombre      varchar(60) NOT NULL UNIQUE,
  es_local    boolean NOT NULL DEFAULT false      -- true solo para Ecuador
);
CREATE UNIQUE INDEX paises_un_solo_local ON paises (es_local) WHERE es_local;

CREATE TABLE cantones (
  id            smallint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  provincia_id  smallint NOT NULL REFERENCES provincias (id),
  nombre        varchar(80) NOT NULL,
  UNIQUE (provincia_id, nombre)
);

CREATE TABLE origenes (
  id            smallint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  pais_id       smallint NOT NULL REFERENCES paises (id),
  provincia_id  smallint REFERENCES provincias (id),     -- solo visitantes nacionales
  UNIQUE NULLS NOT DISTINCT (pais_id, provincia_id)       -- PostgreSQL 15 o superior
);

-- ---------------------------------------------------------------------
-- 2. HOTELES, HABITACIONES Y TARIFAS (operativo)
-- ---------------------------------------------------------------------
CREATE TABLE hoteles (
  id         int GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  canton_id  smallint NOT NULL REFERENCES cantones (id),
  nombre     varchar(120) NOT NULL,
  categoria  varchar(11) NOT NULL CHECK (categoria IN ('HOTEL', 'HOSTAL', 'HOSTERIA', 'RESORT', 'APART_HOTEL', 'LODGE')),
  estrellas  smallint NOT NULL CHECK (estrellas BETWEEN 1 AND 5),
  direccion  varchar(200) NOT NULL,
  estado     varchar(8) NOT NULL DEFAULT 'ACTIVO' CHECK (estado IN ('ACTIVO', 'INACTIVO'))
);

CREATE TABLE tipos_habitacion (
  id             smallint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  nombre         varchar(40) NOT NULL UNIQUE,
  capacidad_max  smallint NOT NULL CHECK (capacidad_max > 0)
);

CREATE TABLE habitaciones (
  id                  int GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  hotel_id            int NOT NULL REFERENCES hoteles (id),
  tipo_habitacion_id  smallint NOT NULL REFERENCES tipos_habitacion (id),
  numero              varchar(10) NOT NULL,
  piso                smallint NOT NULL CHECK (piso BETWEEN 0 AND 30),
  estado              varchar(14) NOT NULL DEFAULT 'DISPONIBLE'
                      CHECK (estado IN ('DISPONIBLE', 'MANTENIMIENTO', 'FUERA_SERVICIO')),
  UNIQUE (hotel_id, numero)
);

CREATE TABLE temporadas (
  id            smallint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  nombre        varchar(40) NOT NULL,
  fecha_inicio  date NOT NULL UNIQUE,
  fecha_fin     date NOT NULL,
  CHECK (fecha_fin >= fecha_inicio),
  EXCLUDE USING gist (daterange(fecha_inicio, fecha_fin, '[]') WITH &&)   -- dos temporadas no se cruzan
);

CREATE TABLE tarifas (
  id                  int GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  hotel_id            int NOT NULL REFERENCES hoteles (id),
  tipo_habitacion_id  smallint NOT NULL REFERENCES tipos_habitacion (id),
  temporada_id        smallint NOT NULL REFERENCES temporadas (id),
  precio_noche        numeric(10,2) NOT NULL CHECK (precio_noche > 0),
  UNIQUE (hotel_id, tipo_habitacion_id, temporada_id)
);

-- ---------------------------------------------------------------------
-- 3. HUÉSPEDES, RESERVAS Y PAGOS (operativo)
-- ---------------------------------------------------------------------
CREATE TABLE canales (
  id            smallint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  nombre        varchar(40) NOT NULL UNIQUE,
  tipo          varchar(11) NOT NULL CHECK (tipo IN ('DIRECTO', 'OTA', 'AGENCIA', 'CORPORATIVO')),
  comision_pct  numeric(5,2) NOT NULL DEFAULT 0 CHECK (comision_pct BETWEEN 0 AND 100)
);

CREATE TABLE huespedes (
  id                int GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  origen_id         smallint NOT NULL REFERENCES origenes (id),   -- procedencia habitual
  nombres           varchar(60) NOT NULL,
  apellidos         varchar(60) NOT NULL,
  tipo_documento    varchar(9) NOT NULL CHECK (tipo_documento IN ('CEDULA', 'PASAPORTE')),
  documento         bytea NOT NULL,          -- cifrado con pgp_sym_encrypt (dato sensible)
  documento_hash    bytea NOT NULL UNIQUE,   -- digest(tipo || documento): unicidad y búsqueda sin descifrar
  fecha_nacimiento  date CHECK (fecha_nacimiento > DATE '1900-01-01'),
  email             varchar(80) UNIQUE
);

CREATE TABLE reservas (
  id              int GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  hotel_id        int NOT NULL REFERENCES hoteles (id),       -- una reserva pertenece a un solo hotel
  huesped_id      int NOT NULL REFERENCES huespedes (id),
  canal_id        smallint NOT NULL REFERENCES canales (id),
  fecha_reserva   timestamptz NOT NULL DEFAULT now(),
  fecha_checkin   date NOT NULL,
  fecha_checkout  date NOT NULL,
  num_huespedes   smallint NOT NULL CHECK (num_huespedes > 0),
  estado          varchar(10) NOT NULL DEFAULT 'PENDIENTE'
                  CHECK (estado IN ('PENDIENTE', 'CONFIRMADA', 'EN_CURSO', 'FINALIZADA', 'CANCELADA', 'NO_SHOW')),
  CHECK (fecha_checkout > fecha_checkin)
);

CREATE TABLE detalle_reserva (
  reserva_id       int NOT NULL REFERENCES reservas (id) ON DELETE CASCADE,
  habitacion_id    int NOT NULL REFERENCES habitaciones (id),
  tarifa_id        int NOT NULL REFERENCES tarifas (id),
  precio_aplicado  numeric(10,2) NOT NULL CHECK (precio_aplicado > 0),   -- precio pactado por noche
  PRIMARY KEY (reserva_id, habitacion_id)
);

CREATE TABLE metodos_pago (
  id      smallint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  nombre  varchar(30) NOT NULL UNIQUE
);

CREATE TABLE pagos (
  id              int GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  reserva_id      int NOT NULL REFERENCES reservas (id),
  metodo_pago_id  smallint NOT NULL REFERENCES metodos_pago (id),
  monto           numeric(12,2) NOT NULL CHECK (monto > 0),
  fecha           timestamptz NOT NULL,
  estado          varchar(11) NOT NULL DEFAULT 'PENDIENTE'
                  CHECK (estado IN ('PENDIENTE', 'APROBADO', 'RECHAZADO', 'REEMBOLSADO'))
);

-- Índices de apoyo (PostgreSQL no indexa las claves foráneas automáticamente)
CREATE INDEX hoteles_canton            ON hoteles (canton_id);
CREATE INDEX habitaciones_tipo         ON habitaciones (tipo_habitacion_id);
CREATE INDEX tarifas_temporada         ON tarifas (temporada_id);
CREATE INDEX huespedes_origen          ON huespedes (origen_id);
CREATE INDEX reservas_hotel_fechas     ON reservas (hotel_id, fecha_checkin, fecha_checkout);
CREATE INDEX reservas_huesped          ON reservas (huesped_id);
CREATE INDEX detalle_reserva_hab       ON detalle_reserva (habitacion_id);   -- control de solapamiento
CREATE INDEX pagos_reserva             ON pagos (reserva_id);

-- ---------------------------------------------------------------------
-- 4. MODELO ANALÍTICO (esquema analitico, en estrella)
--    Las dimensiones se desnormalizan a propósito (no aplican 3FN).
--    El huésped NO entra a este modelo: es un dato sensible.
-- ---------------------------------------------------------------------
CREATE TABLE analitico.dim_hotel (
  sk_hotel            int PRIMARY KEY,
  hotel_id            int NOT NULL UNIQUE,   -- id del hotel en operativo (filtro por hotel en U3)
  nombre              varchar(120) NOT NULL,
  categoria           varchar(11) NOT NULL,
  estrellas           smallint NOT NULL,
  canton              varchar(80) NOT NULL,
  provincia           varchar(60) NOT NULL,
  total_habitaciones  smallint NOT NULL
);

CREATE TABLE analitico.dim_origen (
  sk_origen    int PRIMARY KEY,
  pais         varchar(60) NOT NULL,
  provincia    varchar(60),
  tipo_origen  varchar(10) NOT NULL CHECK (tipo_origen IN ('NACIONAL', 'EXTRANJERO'))
);

CREATE TABLE analitico.dim_tiempo (
  sk_tiempo   int PRIMARY KEY,           -- formato aaaammdd, p. ej. 20261118
  fecha       date NOT NULL UNIQUE,
  anio        smallint NOT NULL,
  trimestre   smallint NOT NULL CHECK (trimestre BETWEEN 1 AND 4),
  mes         smallint NOT NULL CHECK (mes BETWEEN 1 AND 12),
  dia_semana  smallint NOT NULL CHECK (dia_semana BETWEEN 1 AND 7),   -- 1 = lunes ... 7 = domingo
  es_feriado  boolean NOT NULL,
  temporada   varchar(40) NOT NULL
);

CREATE TABLE analitico.hechos_ocupacion (      -- grano: hotel x origen x noche
  sk_hotel         int NOT NULL REFERENCES analitico.dim_hotel (sk_hotel),
  sk_origen        int NOT NULL REFERENCES analitico.dim_origen (sk_origen),
  sk_tiempo        int NOT NULL REFERENCES analitico.dim_tiempo (sk_tiempo),
  noches_ocupadas  int NOT NULL CHECK (noches_ocupadas >= 0),   -- noches-habitación vendidas
  num_llegadas     int NOT NULL CHECK (num_llegadas >= 0),      -- reservas con check-in esa fecha
  ingreso_total    numeric(14,2) NOT NULL CHECK (ingreso_total >= 0),
  PRIMARY KEY (sk_hotel, sk_origen, sk_tiempo)
);

CREATE TABLE analitico.hechos_disponibilidad (   -- grano: hotel x noche (incluye noches vacías)
  sk_hotel                  int NOT NULL REFERENCES analitico.dim_hotel (sk_hotel),
  sk_tiempo                 int NOT NULL REFERENCES analitico.dim_tiempo (sk_tiempo),
  habitaciones_disponibles  int NOT NULL,
  habitaciones_ocupadas     int NOT NULL,
  PRIMARY KEY (sk_hotel, sk_tiempo),
  CHECK (habitaciones_ocupadas BETWEEN 0 AND habitaciones_disponibles)
);

-- ---------------------------------------------------------------------
-- 5. REGLAS DE INTEGRIDAD QUE PK, FK Y CHECK NO EXPRESAN (triggers)
--    Se usan triggers en lugar de columnas repetidas para no romper la 3FN.
-- ---------------------------------------------------------------------
-- Valida una línea de detalle_reserva:
--   (a) la habitación es del mismo hotel que la reserva;
--   (b) la tarifa es del hotel y tipo de la habitación, y su temporada cubre el check-in;
--   (c) la habitación no está tomada por otra reserva activa en fechas cruzadas.
CREATE FUNCTION fn_validar_detalle(p_reserva int, p_habitacion int, p_tarifa int)
RETURNS void LANGUAGE plpgsql AS $$
DECLARE
  v_res reservas%ROWTYPE;
  v_hab habitaciones%ROWTYPE;
BEGIN
  SELECT * INTO v_res FROM reservas WHERE id = p_reserva;
  -- FOR UPDATE: dos reservas simultáneas de la misma habitación se atienden en fila
  SELECT * INTO v_hab FROM habitaciones WHERE id = p_habitacion FOR UPDATE;

  IF v_hab.hotel_id <> v_res.hotel_id THEN
    RAISE EXCEPTION 'La habitación % no pertenece al hotel % de la reserva %',
      p_habitacion, v_res.hotel_id, p_reserva USING ERRCODE = 'check_violation';
  END IF;

  IF NOT EXISTS (SELECT 1 FROM tarifas ta JOIN temporadas te ON te.id = ta.temporada_id
                 WHERE ta.id = p_tarifa
                   AND ta.hotel_id = v_hab.hotel_id
                   AND ta.tipo_habitacion_id = v_hab.tipo_habitacion_id
                   AND v_res.fecha_checkin BETWEEN te.fecha_inicio AND te.fecha_fin) THEN
    RAISE EXCEPTION 'La tarifa % no corresponde al hotel, tipo de habitación o temporada de la reserva %',
      p_tarifa, p_reserva USING ERRCODE = 'check_violation';
  END IF;

  IF v_res.estado NOT IN ('CANCELADA', 'NO_SHOW') AND EXISTS (
       SELECT 1 FROM detalle_reserva d JOIN reservas r ON r.id = d.reserva_id
       WHERE d.habitacion_id = p_habitacion
         AND d.reserva_id <> p_reserva
         AND r.estado NOT IN ('CANCELADA', 'NO_SHOW')
         AND r.fecha_checkin  < v_res.fecha_checkout
         AND r.fecha_checkout > v_res.fecha_checkin) THEN
    RAISE EXCEPTION 'La habitación % ya está reservada entre % y %',
      p_habitacion, v_res.fecha_checkin, v_res.fecha_checkout USING ERRCODE = 'exclusion_violation';
  END IF;
END $$;

CREATE FUNCTION fn_detalle_validar() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  PERFORM fn_validar_detalle(NEW.reserva_id, NEW.habitacion_id, NEW.tarifa_id);
  RETURN NEW;   -- en un trigger BEFORE, devolver NEW permite la operación
END $$;

CREATE TRIGGER trg_detalle_reserva_validar
BEFORE INSERT OR UPDATE ON detalle_reserva
FOR EACH ROW EXECUTE FUNCTION fn_detalle_validar();

-- Si cambian las fechas, el hotel o el estado de una reserva, se revalidan sus líneas
CREATE FUNCTION fn_reserva_revalidar() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE d record;
BEGIN
  FOR d IN SELECT habitacion_id, tarifa_id FROM detalle_reserva WHERE reserva_id = NEW.id LOOP
    PERFORM fn_validar_detalle(NEW.id, d.habitacion_id, d.tarifa_id);
  END LOOP;
  RETURN NULL;   -- en un trigger AFTER el valor devuelto se ignora
END $$;

CREATE TRIGGER trg_reservas_revalidar
AFTER UPDATE OF fecha_checkin, fecha_checkout, hotel_id, estado ON reservas
FOR EACH ROW EXECUTE FUNCTION fn_reserva_revalidar();

-- Un origen nacional lleva provincia; uno extranjero, no
CREATE FUNCTION fn_origen_validar() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE v_local boolean;
BEGIN
  SELECT es_local INTO v_local FROM paises WHERE id = NEW.pais_id;
  IF v_local AND NEW.provincia_id IS NULL THEN
    RAISE EXCEPTION 'Un origen nacional requiere provincia' USING ERRCODE = 'check_violation';
  ELSIF NOT v_local AND NEW.provincia_id IS NOT NULL THEN
    RAISE EXCEPTION 'Un origen extranjero no lleva provincia' USING ERRCODE = 'check_violation';
  END IF;
  RETURN NEW;
END $$;

CREATE TRIGGER trg_origenes_validar
BEFORE INSERT OR UPDATE ON origenes
FOR EACH ROW EXECUTE FUNCTION fn_origen_validar();

-- ---------------------------------------------------------------------
-- 6. DOCUMENTACIÓN EN EL CATÁLOGO (se ve con \d+ en psql y en pgAdmin 4)
-- ---------------------------------------------------------------------
COMMENT ON SCHEMA operativo IS 'S33 · Modelo operativo en 3FN (equivale a MySQL en la MV3): reservas de los hoteles';
COMMENT ON SCHEMA analitico IS 'S33 · Modelo analítico en estrella (equivale a Impala en la MV7): cámara de turismo';
COMMENT ON TABLE huespedes IS 'Huéspedes. Datos personales ficticios; el documento va cifrado. No pasa al modelo analítico (LOPDP).';
COMMENT ON COLUMN huespedes.documento IS 'pgp_sym_encrypt(documento, clave). La clave de este caso es didáctica; en producción no se escribe en el script.';
COMMENT ON COLUMN huespedes.documento_hash IS 'SHA-256 de tipo_documento || documento: permite UNIQUE y búsquedas sin descifrar';
COMMENT ON TABLE reservas IS 'Reserva de un huésped en un solo hotel; el total y las noches se obtienen en v_reserva_total';
COMMENT ON TABLE detalle_reserva IS 'Relación N:M entre reservas y habitaciones; triggers impiden habitaciones de otro hotel, tarifas incoherentes y solapamientos';
COMMENT ON TABLE tarifas IS 'Precio por noche de un tipo de habitación de un hotel en una temporada';
COMMENT ON TABLE temporadas IS 'Periodos tarifarios; dos temporadas no pueden cruzarse (EXCLUDE)';
COMMENT ON TABLE origenes IS 'Procedencia del visitante: provincia (nacional) o país (extranjero); el tipo se obtiene en v_origen';
COMMENT ON TABLE analitico.hechos_ocupacion IS 'Noches-habitación vendidas, llegadas e ingreso por hotel, origen y noche';
COMMENT ON TABLE analitico.hechos_disponibilidad IS 'Habitaciones disponibles y ocupadas por hotel y noche: base de la tasa de ocupación';

-- ---------------------------------------------------------------------
-- 8. NIVEL EXTERNO (ANSI/SPARC): vistas que reemplazan los valores derivados
-- ---------------------------------------------------------------------
CREATE VIEW v_origen AS
SELECT o.id AS origen_id, pa.nombre AS pais, pr.nombre AS provincia,
       CASE WHEN pa.es_local THEN 'NACIONAL' ELSE 'EXTRANJERO' END AS tipo_origen
FROM origenes o
JOIN paises pa ON pa.id = o.pais_id
LEFT JOIN provincias pr ON pr.id = o.provincia_id;
COMMENT ON VIEW v_origen IS 'Origen con su tipo NACIONAL/EXTRANJERO (derivado de paises.es_local)';

CREATE VIEW v_reserva_total AS
SELECT r.id AS reserva_id, h.nombre AS hotel, r.estado, r.fecha_checkin, r.fecha_checkout,
       r.fecha_checkout - r.fecha_checkin AS noches,
       count(d.habitacion_id) AS habitaciones,
       COALESCE(sum(d.precio_aplicado), 0) * (r.fecha_checkout - r.fecha_checkin) AS total
FROM reservas r
JOIN hoteles h ON h.id = r.hotel_id
LEFT JOIN detalle_reserva d ON d.reserva_id = r.id
GROUP BY r.id, h.nombre;
COMMENT ON VIEW v_reserva_total IS 'Noches y total de cada reserva (no se guardan en las tablas: son derivables)';

-- Vistas analíticas (U2: ocupación y tarifa promedio por habitación ocupada)
CREATE VIEW analitico.v_ocupacion_diaria AS
SELECT h.nombre AS hotel, h.canton, t.fecha, t.temporada,
       d.habitaciones_ocupadas, d.habitaciones_disponibles,
       round(100.0 * d.habitaciones_ocupadas / NULLIF(d.habitaciones_disponibles, 0), 1) AS porcentaje_ocupacion
FROM analitico.hechos_disponibilidad d
JOIN analitico.dim_hotel  h ON h.sk_hotel  = d.sk_hotel
JOIN analitico.dim_tiempo t ON t.sk_tiempo = d.sk_tiempo;
COMMENT ON VIEW analitico.v_ocupacion_diaria IS 'Tasa de ocupación por hotel y noche';

CREATE VIEW analitico.v_tarifa_promedio AS
SELECT h.nombre AS hotel, t.anio, t.mes,
       sum(f.noches_ocupadas) AS noches_ocupadas,
       sum(f.ingreso_total) AS ingreso,
       round(sum(f.ingreso_total) / NULLIF(sum(f.noches_ocupadas), 0), 2) AS tarifa_promedio
FROM analitico.hechos_ocupacion f
JOIN analitico.dim_hotel  h ON h.sk_hotel  = f.sk_hotel
JOIN analitico.dim_tiempo t ON t.sk_tiempo = f.sk_tiempo
GROUP BY h.nombre, t.anio, t.mes;
COMMENT ON VIEW analitico.v_tarifa_promedio IS 'Tarifa promedio por habitación ocupada (ingreso / noches) por hotel y mes';
