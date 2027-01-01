-- Versión correcta para MariaDB: un solo rol, y la cuenta va con FOR.
SET DEFAULT ROLE rol_ventas FOR 'app_ventas'@'10.0.2.15';
SELECT User, Host, default_role FROM mysql.user WHERE User = 'app_ventas';
