# Laboratorio 4.3 · Diseño y evaluación de índices

## 1. Información general

| Elemento | Registro |
| :--- | :--- |
| **Motores y versiones** | PostgreSQL 18 (`psql.exe`) y MongoDB 7 (`mongosh`) |
| **Base de datos** | `bdventas` (PostgreSQL) / `BDventas` (MongoDB) |
| **Tabla / Colección** | `public.ventas` (50,000 registros) / `ventas` |
| **Objetivo de la prueba** | Evaluar el impacto en el rendimiento de lectura, plan de ejecución, uso de índices y almacenamiento al crear un índice simple (`idcliente`) y un índice compuesto (`estado`, `fecha_venta DESC`). |
| **Scripts ejecutados** | `PostgreSQL\03_laboratorio_4_3_indices.sql` y `MongoDB\03_laboratorio_4_3_indices.js` |
| **Evidencias** | PostgreSQL: `E4.3-A.PNG` a `E4.3-G.PNG` · MongoDB: `E4.3-H.PNG` a `E4.3-J.PNG` |

---

## 2. Resultados en PostgreSQL (`bdventas`)

### 2.1. Consulta 1: Búsqueda por cliente (`idcliente = 101`)

| Métrica | Antes (Sin índice) | Después (`idx_ventas_cliente`) | Mejora / Cambio |
| :--- | :--- | :--- | :--- |
| **Tipo de escaneo** | `Seq Scan on ventas` | `Bitmap Heap Scan` / `Bitmap Index Scan` | Usa el índice |
| **Costo estimado** | `0.00..1046.00` | `4.48..83.59` | **-92.0%** |
| **Filas devueltas** | `24` (removidas: `49,976`) | `24` | Mismo resultado |
| **Buffers leídos/hit** | `shared hit=421` | `shared hit=23 read=2` | **-94.0%** páginas |
| **Planning Time** | `1.076 ms` | `0.195 ms` | Más rápido |
| **Execution Time** | **`3.525 ms`** | **`0.085 ms`** | **41.5x más rápido (-97.6%)** |
| **Evidencia** | `E4.3-A.PNG` | `E4.3-C.PNG` | — |

### 2.2. Consulta 2: Búsqueda por estado y fecha (`estado = 'pagada' AND fecha_venta >= '2026-01-01'` con `ORDER BY` y `LIMIT`)

| Métrica | Antes (Sin índice) | Después (`idx_ventas_estado_fecha`) | Mejora / Cambio |
| :--- | :--- | :--- | :--- |
| **Tipo de escaneo** | `Seq Scan` + `Sort (quicksort 25kB)` | `Index Scan using idx_ventas_estado_fecha` | Elimina el `Sort` en memoria |
| **Costo estimado** | `1171.01..1171.02` | `0.29..8.31` | **-99.3%** |
| **Filas devueltas** | `0` (removidas: `50,000`) | `0` | Mismo resultado |
| **Buffers leídos/hit** | `shared hit=424` | `shared read=2` | **-99.5%** páginas |
| **Planning Time** | `0.164 ms` | `0.137 ms` | Similar |
| **Execution Time** | **`4.370 ms`** | **`0.068 ms`** | **64.3x más rápido (-98.4%)** |
| **Evidencia** | `E4.3-B.PNG` | `E4.3-D.PNG` | — |

### 2.3. Índices creados en `public.ventas` (`E4.3-E.PNG`)

Según la consulta a `pg_indexes`, la tabla quedó con los siguientes 3 índices B-Tree:
1. **`ventas_pkey`**: `CREATE UNIQUE INDEX ventas_pkey ON public.ventas USING btree (id)`
2. **`idx_ventas_cliente`**: `CREATE INDEX idx_ventas_cliente ON public.ventas USING btree (idcliente)`
3. **`idx_ventas_estado_fecha`**: `CREATE INDEX idx_ventas_estado_fecha ON public.ventas USING btree (estado, fecha_venta DESC)`

### 2.4. Costo de almacenamiento (`E4.3-F.PNG`)

| Elemento | Tamaño | Proporción respecto a la tabla |
| :--- | :--- | :--- |
| **Tabla (`tamano_tabla`)** | `3368 kB` (~3.29 MB) | 100% |
| **Índices (`tamano_indices`)** | `1896 kB` (~1.85 MB) | **56.3%** del tamaño de la tabla |

### 2.5. Incidencia detectada en la inserción de prueba (`E4.3-G.PNG`)

Al ejecutar el `INSERT` masivo de prueba con `\timing on`, se presentó el siguiente error en `7.202 ms`:

> `ERROR: el nuevo registro para la relación «ventas» viola la restricción «check» «ventas_ciudad_check»`  
> `DETALLE: La fila que falla contiene (50002, 7001, 2026-12-01, 150.00, pagada, CuliacÃ¡n).`

* **Causa raíz:** Problema de codificación de caracteres (`UTF-8` vs `WIN1252`/consola de Windows) al interpretar el acento de `"Culiacán"`, lo que generó `"CuliacÃ¡n"` y provocó el rechazo por la restricción `CHECK`.
* **Solución recomendada:** Usar codificación UTF-8 explícita (`\encoding UTF8` en `psql` o `chcp 65001` en Windows) antes de ejecutar el script.

---

## 3. Resultados en MongoDB (`BDventas`)

### 3.1. Índices creados en `ventas` (`E4.3-H.PNG`)

Mediante `db.ventas.getIndexes()` se verificaron los siguientes índices:
1. **`_id_`** (`{ _id: 1 }`) — índice único predeterminado.
2. **`idx_ventas_cliente`** (`{ idcliente: 1 }`) — índice simple.
3. **`idx_ventas_estado_fecha`** (`{ estado: 1, fecha_venta: -1 }`) — índice compuesto.

### 3.2. Consulta 1: Búsqueda por cliente (`idcliente: 101`) (`E4.3-H.PNG`, `E4.3-I.PNG`)

**Comando:** `db.ventas.find({ idcliente: 101 }).explain("executionStats").executionStats`

| Métrica | Valor |
| :--- | :--- |
| `executionSuccess` | `true` |
| `nReturned` | `26` |
| `executionTimeMillis` | **`0 ms`** |
| `totalKeysExamined` | `26` |
| `totalDocsExamined` | `26` |
| **Etapa (`stage`)** | `IXSCAN` → `FETCH` |
| **Índice utilizado** | `idx_ventas_cliente` |
| `indexBounds` | `{ idcliente: [ '[101, 101]' ] }` |
| `seeks` | `1` |

**Interpretación:** El optimizador utilizó directamente el índice `idx_ventas_cliente` (`IXSCAN`) examinando exactamente las 26 claves y 26 documentos devueltos (ratio 1:1), logrando un tiempo de ejecución de `0 ms`.

### 3.3. Consulta 2: Búsqueda por estado y fecha (`E4.3-J.PNG`)

**Comando:** `db.ventas.find({ estado: "pagada", fecha_venta: { $gte: ISODate("2026-01-01T00:00:00Z") } }).explain("executionStats").executionStats`

| Métrica | Valor |
| :--- | :--- |
| `executionSuccess` | `true` |
| `nReturned` | `13336` |
| `executionTimeMillis` | **`39 ms`** |
| `totalKeysExamined` | `13336` |
| `totalDocsExamined` | `13336` |
| **Etapa (`stage`)** | `IXSCAN` → `FETCH` |
| **Índice utilizado** | `idx_ventas_estado_fecha` |
| `seeks` | `1` |

**Interpretación:** La consulta aprovechó el índice compuesto `idx_ventas_estado_fecha` (`{ estado: 1, fecha_venta: -1 }`) para filtrar por igualdad en `estado` y rango en `fecha_venta`. Se examinaron exactamente 13,336 claves y 13,336 documentos (ratio 1:1, sin documentos descartados), completándose en `39 ms`.

---

## 4. Comparativa general PostgreSQL vs. MongoDB

| Criterio | PostgreSQL 18 | MongoDB 7 |
| :--- | :--- | :--- |
| **Búsqueda por `idcliente = 101`** | `Bitmap Index Scan` en **`0.085 ms`** (24 filas) | `IXSCAN` en **`0 ms`** (26 documentos) |
| **Búsqueda por `estado` y `fecha_venta`** | `Index Scan` en **`0.068 ms`** (0 filas) | `IXSCAN` en **`39 ms`** (13,336 documentos) |
| **Selectividad lograda** | ~94%–99.5% menos páginas leídas | Ratio **1:1** (`totalKeysExamined == totalDocsExamined == nReturned`) |
| **Costo observado** | Los índices ocupan `1896 kB` (**56.3%** de la tabla) | Mayor mantenimiento en escritura para cada índice adicional |

---

## 5. Propuesta de conjunto mínimo de índices y conclusión

### Conjunto mínimo recomendado (ambos motores)
* **Mantener clave primaria (`ventas_pkey` / `_id_`)**: Indispensable para integridad y búsquedas puntuales por identificador.
* **Mantener índice simple `idx_ventas_cliente`**: Justificado por su alta selectividad (24–26 registros), con tiempos de respuesta cercanos a `0 ms`.
* **Mantener índice compuesto `idx_ventas_estado_fecha (estado, fecha_venta DESC)`**: Efectivo para filtros combinados por igualdad (`estado`) y rango/ordenamiento (`fecha_venta`), eliminando operaciones `Sort` en memoria en PostgreSQL y logrando escaneos exactos `IXSCAN` en MongoDB.

### Índices que NO crearía
* **Índice individual en `estado`**: Baja cardinalidad y ya cubierto por el prefijo izquierdo de `idx_ventas_estado_fecha`.
* **Índices en `ciudad` o `importe` sin demanda comprobada**: Agregarían consumo innecesario de disco, caché y tiempo en operaciones de escritura.

### Conclusión
Los índices demostraron mejorar drásticamente el rendimiento de lectura en ambos motores: en PostgreSQL se redujo el tiempo de ejecución entre **41x y 64x**, mientras que en MongoDB se logró un ratio de inspección **1:1** mediante `IXSCAN`. El experimento también evidenció que los índices tienen un costo tangible de almacenamiento (56.3% del tamaño de la tabla en PostgreSQL) y mantenimiento, por lo que deben diseñarse únicamente para los patrones de consulta reales.