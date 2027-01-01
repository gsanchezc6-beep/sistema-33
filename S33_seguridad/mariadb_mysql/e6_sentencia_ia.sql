-- e6_sentencia_ia.sql · E6. Las cuatro sentencias que la IA dio por válidas en MariaDB.
-- Ejecutar con: mariadb --force -vvv (o mysql --force -vvv). Base y datos de prueba.
SELECT VERSION();
CREATE DATABASE IF NOT EXISTS ventas_prueba;
CREATE TABLE ventas_prueba.ventas (id INT PRIMARY KEY);
CREATE ROLE rol_ventas;
GRANT SELECT ON ventas_prueba.* TO rol_ventas;
CREATE USER 'app_ventas'@'10.0.2.15';
GRANT rol_ventas TO 'app_ventas'@'10.0.2.15';
SET DEFAULT ROLE ALL TO 'app_ventas'@'10.0.2.15';
