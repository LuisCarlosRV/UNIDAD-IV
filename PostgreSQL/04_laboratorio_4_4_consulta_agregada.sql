-- LABORATORIO 4.4 – Consulta relacional equivalente
SELECT
    idcliente,
    SUM(importe) AS total_ventas,
    COUNT(*) AS operaciones
FROM ventas
WHERE estado = 'pagada'
GROUP BY idcliente
ORDER BY total_ventas DESC
LIMIT 10;
