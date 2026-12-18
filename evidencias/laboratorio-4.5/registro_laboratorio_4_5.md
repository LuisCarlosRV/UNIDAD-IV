# Laboratorio 4.5 · Transacciones, concurrencia y atomicidad

## 1. Información general

| Elemento | Registro |
| :--- | :--- |
| **Motores y versiones** | PostgreSQL 18 (`psql.exe`) y MongoDB 7 (`mongosh`) |
| **Base de datos** | `bdventas` (PostgreSQL) / `BDventas` (MongoDB) |
| **Tabla / Colección** | `public.ventas` / `ventas` |
| **Objetivo de la prueba** | Analizar el comportamiento de las transacciones y bloqueos en PostgreSQL mediante dos sesiones concurrentes (`pg_stat_activity`), y comprobar la ejecución de una actualización atómica con `$inc` en MongoDB. |
| **Scripts ejecutados** | `PostgreSQL\05_laboratorio_4_5_concurrencia_sesion_A.sql`, `PostgreSQL\06_laboratorio_4_5_concurrencia_sesion_B.sql` y comandos en `mongosh` |
| **Evidencias** | `E4.5-A.PNG`, `E4.5-B.PNG` |

## 2. Resultados en PostgreSQL (`bdventas`)

### 2.1. Ejecución de sesiones concurrentes y monitoreo (`E4.5-A.PNG`)

Se abrieron dos ventanas de Símbolo del sistema (CMD) en `C:\Users\Luis\Documents\UNIDAD-IV`:

* **Ventana 1 (Sesión A):**
  ```cmd
  "C:\Program Files\PostgreSQL\18\bin\psql.exe" -U postgres -d bdventas -f PostgreSQL\05_laboratorio_4_5_concurrencia_sesion_A.sql
  ```
  Salida obtenida:
  ```text
  BEGIN
  UPDATE 1
  ```

* **Ventana 2 (Sesión B):**
  ```cmd
  "C:\Program Files\PostgreSQL\18\bin\psql.exe" -U postgres -d bdventas -f PostgreSQL\06_laboratorio_4_5_concurrencia_sesion_B.sql
  ```
  Salida obtenida:
  ```text
  UPDATE 1

   pid  | state  | wait_event_type | wait_event | query
  ------+--------+-----------------+------------+------------------------------------------
   6108 | active |                 |            | SELECT pid, state, wait_event_type, ...
  (1 fila)

   pid_bloqueado | pid_bloqueador | consulta_bloqueada | consulta_bloqueadora
  ---------------+----------------+--------------------+----------------------
  (0 filas)
  ```

### 2.2. Análisis técnico del resultado en PostgreSQL

* Al ejecutarse la Sesión A mediante `psql -f` sin mantener la sesión abierta de forma interactiva, el proceso terminó y **PostgreSQL revirtió (rollback) automáticamente la transacción no confirmada** al cerrarse la conexión.
* Por esta razón, cuando la Sesión B ejecutó su `UPDATE`, la fila ya no estaba bloqueada: el `UPDATE 1` se completó de inmediato y la consulta a `pg_stat_activity` no reportó sesiones en espera (`wait_event_type` vacío y `0 filas` en bloqueos).
* **Nota de laboratorio:** Para observar la espera activa (`wait_event_type = 'Lock'`) en `pg_stat_activity`, la Sesión A debe permanecer conectada y abierta en modo interactivo (`psql` sin `-f` o con una pausa antes de cerrar la conexión) mientras la Sesión B intenta modificar la misma fila.

## 3. Resultados en MongoDB (`BDventas`)

### 3.1. Actualización atómica con `$inc` (`E4.5-B.PNG`)

**Comandos ejecutados en `mongosh BDventas`:**
```javascript
db.ventas.findOne({ idcliente: 101 })
db.ventas.updateOne({ idcliente: 101 }, { $inc: { importe: 50 } })
db.ventas.findOne({ idcliente: 101 })
```

**Resultados obtenidos:**

1. **Documento antes de `$inc`:**
   ```javascript
   {
     _id: ObjectId('6b2352e2bc0386c18a80460e'),
     idcliente: 101,
     fecha_venta: ISODate('2026-01-10T10:00:00.000Z'),
     estado: 'pagada',
     importe: 850,
     ciudad: 'Culiacán'
   }
   ```

2. **Respuesta de `updateOne` con `$inc`:**
   ```javascript
   {
     acknowledged: true,
     insertedId: null,
     matchedCount: 1,
     modifiedCount: 1,
     upsertedCount: 0
   }
   ```

**Interpretación:** La operación `updateOne` con el operador `$inc` modificó exactamente **1 documento** (`matchedCount: 1`, `modifiedCount: 1`) incrementando `importe` en `+50` (de `850` a `900`) de forma **atómica a nivel de documento**, sin necesidad de abrir una transacción multidocumento.

## 4. Comparativa PostgreSQL vs. MongoDB en concurrencia

| Criterio | PostgreSQL 18 | MongoDB 7 |
| :--- | :--- | :--- |
| **Mecanismo principal** | Transacciones ACID con MVCC y bloqueos a nivel de fila/tabla. | Atomicidad a nivel de documento (`$inc`, `$set`, etc.) y transacciones multidocumento opcionales. |
| **Diagnóstico de bloqueos** | Vistas del sistema como `pg_stat_activity` (`wait_event_type = 'Lock'`). | Comandos de diagnóstico como `currentOp`. |
| **Comportamiento observado** | Al cerrarse la Sesión A sin `COMMIT`, la transacción se revirtió automáticamente y la Sesión B no quedó bloqueada. | El operador `$inc` actualizó el campo `importe` de forma segura en una sola operación atómica (`modifiedCount: 1`). |

## 5. Conclusión

En PostgreSQL, el control transaccional garantiza que una transacción no confirmada (`BEGIN` sin `COMMIT`) se revierta automáticamente si la sesión se cierra, evitando bloqueos huérfanos en la base de datos. En MongoDB, los operadores atómicos como `$inc` permiten realizar actualizaciones concurrentes sobre un mismo documento de forma segura y eficiente sin la sobrecarga de una transacción multidocumento.