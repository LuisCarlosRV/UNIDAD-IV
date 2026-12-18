-- LABORATORIO 4.5 – SESIÓN B
-- Ejecutar en una segunda ventana psql mientras la sesión A sigue abierta.
-- La modificación de la misma fila esperará hasta que A confirme o revierta.
UPDATE ventas
SET importe = importe + 1
WHERE id = (SELECT MIN(id) FROM ventas);

-- Para observar sesiones/bloqueos desde una tercera ventana:
SELECT pid, state, wait_event_type, wait_event, query
FROM pg_stat_activity
WHERE datname = current_database();

SELECT
  blocked.pid AS pid_bloqueado,
  blocking.pid AS pid_bloqueador,
  blocked.query AS consulta_bloqueada,
  blocking.query AS consulta_bloqueadora
FROM pg_stat_activity blocked
JOIN pg_stat_activity blocking
  ON blocking.pid = ANY(pg_blocking_pids(blocked.pid));
