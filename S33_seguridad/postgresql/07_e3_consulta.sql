-- E3 · cta_s33_consulta
SELECT current_user, inet_client_addr() AS desde;
-- PERMITIDO: indicadores sin datos personales
SELECT hotel, anio, mes, noches_ocupadas, tarifa_promedio
FROM v_tarifa_promedio ORDER BY ingreso DESC LIMIT 3;
-- RECHAZADO
SELECT nombres, email FROM operativo.huespedes LIMIT 1;
UPDATE analitico.dim_hotel SET nombre = 'x';
