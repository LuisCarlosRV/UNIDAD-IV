-- LABORATORIO 4.2 – PostgreSQL 18
-- Ejecutar conectado a BDventas.
-- 1) Cargar 10,000 ventas adicionales con datos reproducibles.
INSERT INTO ventas (idcliente, fecha_venta, estado, importe, ciudad)
SELECT
    100 + (g % 900),
    TIMESTAMP '2026-01-01 00:00:00' + (g % 365) * INTERVAL '1 day',
    CASE WHEN g % 3 = 0 THEN 'pendiente' ELSE 'pagada' END,
    (100 + (g % 50000) / 100.0)::numeric(12,2),
    CASE WHEN g % 2 = 0 THEN 'Culiacán' ELSE 'Mazatlán' END
FROM generate_series(1, 10000) AS g;

-- 2) Confirmar volumen.
SELECT COUNT(*) AS total_ventas FROM ventas;

-- 3) Consulta de referencia sin índice específico (si ya existen índices,
-- revisa el plan real; no elimines índices previos sin autorización).
EXPLAIN (ANALYZE, BUFFERS)
SELECT * FROM ventas
WHERE fecha_venta >= TIMESTAMP '2026-01-10 00:00:00'
  AND fecha_venta <  TIMESTAMP '2026-01-11 00:00:00';

-- 4) Reescritura: rango de fechas y proyección limitada.
EXPLAIN (ANALYZE, BUFFERS)
SELECT id, idcliente, importe
FROM ventas
WHERE fecha_venta >= TIMESTAMP '2026-01-10 00:00:00'
  AND fecha_venta <  TIMESTAMP '2026-01-11 00:00:00';

-- 5) Actualizar estadísticas y volver a medir.
ANALYZE ventas;
SELECT relname, n_live_tup, last_analyze, last_autoanalyze
FROM pg_stat_user_tables
WHERE relname = 'ventas';

EXPLAIN (ANALYZE, BUFFERS)
SELECT id, idcliente, importe
FROM ventas
WHERE fecha_venta >= TIMESTAMP '2026-01-10 00:00:00'
  AND fecha_venta <  TIMESTAMP '2026-01-11 00:00:00';
