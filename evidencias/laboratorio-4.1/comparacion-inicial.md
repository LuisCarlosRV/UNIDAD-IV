# Laboratorio 4.1 – Diagnóstico inicial

## 1. Objetivo

Realizar un diagnóstico inicial del rendimiento de PostgreSQL 18 y MongoDB 7 mediante consultas de búsqueda, planes de ejecución y estadísticas. Se busca identificar el comportamiento de ambos gestores, analizar los registros examinados y establecer posibles cuellos de botella.

## 2. Entorno de trabajo

| Característica | PostgreSQL | MongoDB |
|---|---|---|
| Versión | 18 | 7 |
| Base de datos | BDventas | BDventas |
| Tabla/Colección | ventas | ventas |
| Campo de búsqueda | idcliente | idcliente |
| Cliente consultado | 101 | 101 |

## 3. Diagnóstico de PostgreSQL 18

### 3.1. Consulta ejecutada

```sql
EXPLAIN (ANALYZE, BUFFERS)
SELECT *
FROM ventas
WHERE idcliente = 101;
```

### 3.2. Resultados obtenidos

La consulta presentó los siguientes resultados:

| Métrica | Resultado |
|---|---:|
| Tipo de escaneo | Seq Scan |
| Filas devueltas | 24 |
| Filas descartadas | 49,976 |
| Filas examinadas en total | 50,000 |
| Tiempo de planificación | 1.622 ms |
| Tiempo de ejecución | 3.437 ms |
| Buffers compartidos utilizados | 421 |
| Buffers de planificación | 75 |

### 3.3. Interpretación

El plan de ejecución muestra que PostgreSQL utilizó un escaneo secuencial (`Seq Scan`) para buscar las ventas correspondientes al cliente 101.

Se examinaron 50,000 registros, de los cuales solamente 24 cumplieron con la condición establecida. Los otros 49,976 registros fueron descartados.

El tiempo de ejecución fue de 3.437 milisegundos, mientras que el tiempo de planificación fue de 1.622 milisegundos.

Esto indica que la consulta pudo ejecutarse correctamente, pero el motor tuvo que revisar una cantidad considerable de registros para encontrar los resultados solicitados.

La ausencia de un índice específico para el campo `idcliente` explica que el optimizador haya seleccionado un escaneo secuencial en esta prueba.

## 4. Diagnóstico de MongoDB 7

### 4.1. Consulta ejecutada

```javascript
db.ventas.find({
    idcliente: 101
}).explain("executionStats");
```

### 4.2. Resultados obtenidos

| Métrica | Resultado |
|---|---:|
| Tipo de escaneo | COLLSCAN |
| Documentos examinados | 3 |
| Documentos devueltos | 2 |
| Claves de índices examinadas | 0 |
| Tiempo de ejecución | 1 ms |
| Ejecución exitosa | true |
| Etapa de ejecución | COLLSCAN |

### 4.3. Interpretación

El plan de ejecución de MongoDB muestra que se utilizó la etapa `COLLSCAN`, que representa un escaneo completo de la colección.

Se examinaron tres documentos y se encontraron dos que cumplían con la condición `idcliente: 101`.

El tiempo de ejecución registrado fue de 1 milisegundo y no se examinaron claves de índices, debido a que la búsqueda se realizó directamente sobre los documentos de la colección.

El resultado demuestra que la consulta funcionó correctamente, aunque MongoDB tuvo que revisar todos los documentos disponibles para encontrar las coincidencias.

## 5. Comparación de resultados

| Métrica | PostgreSQL 18 | MongoDB 7 |
|---|---:|---:|
| Tipo de escaneo | Seq Scan | COLLSCAN |
| Registros/documentos examinados | 50,000 | 3 |
| Resultados encontrados | 24 | 2 |
| Tiempo de ejecución | 3.437 ms | 1 ms |
| Índice utilizado | No | No |
| Ejecución correcta | Sí | Sí |

**Nota:** Los volúmenes de información son diferentes en ambas bases de datos. PostgreSQL examinó 50,000 filas, mientras que MongoDB examinó solamente 3 documentos. Por esta razón, los tiempos de ejecución no representan una comparación directa del rendimiento de ambos gestores.

## 6. Hipótesis de cuellos de botella

### Hipótesis 1. Ausencia de índices específicos

La falta de índices sobre el campo `idcliente` provoca que ambos gestores realicen búsquedas mediante escaneos completos.

En PostgreSQL se observa un `Seq Scan`, mientras que en MongoDB aparece `COLLSCAN`. Esto puede representar un problema cuando aumenta el volumen de información, debido a que se necesita examinar una mayor cantidad de registros.

### Hipótesis 2. Crecimiento del volumen de información

El incremento de registros y usuarios conectados puede aumentar el consumo de CPU, memoria y almacenamiento.

En PostgreSQL se observa que se descartaron 49,976 filas durante la búsqueda, lo que demuestra que una parte considerable de la información no correspondía al cliente solicitado.

Será necesario realizar pruebas con diferentes volúmenes de información y comparar los resultados después de aplicar técnicas de optimización.

## 7. Evidencias

Se realizaron las siguientes capturas:

- **Evidencia 4.1-A:** Plan de ejecución de PostgreSQL mediante `EXPLAIN (ANALYZE, BUFFERS)`.
- **Evidencia 4.1-C:** Plan de ejecución de MongoDB mediante `explain("executionStats")`.

## 8. Conclusión

Durante el laboratorio se realizó un diagnóstico inicial de PostgreSQL 18 y MongoDB 7 utilizando consultas de búsqueda sobre el campo `idcliente`.

En PostgreSQL se identificó un escaneo secuencial que examinó 50,000 filas y devolvió 24 resultados, con un tiempo de ejecución de 3.437 milisegundos. Por otra parte, MongoDB utilizó un escaneo completo de la colección, examinó tres documentos y devolvió dos resultados, con un tiempo de ejecución de 1 milisegundo.

Los resultados permitieron identificar la ausencia de índices específicos como una posible área de mejora en ambos gestores. También se estableció la importancia de analizar los planes de ejecución y las estadísticas antes de realizar modificaciones.

Este diagnóstico servirá como referencia para los siguientes laboratorios, donde se aplicarán técnicas de optimización y creación de índices para evaluar los cambios en el rendimiento de las bases de datos.