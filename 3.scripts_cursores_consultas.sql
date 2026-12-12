
-- Requisito: RF-3.1, PA-3.1.1, PA-3.1.3
 -- Muestra el catálogo con nombre, descripción, precio, 
 -- imagen y nombre de la categoría de cada producto, 
 -- ordenado por categoría y luego por nombre.
 
 SELECT productos.nombre,
 productos.descripcion, 
 productos.precio,
 productos.imagen,
 categorias.nombre AS Categoria
 FROM productos
 JOIN categorias ON productos.categoria_id=categorias.id
 ORDER BY Categoria,productos.nombre;
 
 -- Requisito: RF-3.1, PA-3.1.2
 --  Igual que la anterior, 
-- pero solo los productos de una categoría concreta (por su id).
 SELECT productos.nombre,
 productos.descripcion, 
 productos.precio,
 productos.imagen,
 categorias.nombre  AS Categoria
 FROM productos 
 JOIN categorias ON productos.categoria_id=categorias.id
 WHERE productos.categoria_id=3  -- la categoria elegida
 ORDER BY categorias.nombre,productos.nombre;


   -- Requisito: RF-7.1, RI-7.1.1
--  Muestra los productos de una categoría 
-- y también los de sus subcategorías directas.

 SELECT productos.nombre,
 categorias.nombre  AS categoria
 FROM productos
 JOIN categorias ON productos.categoria_id=categorias.id
 WHERE productos.categoria_id=1 OR categorias.categoria_padre_id=1
 
 ORDER BY categorias.nombre,productos.nombre
 
 
-- Requisito: RF-1.4, PA-1.4.1
-- Lista todos los productos con su stock actual,
-- ordenados de menos a más stock.
 SELECT productos.nombre,productos.stock
 FROM productos
 ORDER BY productos.stock,productos.nombre;

 -- Requisito: RF-1.4
-- Muestra los productos cuyo stock sea menor que 5,
-- con su nombre y categoría. Después,
-- haz que el umbral sea fácil de cambiar (un número en una sola posición).
 SET @umbral=5;
 SELECT productos.nombre,
 productos.stock,
 categorias.nombre
 FROM productos
 JOIN categorias ON productos.categoria_id=categorias.id
 WHERE productos.stock < @umbral
 ORDER BY productos.stock, productos.nombre;

-- Requisito: RF-7.2
-- Para todas las categorías, 
-- muestra su nombre y cuántos productos tiene. 
-- Las que no tengan ninguno deben salir con 0.

SELECT categorias.nombre,COUNT(productos.id)numProductos
FROM categorias
LEFT JOIN productos ON productos.categoria_id=categorias.id
GROUP BY categorias.nombre
ORDER BY categorias.nombre;
 
 
 
 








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

-- Muestra el identificador y el nombre de todos los productos
-- que nunca han aparecido en una línea de pedido.

SELECT productos.id,productos.nombre FROM productos  LEFT JOIN linea_pedidos ON linea_pedidos.producto_id=productos.id WHERE linea_pedidos.producto_id IS NULL;

-- Muestra el identificador, el nombre del cliente y el número de pedidos
-- realizados por cada cliente.
-- Incluye también a los clientes sin pedidos, con 0.
SELECT clientes.id,clientes.nombre,COUNT(pedidos.id) AS Total_Pedidos FROM clientes LEFT JOIN direcciones ON direcciones.clienteId=clientes.id LEFT JOIN pedidos ON pedidos.direccion_id=direcciones.id GROUP BY (clientes.id);

-- Muestra el identificador, el nombre y el total de unidades
-- vendidas del producto más vendido.
-- considerando únicamente los pedidos pagados o enviados.

SELECT productos.id,productos.nombre,SUM(linea_pedidos.cantidad) AS  Total_Vendido FROM productos JOIN linea_pedidos ON linea_pedidos.producto_id=productos.id JOIN pedidos ON linea_pedidos.pedido_id=pedidos.id WHERE pedidos.fecha_cancelacion IS NULL GROUP BY (productos.id) ORDER BY (Total_Vendido) DESC  LIMIT 1;

-- Muestra el identificador, el nombre y el apellido
-- de los clientes que nunca han realizado ningún pedido.

SELECT clientes.id,clientes.nombre,clientes.apellido FROM clientes LEFT JOIN  direcciones ON direcciones.clienteId=clientes.id LEFT JOIN pedidos ON pedidos.direccion_id= direcciones.id WHERE pedidos.id IS NULL   GROUP BY (clientes.id);

-- Muestra el identificador, el nombre y el número de productos
-- de aquellas categorías que contienen más de 2 productos.
-- Ordenado  de mayor a menor el  número de productos.


SELECT categorias.id,categorias.nombre,COUNT(productos.id) AS t FROM productos LEFT JOIN categorias ON productos.categoria_id=categorias.id GROUP BY (categorias.id) HAVING t>2 ORDER BY (t) DESC;


-- Muestra el identificador, el nombre, el apellido y el importe
-- total gastado por el cliente que más dinero ha gastado,
-- considerando únicamente los pedidos pagados o enviados.
SELECT clientes.id,clientes.nombre,clientes.apellido,SUM(pedidos.precio_total) AS total FROM clientes JOIN direcciones ON direcciones.clienteId=clientes.id JOIN pedidos ON pedidos.direccion_id = direcciones.id WHERE  pedidos.estado_enum IN ('pagado', 'enviado') GROUP BY(clientes.id) ORDER BY (total) DESC  LIMIT 1;

-- Muestra el identificador, el nombre, el apellido y el importe
-- medio de los pedidos realizados por cada cliente,
-- considerando únicamente los pedidos pagados o enviados.
-- Ordenado  de mayor a menor el importe medio.

SELECT clientes.id,clientes.nombre,clientes.apellido, AVG(pedidos.precio_total) AS importe_medio FROM clientes JOIN direcciones ON direcciones.clienteId=clientes.id JOIN pedidos ON pedidos.direccion_id=direcciones.id WHERE pedidos.estado_enum IN ('pagado','enviado') GROUP BY (clientes.id) ORDER BY (importe_medio) DESC;


-- Muestra el identificador, el código y el número total
-- de pedidos gestionados por cada empleado.
-- Incluye también a los empleados que no hayan gestionado ningún pedido.
-- Ordenado  de mayor a menor  el número de pedidos.

SELECT empleados.id,empleados.codigo,COUNT(pedidos.id) AS t FROM empleados LEFT JOIN pedidos ON pedidos.empleado_id=empleados.id GROUP BY (empleados.id) ORDER BY (t) DESC;


-- Enunciado: Para cada cliente y mes, 
-- muestra lo gastado y cuánto le queda hasta 100 €,
 -- con una columna estado_limite:  
-- 'AL LIMITE' si le quedan menos de 10 y 'OK' en otro caso.

 SELECT 
       t.nombre,
       t.mes,
       t.gastado,
       t.queda,
       CASE
        WHEN t.queda<10 THEN 'Al limite'
        ELSE 'ok '
       END AS estado_limite
 
 FROM (
 SELECT clientes.nombre,
 DATE_FORMAT(pedidos.fecha_pago,"%Y-%m")AS mes,
 SUM(linea_pedidos.cantidad*linea_pedidos.precio_unitario)AS  Gastado,
 100 - SUM(linea_pedidos.cantidad*linea_pedidos.precio_unitario) AS queda
 FROM clientes
 JOIN direcciones ON direcciones.clienteId=clientes.id
 JOIN pedidos ON pedidos.direccion_id=direcciones.id
 JOIN linea_pedidos ON linea_pedidos.pedido_id=pedidos.id
 WHERE pedidos.estado_enum IN ('pagado','enviado')
 GROUP BY DATE_FORMAT(pedidos.fecha_pago,"%Y-%m"),clientes.nombre
 ) AS t
ORDER BY  t.nombre,t.mes;
 
