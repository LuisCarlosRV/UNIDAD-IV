-- LABORATORIO 4.3 – PostgreSQL 18
-- Antes de crear índices, mide las búsquedas.
EXPLAIN (ANALYZE, BUFFERS)
SELECT * FROM ventas WHERE idcliente = 101;

EXPLAIN (ANALYZE, BUFFERS)
SELECT id, fecha_venta, importe
FROM ventas
WHERE estado = 'pagada'
  AND fecha_venta >= TIMESTAMP '2026-01-01 00:00:00'
ORDER BY fecha_venta DESC
LIMIT 100;

-- Crear índice simple y compuesto.
CREATE INDEX IF NOT EXISTS idx_ventas_cliente
ON ventas (idcliente);

CREATE INDEX IF NOT EXISTS idx_ventas_estado_fecha
ON ventas (estado, fecha_venta DESC);

-- Repetir las consultas y comparar planes/tiempos.
ANALYZE ventas;

EXPLAIN (ANALYZE, BUFFERS)
SELECT * FROM ventas WHERE idcliente = 101;

EXPLAIN (ANALYZE, BUFFERS)
SELECT id, fecha_venta, importe
FROM ventas
WHERE estado = 'pagada'
  AND fecha_venta >= TIMESTAMP '2026-01-01 00:00:00'
ORDER BY fecha_venta DESC
LIMIT 100;

-- Inventario de índices y tamaño.
SELECT indexname, indexdef
FROM pg_indexes
WHERE tablename = 'ventas';

SELECT
  pg_size_pretty(pg_relation_size('ventas')) AS tamano_tabla,
  pg_size_pretty(pg_indexes_size('ventas')) AS tamano_indices;

-- Prueba de escritura simple: registra el tiempo mostrado por psql
-- al ejecutar varias inserciones de prueba.
\timing on
INSERT INTO ventas (idcliente, fecha_venta, estado, importe, ciudad)
SELECT 7000 + g, TIMESTAMP '2026-12-01 10:00:00',
       'pagada', 150.00, 'Culiacán'
FROM generate_series(1, 100) AS g;
\timing off

-- Índices únicos: ejemplo condicionado. No ejecutar sobre ventas.
-- Solo se puede crear si existe una tabla clientes con correos únicos.
-- CREATE UNIQUE INDEX ux_clientes_correo ON clientes(correo);
