# Laboratorio 4.2 – Optimización comparativa

## 1. Objetivo

Incrementar el volumen de información de PostgreSQL 18 y MongoDB 7, ejecutar consultas de referencia, analizar sus planes de ejecución y comparar los resultados obtenidos antes y después de reescribir las consultas y actualizar las estadísticas.

## 2. Entorno de trabajo

| Característica | PostgreSQL | MongoDB |
|---|---|---|
| Versión | PostgreSQL 18 | MongoDB 7 |
| Base de datos | BDventas | BDventas |
| Tabla/colección | ventas | ventas |
| Campo de consulta | fecha_venta | fecha_venta |

## 3. PostgreSQL 18

### 3.1. Carga de información

Durante la ejecución de `02_laboratorio_4_2_optimizacion.sql`, el intento de insertar 10,000 ventas adicionales produjo un error de restricción `CHECK`.

El mensaje identificó como registro rechazado:

- id: 50001
- idcliente: 101
- fecha_venta: 2026-01-02
- importe: 100.01
- estado: pagada
- ciudad: Mazatlán

Después del error, el conteo mostró **50,000 registros**. Por lo tanto, la carga adicional no se completó y no se debe afirmar que PostgreSQL alcanzó 60,000 filas.

La restricción debe revisarse antes de repetir la inserción. No se recomienda eliminarla ni desactivarla sin conocer su finalidad.

### 3.2. Consulta original

Se ejecutó:

```sql
EXPLAIN (ANALYZE, BUFFERS)
SELECT *
FROM ventas
WHERE fecha_venta >= TIMESTAMP '2026-01-10 00:00:00'
  AND fecha_venta < TIMESTAMP '2026-01-11 00:00:00';
```

Resultados:

| Métrica | Resultado |
|---|---:|
| Plan | Seq Scan |
| Filas devueltas | 80 |
| Filas descartadas | 49,920 |
| Filas examinadas | 50,000 |
| Tiempo de planificación | 2.257 ms |
| Tiempo de ejecución | 3.556 ms |
| Buffers compartidos | 421 |

PostgreSQL utilizó un escaneo secuencial (`Seq Scan`). Examinó las 50,000 filas, devolvió 80 que cumplieron el rango de fechas y descartó 49,920.

### 3.3. Consulta reescrita con proyección

Se ejecutó:

```sql
EXPLAIN (ANALYZE, BUFFERS)
SELECT id, idcliente, importe
FROM ventas
WHERE fecha_venta >= TIMESTAMP '2026-01-10 00:00:00'
  AND fecha_venta < TIMESTAMP '2026-01-11 00:00:00';
```

Resultados:

| Métrica | Resultado |
|---|---:|
| Plan | Seq Scan |
| Filas devueltas | 80 |
| Filas descartadas | 49,920 |
| Filas examinadas | 50,000 |
| Tiempo de planificación | 0.071 ms |
| Tiempo de ejecución | 3.298 ms |
| Buffers compartidos | 421 |
| Ancho estimado de fila | 15 bytes |

La consulta devolvió las mismas 80 filas, pero solicitó únicamente tres columnas. El plan continuó siendo `Seq Scan`, ya que todavía no se había creado un índice para `fecha_venta`.

### 3.4. Actualización de estadísticas

Se ejecutó `ANALYZE ventas`. El resultado de las estadísticas fue:

| Métrica | Resultado |
|---|---:|
| Tabla | ventas |
| Filas vivas estimadas (`n_live_tup`) | 50,000 |
| Último ANALYZE | 2026-12-17 21:09:38 (aprox.) |

Después se repitió la consulta con proyección.

| Métrica | Resultado |
|---|---:|
| Plan | Seq Scan |
| Filas devueltas | 80 |
| Filas descartadas | 49,920 |
| Filas examinadas | 50,000 |
| Filas estimadas por el plan | 53 |
| Tiempo de planificación | 0.127 ms |
| Tiempo de ejecución | 3.334 ms |
| Buffers compartidos | 421 |

La estimación del optimizador fue de 53 filas, mientras que el resultado real fue de 80. El tiempo de ejecución fue de 3.334 ms. No se observó una mejora significativa frente a los 3.298 ms de la medición anterior.

### 3.5. Análisis de PostgreSQL

La consulta original tardó 3.556 ms; la consulta con proyección tardó 3.298 ms; y la consulta repetida después de `ANALYZE` tardó 3.334 ms.

La proyección redujo las columnas recuperadas, pero no evitó que PostgreSQL examinara las 50,000 filas. La actualización de estadísticas modificó la estimación de filas del plan, aunque el acceso continuó siendo secuencial.

Los tiempos son mediciones puntuales y pueden variar por caché, carga del equipo y condiciones de ejecución. La diferencia observada no representa una mejora garantizada.

## 4. MongoDB 7

### 4.1. Carga de información

Se ejecutó el archivo `02_laboratorio_4_2_optimizacion.js` mediante `mongosh`.

La salida mostró:

```text
Total de ventas:
10003
```

Por lo tanto, la colección `ventas` terminó con **10,003 documentos**.

El conteo confirma que se agregaron 10,000 documentos a los tres que ya existían al inicio de esta práctica.

### 4.2. Resultados pendientes de executionStats

La captura disponible confirma el volumen final, pero no muestra las salidas completas de `explain("executionStats")` ni de `db.ventas.stats()`. Por ello, no es posible registrar todavía el tiempo de ejecución, los documentos examinados, los documentos devueltos ni la etapa del plan de MongoDB.

Para completar esta sección se deben guardar los resultados de:

```javascript
db.ventas.find({
  fecha_venta: {
    $gte: ISODate("2026-01-10T00:00:00Z"),
    $lt: ISODate("2026-01-11T00:00:00Z")
  }
}).explain("executionStats");
```

```javascript
db.ventas.find(
  {
    fecha_venta: {
      $gte: ISODate("2026-01-10T00:00:00Z"),
      $lt: ISODate("2026-01-11T00:00:00Z")
    }
  },
  { _id: 0, idcliente: 1, importe: 1 }
).explain("executionStats");
```

```javascript
db.ventas.stats();
```

## 5. Comparación de resultados disponibles

| Métrica | PostgreSQL 18 | MongoDB 7 |
|---|---:|---:|
| Filas/documentos al finalizar la carga | 50,000 | 10,003 |
| Carga adicional completada | No; error CHECK | Sí |
| Plan de ejecución confirmado | Seq Scan | Pendiente |
| Resultados de consulta | 80 | Pendiente |
| Tiempo de ejecución | 3.556 / 3.298 / 3.334 ms | Pendiente |

Los volúmenes son diferentes, por lo que no se deben comparar directamente los tiempos de ambos motores. Una comparación válida requiere conjuntos de datos y consultas equivalentes, así como condiciones de prueba similares.

## 6. Problemas identificados y acciones pendientes

### 6.1. Restricción CHECK en PostgreSQL

Para identificar la condición que rechazó el registro, ejecutar:

```sql
\d+ ventas

SELECT
    conname,
    pg_get_constraintdef(oid) AS definicion
FROM pg_constraint
WHERE conrelid = 'ventas'::regclass;
```

Se debe revisar la regla y adaptar el script de carga para que los nuevos registros cumplan las restricciones existentes. No se debe desactivar una regla de integridad sin justificación.

### 6.2. Resultados pendientes de MongoDB

Faltan las dos salidas de `executionStats` y las estadísticas de `db.ventas.stats()`. Esos resultados permitirán completar la comparación de ejecución de MongoDB.

## 7. Evidencias

| Archivo | Descripción |
|---|---|
| E4.2-A.png | Error de restricción CHECK y conteo de PostgreSQL. |
| E4.2-B.png | Plan de ejecución de la consulta original en PostgreSQL. |
| E4.2-C.png | Consulta con proyección en PostgreSQL. |
| E4.2-D.png | Resultado de ANALYZE y nueva medición de PostgreSQL. |
| E4.2-E.png | Conteo final de documentos MongoDB: 10,003. |
| E4.2-F.png | `executionStats` de consulta original MongoDB (pendiente). |
| E4.2-G.png | `executionStats` de consulta con proyección MongoDB (pendiente). |
| E4.2-H.png | Estadísticas de colección MongoDB (pendiente). |

## 8. Conclusión

En el laboratorio 4.2 se evaluó el comportamiento de consultas en PostgreSQL 18 y MongoDB 7 después de intentar incrementar el volumen de información. En PostgreSQL, la inserción adicional fue rechazada por una restricción `CHECK`, por lo que la tabla conservó sus 50,000 filas. Aun así, se ejecutaron las consultas de diagnóstico: la búsqueda por fecha utilizó un escaneo secuencial, examinó 50,000 filas y devolvió 80 resultados.

La consulta con proyección registró 3.298 ms, frente a 3.556 ms de la consulta original. Después de actualizar las estadísticas con `ANALYZE`, el tiempo fue de 3.334 ms. El plan continuó utilizando `Seq Scan`, por lo que no se observó un cambio en el método de acceso.

En MongoDB, el script de carga terminó mostrando 10,003 documentos en la colección `ventas`. Sin embargo, es necesario registrar los planes `executionStats` y las estadísticas de la colección para completar la comparación.

Los resultados muestran la importancia de respetar las restricciones de integridad, revisar los planes de ejecución y utilizar conjuntos de datos equivalentes al comparar gestores de bases de datos. La evaluación de índices se continuará en el laboratorio 4.3.
