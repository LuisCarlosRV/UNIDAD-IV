# Laboratorio 4.6 · Tablero y diagnóstico

## 1. Información general

| Elemento | Registro |
| :--- | :--- |
| **Motores y versiones** | PostgreSQL `18.6` (64-bit, Windows) y MongoDB `7.0.48` (`mongosh 2.14.3`) |
| **Base de datos** | `bdventas` (PostgreSQL) / `BDventas` (MongoDB) |
| **Tabla / Colección** | `public.ventas` / `ventas` |
| **Objetivo de la prueba** | Recopilar métricas básicas de desempeño, disponibilidad y almacenamiento en ambos motores, diseñar un tablero de monitoreo con al menos seis indicadores, definir tres alertas operativas y documentar un diagnóstico controlado. |
| **Scripts / comandos ejecutados** | `PostgreSQL\07_laboratorio_4_6_monitoreo.sql` y comandos de diagnóstico en `mongosh` |
| **Evidencias** | `E4.6-A.PNG` (PostgreSQL) y `E4.6-B.PNG` (MongoDB) |

---

## 2. Resultados en PostgreSQL (`bdventas` · `E4.6-A.PNG`)

### 2.1. Versión y sesiones activas (`pg_stat_activity`)
* **Versión:** `PostgreSQL 18.6 on x86_64-windows, compiled by msvc-19.44.35229, 64-bit`
* **Sesión activa registrada:**

| `pid` | `usename` | `state` | `wait_event_type` | `wait_event` | `duracion` |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `14628` | `postgres` | `active` | *(vacío)* | *(vacío)* | `00:00:00` |

### 2.2. Contadores de actividad (`pg_stat_database`)

| `datname` | `xact_commit` | `xact_rollback` | `tup_inserted` | `tup_updated` | `tup_deleted` |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `bdventas` | **`214`** | `3` | `10` | `14` | `0` |

### 2.3. Almacenamiento y estadísticas de tabla (`pg_stat_user_tables`)

| Métrica | Valor |
| :--- | :--- |
| **Tamaño total de la base (`tamano_base`)** | **`13 MB`** |
| **Tamaño total de `ventas` (`tamano_total_ventas`)** | **`5304 kB`** (\~5.18 MB, tabla + índices) |
| **Tuplas vivas (`n_live_tup`)** | `50000` |
| **Tuplas muertas (`n_dead_tup`)** | `2` |
| **Último `ANALYZE` (`last_analyze`)** | `2026-12-17 21:50:57.820047-06` |

### 2.4. Plan de verificación de consulta (`Index Only Scan`)
```text
Aggregate  (cost=8.31..8.32 rows=1 width=8) (actual time=0.022..0.022 rows=1.00 loops=1)
  Buffers: shared hit=2
  ->  Index Only Scan using idx_ventas_estado_fecha on ventas
        Index Cond: (estado = 'pagada'::text)
        Heap Fetches: 0
        Index Searches: 1
        Buffers: shared hit=2
Planning Time: 1.757 ms
Execution Time: 0.041 ms
```
**Interpretación:** La consulta se resolvió exclusivamente desde el índice compuesto `idx_ventas_estado_fecha` (`Heap Fetches: 0`), leyendo solo 2 buffers en caché y completándose en **`0.041 ms`**.

---

## 3. Resultados en MongoDB (`BDventas` · `E4.6-B.PNG`)

### 3.1. Conexiones (`db.serverStatus().connections`)

| Métrica | Valor |
| :--- | :--- |
| **Actuales (`current`)** | `10` |
| **Disponibles (`available`)** | `208745` |
| **Total creadas (`totalCreated`)** | `45` |
| **Rechazadas (`rejected`)** | `0` |
| **Activas (`active`)** | `3` |
| **En cola (`queuedForEstablishment`)** | `0` |

### 3.2. Contadores operativos (`db.serverStatus().opcounters`)

| Operación | Valor acumulado |
| :--- | :--- |
| `insert` | **`20402`** |
| `query` | `43` |
| `update` | `21` |
| `delete` | `4` |
| `getmore` | `0` |
| `command` | `574` |

*(Nota: en la captura `E4.6-B.PNG` el comando `db.runCommand({ validate: "ventas" })` aparece escrito en el prompt pendiente de confirmación de salida.)*

---

## 4. Diseño del tablero de monitoreo (6 indicadores)

| # | Indicador | Unidad | Motor / Fuente | Línea base observada |
| :--- | :--- | :--- | :--- | :--- |
| 1 | **Tiempo de ejecución de consultas clave** | `ms` | PostgreSQL (`EXPLAIN`) / MongoDB (`executionStats`) | `0.041 ms` (PG) / `0 ms` (Mongo) |
| 2 | **Transacciones / Operaciones acumuladas** | `ops` / `tx/s` | `pg_stat_database` / `opcounters` | `214` commits (PG) / `20,402` inserts (Mongo) |
| 3 | **Conexiones activas vs. disponibles** | conexiones | `pg_stat_activity` / `serverStatus().connections` | `1` activa (PG) / `10` actuales de `208,745` (Mongo) |
| 4 | **Tamaño de base de datos y tabla** | `MB` / `kB` | `pg_database_size` / `db.stats()` | `13 MB` BD, `5304 kB` `ventas` |
| 5 | **Tuplas muertas / Higiene de tabla** | filas (`tup`) | `pg_stat_user_tables.n_dead_tup` | `2` tuplas muertas |
| 6 | **Esperas por bloqueo (`Lock`)** | sesiones | `pg_stat_activity` (`wait_event_type`) | `0` sesiones bloqueadas |

---

## 5. Alertas operativas definidas

| Alerta | Condición / Umbral | Duración | Severidad | Acción sugerida |
| :--- | :--- | :--- | :--- | :--- |
| **1. Saturación de conexiones** | Uso de conexiones $> 80\%$ del límite disponible (o `rejected > 0` en MongoDB). | `> 2 min` | **Crítica** | Revisar el pool de conexiones de la aplicación, identificar sesiones inactivas o zombis y ajustar el tamaño del pool. |
| **2. Consultas lentas / Bloqueos** | Sesión activa con `duracion > 5 s` o `wait_event_type = 'Lock'`. | `> 1 min` | **Alta** | Inspeccionar `pg_stat_activity` / `currentOp`, localizar el PID bloqueador y analizar el plan de ejecución. |
| **3. Crecimiento de tuplas muertas** | `n_dead_tup > 20%` de `n_live_tup` en `public.ventas`. | `> 15 min` | **Media** | Verificar que `autovacuum` esté operando correctamente y programar `VACUUM (ANALYZE) ventas` en ventana controlada. |

---

## 6. Reporte de diagnóstico de incidente controlado

* **Síntoma evaluado:** Validación de salud, estadísticas y respuesta de una consulta de conteo sobre `ventas` (`estado = 'pagada'`).
* **Evidencia revisada:**
  * Sesiones activas sin eventos de espera (`wait_event_type` vacío, `duracion = 00:00:00`).
  * Estadísticas actualizadas (`last_analyze = 2026-12-17 21:50:57`), con solo `2` tuplas muertas frente a `50,000` tuplas vivas.
  * Plan de ejecución óptimo (`Index Only Scan` con `Heap Fetches: 0` y `Execution Time: 0.041 ms`).
* **Conclusión del diagnóstico:** Ambos motores operan en condiciones saludables, sin contención de bloqueos, sin saturación de conexiones (`0` rechazadas en MongoDB) y con un uso eficiente de índices y caché.

## 7. Conclusión

El monitoreo sistemático con vistas nativas (`pg_stat_activity`, `pg_stat_database`, `pg_stat_user_tables`) y comandos de diagnóstico (`serverStatus().connections`, `opcounters`) permite establecer una línea base confiable de desempeño y capacidad. Con el tablero de seis indicadores y las tres alertas definidas es posible detectar tempranamente bloqueos, saturación de conexiones o degradación de estadísticas antes de que afecten a los usuarios.