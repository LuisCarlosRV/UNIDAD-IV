-- LABORATORIO 4.6 – Monitoreo PostgreSQL
-- Disponibilidad / versión
SELECT version();

-- Sesiones y esperas
SELECT pid, usename, state, wait_event_type, wait_event,
       now() - query_start AS duracion, query
FROM pg_stat_activity
WHERE datname = current_database()
ORDER BY query_start NULLS LAST;

-- Estadísticas de la base
SELECT datname, xact_commit, xact_rollback,
       tup_inserted, tup_updated, tup_deleted
FROM pg_stat_database
WHERE datname = current_database();

-- Tamaño de base, tabla e índices
SELECT pg_size_pretty(pg_database_size(current_database())) AS tamano_base;
SELECT pg_size_pretty(pg_total_relation_size('ventas')) AS tamano_total_ventas;

-- Estadísticas de tabla
SELECT relname, n_live_tup, n_dead_tup,
       last_analyze, last_autoanalyze
FROM pg_stat_user_tables
WHERE relname = 'ventas';

-- Consulta controlada para revisar su duración.
EXPLAIN (ANALYZE, BUFFERS)
SELECT COUNT(*)
FROM ventas
WHERE estado = 'pagada';
