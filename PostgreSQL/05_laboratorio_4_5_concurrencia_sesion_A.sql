-- LABORATORIO 4.5 – SESIÓN A
-- Ejecutar en una primera ventana psql.
BEGIN;
UPDATE ventas
SET importe = importe + 1
WHERE id = (SELECT MIN(id) FROM ventas);

-- Deja esta transacción abierta temporalmente.
-- Mientras tanto, ejecuta el UPDATE de la misma fila en la sesión B.
-- Después vuelve aquí y ejecuta:
-- COMMIT;
-- Si deseas cancelar la prueba: ROLLBACK;
