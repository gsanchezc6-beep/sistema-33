# Ficha técnica — Sistema S33

**Tabla 1. Ficha técnica del sistema**

| Campo | Dato |
| :--- | :--- |
| Número y nombre | S33 · Analítica de ocupación hotelera regional. |
| Propósito y usuarios típicos | Los hoteles registran habitaciones, tarifas, reservas y pagos. La cámara de turismo consulta la ocupación y los ingresos por cantón y temporada sin acceder a los datos de los huéspedes. |
| SGBD principal: modelo y arquitectura | PostgreSQL 18.6, relacional y centralizado. Las claves foráneas vinculan reservas, habitaciones y pagos. Los esquemas `operativo` y `analitico` separan el registro diario de las consultas agregadas. |
| SGBD secundario: modelo y arquitectura | MySQL 8.4.11, relacional y centralizado. Permite comparar la administración de cuentas y permisos con PostgreSQL. Su MV también funciona como cliente de pruebas mediante `psql`. |
| CAP y PACELC, si alguno es distribuido | No aplica. Cada motor mantiene su propia base en un servidor. Las dos MV no forman un clúster ni replican una misma base entre nodos. |
| Quién se conecta a cada MV | El DBA administra cada motor localmente. `Win11-MySQL` se conecta a PostgreSQL con `psql`. El anfitrión usa `pgAdmin`. Ambos acceden a `s33` con `s33_dba`. |

## Red de las máquinas virtuales

| MV | IP en `red-bd` | SGBD y puerto |
| :--- | :--- | :--- |
| Win11-PostgreSQL | 192.168.50.13 | PostgreSQL 18.6, 5432 |
| Win11-MySQL | 192.168.50.12 | MySQL 8.4.11, 3306 |

*Nota:* Antes de modificar la configuración se guardó el *snapshot* `antes-de-la-practica_2026-12-25` en cada MV.
