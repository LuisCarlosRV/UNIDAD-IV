# Laboratorio 4.7 · Automatización segura (Respaldos y restauración de prueba)

## 1. Información general

| Elemento | Registro |
| :--- | :--- |
| **Motores y versiones** | PostgreSQL `18.6` (64-bit, Windows) y MongoDB `7.0.48` (`mongosh 2.14.3`) |
| **Fecha / equipo** | `17/12/2026` — Windows (`C:\Users\Luis\Documents\UNIDAD-IV`) |
| **Objetivo de la prueba** | Automatizar respaldos mediante scripts `.bat`, registrar metadatos (fecha, tamaño, ubicación y código de salida) y verificar la restauración en una base de datos de prueba. |
| **Scripts ejecutados** | `PostgreSQL\08_laboratorio_4_7_respaldo.bat`, `PostgreSQL\09_laboratorio_4_7_restaurar_prueba.bat`, `MongoDB\07_laboratorio_4_7_respaldo.bat`, `MongoDB\08_laboratorio_4_7_restaurar_prueba.bat` |
| **Evidencias** | `E4.7-A.PNG` (PostgreSQL) y `E4.7-B.PNG` (MongoDB) |

## 2. Respaldo y restauración en PostgreSQL (`E4.7-A.PNG`)

### 2.1. Comandos ejecutados

```cmd
PostgreSQL\08_laboratorio_4_7_respaldo.bat
PostgreSQL\09_laboratorio_4_7_restaurar_prueba.bat
```

### 2.2. Resultados del respaldo

| Métrica | Valor registrado |
| :--- | :--- |
| **Base respaldada** | `bdventas` |
| **Fecha y hora** | `17/12/2026 10:08 p. m.` |
| **Ubicación** | `C:\Users\Luis\Documents\UNIDAD-IV\backup\PostgreSQL\BDventas.dump` |
| **Tamaño del archivo** | **`651,122 bytes`** (~636 KB) |
| **Espacio libre en disco** | `56,497,557,504 bytes` (~52.6 GB) |
| **Estado** | Exitoso |

### 2.3. Resultados de la restauración de prueba

Se ejecutó `09_laboratorio_4_7_restaurar_prueba.bat`, creando/reemplazando la base de datos de prueba **`BDventas_restauracion`**. La consulta de verificación (`SELECT COUNT(*) FROM ventas;`) confirmó:

* **Registros restaurados en `ventas`:** **`50,000` filas** (100% íntegro respecto a la base original).

## 3. Respaldo y restauración en MongoDB (`E4.7-B.PNG`)

### 3.1. Comandos ejecutados

```cmd
MongoDB\07_laboratorio_4_7_respaldo.bat
MongoDB\08_laboratorio_4_7_restaurar_prueba.bat
```

### 3.2. Resultados del respaldo (`mongodump`)

* **Fecha y hora:** `2026-12-17T22:18:21-0700` (duración $< 1\text{ s}$: de `.083` a `.149`).
* **Ubicación real de los archivos:** `C:\Users\Luis\Documents\UNIDAD-IV\backup\MongoDB\BDventas\BDventas\`

| Colección | Documentos exportados |
| :--- | :--- |
| `BDventas.ventas` | **`20,003`** |
| `BDventas.ventas_modelo_desnormalizado` | `1` |
| `BDventas.ventas_modelo_referenciado` | `1` |
| **Total** | **`20,005`** |

### 3.3. Resultados de la restauración de prueba (`mongorestore`)

Al ejecutar `08_laboratorio_4_7_restaurar_prueba.bat`, `mongorestore` reportó:

```text
0 document(s) restored successfully. 0 document(s) failed to restore.
```

* **Diagnóstico:** Los archivos `.bson` y `.metadata.json` quedaron anidados un nivel más abajo (`...\backup\MongoDB\BDventas\BDventas\`). Al apuntar `mongorestore` a la carpeta padre, omitió los archivos (`skipping...`).
* **Corrección:** Apuntar `mongorestore` directamente a la subcarpeta de la base de datos:

```cmd
mongorestore --db BDventas_restauracion "C:\Users\Luis\Documents\UNIDAD-IV\backup\MongoDB\BDventas\BDventas"
```

## 4. Propuesta de alertas operativas automáticas

| Condición | Umbral | Severidad | Acción sugerida |
| :--- | :--- | :--- | :--- |
| **Fallo en respaldo** | Código de salida $\neq 0$ o archivo vacío | **Crítica** | Registrar error en log, notificar al DBA y reintentar fuera de horario pico. |
| **Espacio libre en disco bajo** | $< 15\%$ libre en la unidad `C:` | **Alta** | Rotar/depurar respaldos antiguos y ampliar almacenamiento. |
| **Restauración incompleta** | Documentos/filas restauradas $= 0$ | **Crítica** | Validar ruta del `.bson`/`.dump` antes de dar por válido el respaldo. |

## 5. Conclusión

En PostgreSQL el ciclo completo de respaldo (`BDventas.dump` de `651,122 bytes`) y restauración de prueba (`50,000` filas verificadas en `BDventas_restauracion`) funcionó correctamente. En MongoDB el respaldo exportó con éxito los `20,005` documentos en menos de 1 segundo, y la prueba de restauración permitió detectar y documentar un problema de ruta anidada en el script `.bat` que impidió cargar los archivos, demostrando la importancia de **probar siempre la restauración** de un respaldo.