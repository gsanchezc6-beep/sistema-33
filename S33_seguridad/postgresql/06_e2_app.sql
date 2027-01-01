-- E2 · cta_s33_app
SELECT current_user, inet_client_addr() AS desde;
-- PERMITIDO: registrar una reserva con el procedimiento (se deshace al final)
BEGIN;
CALL sp_registrar_reserva(1, 1, 1, '2026-12-20', '2026-12-22', 1, ARRAY[1,2]);
ROLLBACK;
-- PERMITIDO: registrar un huésped ficticio sin poder leer después su documento
BEGIN;
INSERT INTO huespedes (origen_id, nombres, apellidos, tipo_documento, documento, documento_hash)
VALUES (1, 'Prueba', 'Ficticia', 'CEDULA', '\x00', '\x01') RETURNING id, nombres;
ROLLBACK;
-- RECHAZADO
SELECT documento FROM huespedes LIMIT 1;
DELETE FROM reservas WHERE id = 1;
UPDATE tarifas SET precio_noche = 1;
UPDATE pagos SET monto = 1 WHERE id = 1;
SELECT * FROM analitico.hechos_ocupacion LIMIT 1;
CREATE ROLE intruso SUPERUSER;
