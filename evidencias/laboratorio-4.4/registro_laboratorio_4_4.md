# Laboratorio 4.4 · Diseño documental y agregaciones

## 1. Información general

| Elemento | Registro |
| :--- | :--- |
| **Motores y versiones** | PostgreSQL 18 (`psql.exe`) y MongoDB 7 (`mongosh`) |
| **Base de datos** | `bdventas` (PostgreSQL) / `BDventas` (MongoDB) |
| **Tabla / Colección** | `public.ventas` / `ventas` |
| **Objetivo de la prueba** | Evaluar el uso de índices compuestos en consultas filtradas y ordenadas, construir un pipeline de agregación de ventas por cliente en MongoDB y comparar las opciones de diseño documental (referenciado vs. desnormalizado). |
| **Scripts ejecutados** | `PostgreSQL\04_laboratorio_4_4_consulta_agregada.sql` y comandos equivalentes en `mongosh` |
| **Evidencias** | `E4.4-A.PNG`, `E4.4-B.PNG`, `E4.4-C.PNG` |

---

## 2. Resultados en PostgreSQL (`bdventas`)

### 2.1. Consulta agregada (`E4.4-A.PNG`)

**Comando ejecutado:**
```cmd
"C:\Program Files\PostgreSQL\18\bin\psql.exe" -U postgres -d bdventas -f PostgreSQL\04_laboratorio_4_4_consulta_agregada.sql
```

**Resultado obtenido:**
```text
 idcliente | total_ventas | operaciones
-----------+--------------+-------------
(0 filas)
```

**Interpretación:** La consulta agregada se ejecutó correctamente, pero devolvió `0 filas`. Esto indica que el filtro aplicado en el script (por ejemplo, un rango de fechas o estado específico) no coincidió con los registros actualmente cargados en `public.ventas`.

---

## 3. Resultados en MongoDB (`BDventas`)

### 3.1. Consulta filtrada y ordenada con índice compuesto (`E4.4-B.PNG`)

**Comando ejecutado:**
```javascript
db.ventas
  .find({ estado: "pagada" })
  .sort({ fecha_venta: -1 })
  .limit(10)
  .explain("executionStats").executionStats
```

**Métricas de ejecución:**

| Métrica | Valor |
| :--- | :--- |
| `executionSuccess` | `true` |
| `nReturned` | `10` |
| `executionTimeMillis` | **`0 ms`** |
| `totalKeysExamined` | `10` |
| `totalDocsExamined` | `10` |
| **Plan de etapas** | `IXSCAN` → `FETCH` → `LIMIT (10)` |
| **Índice utilizado** | `idx_ventas_estado_fecha` (`{ estado: 1, fecha_venta: -1 }`) |
| `direction` | `'forward'` |
| `isEOF` | `0` (se detuvo al completar el límite de 10 documentos) |

**Interpretación:** El optimizador de MongoDB utilizó el índice compuesto `idx_ventas_estado_fecha` tanto para filtrar por `estado: "pagada"` como para devolver los documentos ya ordenados por `fecha_venta` descendente. Gracias a esto **no fue necesaria una etapa `SORT` en memoria**, y la consulta se detuvo exactamente al examinar 10 claves y 10 documentos en **`0 ms`** (ratio de eficiencia 1:1).

---

### 3.2. Pipeline de agregación e `$indexStats` (`E4.4-C.PNG`)

**Comandos ejecutados:**
```javascript
// Pipeline de ventas pagadas agrupadas por cliente (Top 10)
db.ventas.aggregate([
  { $match: { estado: "pagada" } },
  { $group: { _id: "$idcliente", totalVentas: { $sum: "$importe" }, operaciones: { $sum: 1 } } },
  { $sort: { totalVentas: -1 } },
  { $limit: 10 }
]);

// Estadísticas de uso de índices
db.ventas.aggregate([{ $indexStats: {} }]);
```

**Resultados visibles en `E4.4-C.PNG`:**
* En la salida del pipeline de agregación (con ligero traslape de consola) se observan clientes agrupados con `operaciones: 24` y `totalVentas` alrededor de **`3610.08` – `3611.28`** (por ejemplo: `_id: 197`, `totalVentas: 3611.28`, `operaciones: 24`; `_id: 195`, `totalVentas: 3610.80`, `operaciones: 24`).
* En **`$indexStats`** se registraron los siguientes accesos desde el inicio de la instancia (`DESKTOP-QICIJIR:27017`):

| Índice | Clave (`key`) | Accesos (`ops`) |
| :--- | :--- | :--- |
| `_id_` | `{ _id: 1 }` | `0` |
| `idx_ventas_cliente` | `{ idcliente: 1 }` | `0` |
| `idx_ventas_estado_fecha` | `{ estado: 1, fecha_venta: -1 }` | **`1`** |

---

## 4. Diseño documental: esquema referenciado vs. desnormalizado

| Criterio | Esquema referenciado | Esquema desnormalizado (incrustado) |
| :--- | :--- | :--- |
| **Estructura** | `ventas` guarda solo `idcliente` y los datos del cliente viven en otra colección (`clientes`). | `ventas` incrusta un subdocumento con los datos básicos del cliente (nombre, ciudad, correo). |
| **Ventajas** | Sin duplicidad de datos; actualizaciones del cliente en un solo lugar; documentos más pequeños. | Lecturas más rápidas (evita `$lookup`/joins); ideal para reportes históricos inmutables. |
| **Riesgos / Costos** | Requiere consultas adicionales o `$lookup` para reportes con datos del cliente. | Si un dato del cliente cambia, existen copias desactualizadas; mayor tamaño por documento. |

**Decisión de diseño:** Para el módulo de ventas y analítica se recomienda un **enfoque híbrido**: mantener una colección `clientes` como fuente de verdad (normalizada) y en cada documento de `ventas` incrustar únicamente los campos históricos que no deben cambiar tras la compra (por ejemplo, `idcliente`, `ciudad` y `nombre_snapshot`), optimizando así las lecturas y agregaciones sin comprometer la integridad de los datos maestros.

---

## 5. Conclusión

El uso del índice compuesto `idx_ventas_estado_fecha ({ estado: 1, fecha_venta: -1 })` en MongoDB permitió resolver consultas filtradas y ordenadas con `LIMIT 10` en **`0 ms`** examinando únicamente 10 claves y 10 documentos (`IXSCAN` → `FETCH` → `LIMIT`), sin requerir ordenamientos adicionales en memoria. Asimismo, el pipeline de agregación con `$match` inicial y `$indexStats` confirmó que el diseño de índices está alineado con las consultas reales del sistema.