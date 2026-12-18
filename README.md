# Unidad IV · Desempeño, Optimización y Monitoreo de Bases de Datos

**Motores evaluados:** PostgreSQL `18.6` (64-bit, Windows) y MongoDB `7.0.48` (`mongosh 2.14.3`)  
**Bases de datos de práctica:** `bdventas` (PostgreSQL) · `BDventas` (MongoDB)  
**Entorno:** Windows (`C:\Users\Luis\Documents\UNIDAD-IV`)  
**Fecha de ejecución:** Diciembre 2026  

---

## 1. Descripción del proyecto integrador

Este repositorio documenta las prácticas de la **Unidad IV: Desempeño, optimización y monitoreo de bases de datos**, aplicadas al escenario didáctico **DBA de una tienda** (tabla/colección `ventas`). Cada laboratorio incluye scripts reproducibles, capturas de evidencia y un reporte técnico en Markdown con métricas reales, planes de ejecución, comparativas entre ambos motores y conclusiones.

---

## 2. Estructura del repositorio

```text
UNIDAD-IV/
├── README.md                          # Portada, índice y resumen ejecutivo
├── PostgreSQL/                        # Scripts SQL y automatización (.bat)
│   ├── 02_laboratorio_4_2_optimizacion.sql
│   ├── 03_laboratorio_4_3_indices.sql
│   ├── 04_laboratorio_4_4_consulta_agregada.sql
│   ├── 05_laboratorio_4_5_concurrencia_sesion_A.sql
│   ├── 06_laboratorio_4_5_concurrencia_sesion_B.sql
│   ├── 07_laboratorio_4_6_monitoreo.sql
│   ├── 08_laboratorio_4_7_respaldo.bat
│   └── 09_laboratorio_4_7_restaurar_prueba.bat
├── MongoDB/                           # Scripts JS y automatización (.bat)
│   ├── 01_preparacion.js
│   ├── 02_laboratorio_4_2_optimizacion.js
│   ├── 03_laboratorio_4_3_indices.js
│   ├── 04_laboratorio_4_4_agregaciones.js
│   ├── 05_laboratorio_4_5_atomicidad.js
│   ├── 06_laboratorio_4_6_monitoreo.js
│   ├── 07_laboratorio_4_7_respaldo.bat
│   └── 08_laboratorio_4_7_restaurar_prueba.bat
├── backup/                            # Respaldos generados en el Lab 4.7
│   ├── PostgreSQL/BDventas.dump
│   └── MongoDB/BDventas/BDventas/
└── evidencias/                        # Reportes Markdown y capturas por laboratorio
    ├── laboratorio-4.1/
    ├── laboratorio-4.2/
    ├── laboratorio-4.3/
    ├── laboratorio-4.4/
    ├── laboratorio-4.5/
    ├── laboratorio-4.6/
    └── laboratorio-4.7/
```

---

## 3. Índice de laboratorios y evidencias

| Laboratorio | Tema principal | Reporte Markdown | Scripts asociados | Evidencias |
| :--- | :--- | :--- | :--- | :--- |
| **Lab 4.1** | Diagnóstico inicial | [`evidencias/laboratorio-4.1/comparacion-inicial.md`](evidencias/laboratorio-4.1/comparacion-inicial.md) | `MongoDB/01_preparacion.js` | `Evidencia 4.1-A.PNG` – `4.1-D.PNG` |
| **Lab 4.2** | Optimización comparativa | [`evidencias/laboratorio-4.2/registro-laboratorio-4.2.md`](evidencias/laboratorio-4.2/registro-laboratorio-4.2.md) | `PostgreSQL/02_...sql`, `MongoDB/02_...js` | `E4.2-A.PNG` – `E4.2-E.PNG` |
| **Lab 4.3** | Diseño y evaluación de índices | [`evidencias/laboratorio-4.3/registro_laboratorio_4_3.md`](evidencias/laboratorio-4.3/registro_laboratorio_4_3.md) | `PostgreSQL/03_...sql`, `MongoDB/03_...js` | `E4.3-A.PNG` – `E4.3-J.PNG` |
| **Lab 4.4** | Diseño documental y agregaciones | [`evidencias/laboratorio-4.4/registro_laboratorio_4_4.md`](evidencias/laboratorio-4.4/registro_laboratorio_4_4.md) | `PostgreSQL/04_...sql`, `MongoDB/04_...js` | `E4.4-A.PNG` – `E4.4-C.PNG` |
| **Lab 4.5** | Transacciones y concurrencia | [`evidencias/laboratorio-4.5/registro_laboratorio_4_5.md`](evidencias/laboratorio-4.5/registro_laboratorio_4_5.md) | `PostgreSQL/05_...sql`, `06_...sql`, `MongoDB/05_...js` | `E4.5-A.PNG`, `E4.5-B.PNG` |
| **Lab 4.6** | Tablero, monitoreo y diagnóstico | [`evidencias/laboratorio-4.6/registro_laboratorio_4_6.md`](evidencias/laboratorio-4.6/registro_laboratorio_4_6.md) | `PostgreSQL/07_...sql`, `MongoDB/06_...js` | `E4.6-A.PNG`, `E4.6-B.PNG` |
| **Lab 4.7** | Automatización segura (respaldos) | [`evidencias/laboratorio-4.7/registro_laboratorio_4_7.md`](evidencias/laboratorio-4.7/registro_laboratorio_4_7.md) | `PostgreSQL/08_...bat`, `09_...bat`, `MongoDB/07_...bat`, `08_...bat` | `E4.7-A.PNG`, `E4.7-B.PNG` |

---

## 4. Resumen ejecutivo de resultados clave

* **Optimización con índices (Lab 4.3):**
  * **PostgreSQL:** la búsqueda por cliente (`idcliente = 101`) bajó de `3.525 ms` a `0.085 ms` (**41.5× más rápida**); la búsqueda por `estado` y `fecha_venta` bajó de `4.370 ms` a `0.068 ms` (**64.3× más rápida**) eliminando el `Sort` en memoria. Costo de índices: `1896 kB` (`56.3 %` del tamaño de la tabla `3368 kB`).
  * **MongoDB:** ambas consultas pasaron a `IXSCAN` con ratio de eficiencia **1:1** (`totalKeysExamined == totalDocsExamined == nReturned`), logrando `0 ms` para la consulta por cliente (26 documentos) y `39 ms` para la consulta por estado y fecha (13,336 documentos).
* **Diseño documental y agregaciones (Lab 4.4):**
  * El índice compuesto `idx_ventas_estado_fecha ({ estado: 1, fecha_venta: -1 })` resolvió consultas filtradas y ordenadas con `LIMIT 10` en `0 ms` (`IXSCAN → FETCH → LIMIT`) sin etapa `SORT` en memoria.
  * Se propuso un **enfoque híbrido** (colección maestra de clientes normalizada + snapshot de datos históricos en `ventas`).
* **Concurrencia y atomicidad (Lab 4.5):**
  * **PostgreSQL:** comprobó la reversión automática (`ROLLBACK`) de transacciones no confirmadas al cerrarse una sesión.
  * **MongoDB:** demostró la actualización atómica a nivel de documento mediante `$inc` (`matchedCount: 1`, `modifiedCount: 1`).
* **Monitoreo y diagnóstico (Lab 4.6):**
  * **PostgreSQL:** BD de `13 MB`, tabla `ventas` de `5304 kB` (`50,000` tuplas vivas, `2` muertas), `Index Only Scan` con `Heap Fetches: 0` en `0.041 ms`.
  * **MongoDB:** `10` conexiones actuales (`208,745` disponibles, `0` rechazadas) y `20,402` inserciones acumuladas.
  * Se definió un tablero de **6 indicadores** y **3 alertas operativas** con umbrales, severidad y acción sugerida.
* **Respaldos y restauración de prueba (Lab 4.7):**
  * **PostgreSQL:** respaldo `BDventas.dump` de `651,122 bytes` restaurado y verificado al 100 % (`50,000` filas en `BDventas_restauracion`).
  * **MongoDB:** `mongodump` exportó `20,005` documentos en `< 1 s`; la prueba de restauración detectó una ruta de carpeta anidada en el script `.bat`, documentando su causa y comando de corrección.

---

## 5. Conclusión general

La comparación práctica entre PostgreSQL y MongoDB demostró que, aunque ambos motores difieren en su modelo de datos y mecanismos internos de concurrencia y almacenamiento, los principios de administración de bases de datos son convergentes: medir antes de optimizar, diseñar índices alineados con los patrones reales de consulta, mantener transacciones cortas o atómicas, monitorear continuamente la salud del sistema y **validar siempre la restauración de cada respaldo**.