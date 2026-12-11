-- Para cada cliente, muestra su nombre y el importe total gastado
--  en pedidos no cancelados. 
-- Incluye también a los clientes sin pedidos, con 0.

SELECT c.nombre, c.apellido, COALESCE (SUM(lp.precio_unitario * lp.cantidad), 0) AS importe_total_gastado
FROM clientes c
left JOIN direcciones d ON d.clienteId = c.id
left JOIN pedidos p ON p.direccion_id = d.id 
AND ( p.estado_enum IS NULL OR  p.estado_enum <> "cancelado") 
LEFT JOIN linea_pedidos lp ON lp.pedido_id = p.id

GROUP BY d.clienteId, c.nombre, c.apellido
;

-- Muestra nombre y precio de todos los productos con precio superior a 20 €, 
-- ordenados de más caro a más barato.
SELECT productos.nombre, productos.precio
FROM productos 
WHERE productos.precio > 20
ORDER BY productos.precio DESC;

