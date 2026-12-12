


-- Requisito: RF-1.1
-- alta_producto que dé de alta un producto nuevo en el catálogo. 
-- Recibe como parámetros el nombre, la descripción, el precio, el stock inicial y la categoría. La foto puede ser opcional.

DELIMITER //
CREATE OR REPLACE PROCEDURE alta_producto(
IN p_nombre VARCHAR(255),
IN p_descripcion TEXT ,
IN p_precio DECIMAL(10,2),
IN p_stock INT ,
IN p_categoria INT ,
IN p_imagen VARCHAR(255) )
BEGIN 
DECLARE EXIT HANDLER FOR SQLEXCEPTION
 BEGIN 
   ROLLBACK;
   RESIGNAL;
 END;
 START TRANSACTION;
IF p_precio<=0 THEN 
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT ='El precio no puede ser negativo';
END IF ;
IF p_nombre IS NULL OR TRIM(p_nombre) = '' THEN
  SIGNAL SQLSTATE '45000'
  SET MESSAGE_TEXT = 'El nombre es obligatorio';
END IF;

IF p_precio IS NULL OR p_precio <= 0 THEN
   SIGNAL SQLSTATE '45000'
   SET MESSAGE_TEXT = 'El precio debe ser mayor que 0';
 END IF;

IF p_stock IS NULL OR p_stock < 0 THEN
    SIGNAL SQLSTATE '45000'
    SET MESSAGE_TEXT = 'El stock no puede ser nulo ni negativo';
END IF;
IF NOT EXISTS (SELECT 1 FROM categorias WHERE p_categoria=categorias.id)
  THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT ='La categoria no existe ';
END IF; 

INSERT INTO productos(nombre,descripcion,precio,stock,categoriaId,imagen)VALUES 
(p_nombre,p_descripcion,p_precio,p_stock,p_categoria,p_imagen);
COMMIT;
END//
DELIMITER ;


-- Requisito: RF-1.2
-- que reciba el identificador de un producto y un nuevo precio, y actualice el precio de ese producto.
DELIMITER //
CREATE OR REPLACE PROCEDURE modificar_precio(
IN p_productoId INT ,
IN p_precioNuevo DECIMAL(10,2)
)
BEGIN 
DECLARE EXIT HANDLER FOR SQLEXCEPTION
 BEGIN 
   ROLLBACK;
   RESIGNAL;
 END;
 START TRANSACTION;
IF p_precioNuevo<=0 OR p_precioNuevo IS  NULL  THEN
SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='El precio debe ser mayor que 0';
END IF;

IF NOT EXISTS (SELECT 1 FROM productos WHERE productos.id=p_productoId)
THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='El producto no existe ';
END IF ;

UPDATE productos
SET  precio=p_precioNuevo
WHERE id=p_productoId;

COMMIT;
END//
DELIMITER ;


--Requisito: RF-2.3
--cancelar_pedido que reciba el identificador de un pedido y lo pase a estado Cancelado.

DELIMITER //
CREATE OR REPLACE PROCEDURE cancelar_pedido(
IN p_pedidoId INT 
)
BEGIN 
DECLARE v_estado VARCHAR(20);
DECLARE EXIT HANDLER FOR SQLEXCEPTION
 BEGIN 
   ROLLBACK;
   RESIGNAL;
 END;
 START TRANSACTION;
SELECT estado_enum INTO v_estado
FROM  pedidos
WHERE id=p_pedidoId FOR UPDATE ;

IF NOT EXISTS (SELECT 1 FROM pedidos WHERE pedidos.id=p_pedidoId) THEN
SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='el pedido no existe ';
END IF ;
IF v_estado  IN ('enviado','cancelado')
THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='ya no se puede cancelar el pedido';
END IF ;
 -- PA-2.3.4: si ya estaba pagado, el stock ya se había descontado: se repone
    IF v_estado = 'pagado' THEN
        UPDATE productos p
        JOIN lineas_pedido l ON l.producto_id = p.id
        SET p.stock = p.stock + l.cantidad
        WHERE l.pedido_id = p_pedidoId;
    END IF;

UPDATE pedidos
SET fecha_cancelacio=NOW()
WHERE id=p_pedidoId;

COMMIT;
END//
DELIMITER ;

-- Requisito: RF-1.2, PA-1.2.2, PA-1.1.4
DELIMITER //
DROP PROCEDURE IF EXISTS modificar_stock//
CREATE PROCEDURE modificar_stock(
    IN p_productoId INT,
    IN p_nuevoStock INT
)
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    IF p_nuevoStock IS NULL OR p_nuevoStock < 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'El stock no puede ser nulo ni negativo';
    END IF;

    IF NOT EXISTS (SELECT 1 FROM productos WHERE id = p_productoId) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'El producto no existe';
    END IF;

    UPDATE productos
    SET stock = p_nuevoStock
    WHERE id = p_productoId;

    COMMIT;
END//
DELIMITER ;


-- Requisito: RF-2.2, PA-2.2.1 a PA-2.2.5
DELIMITER //

CREATE PROCEDURE enviar_pedido(
    IN p_pedidoId     INT,
    IN p_nuevo_estado VARCHAR(20)
)
BEGIN
    DECLARE v_estado VARCHAR(20);

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

   
   IF NOT EXISTS (SELECT 1 FROM pedidos WHERE id = p_pedidoId) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El pedido no existe';
    END IF;

    SELECT estado_enum INTO v_estado
    FROM pedidos WHERE id = p_pedidoId FOR UPDATE;

    IF v_estado IS NULL OR v_estado <> 'pagado' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Solo se puede enviar un pedido pagado';
    END IF;

    UPDATE pedidos SET fecha_envio = NOW() WHERE id = p_pedidoId;


    COMMIT;
END//
DELIMITER ;

-- Requisito: RF-1.3, PA-1.3.1, PA-1.3.2
-- Borrado logico: el producto deja de verse en el catalogo,
-- pero las lineas de pedidos antiguos conservan sus datos.
ALTER TABLE productos ADD COLUMN activo BOOLEAN NOT NULL DEFAULT TRUE;
DELIMITER //
DROP PROCEDURE IF EXISTS eliminar_producto//
CREATE PROCEDURE eliminar_producto(
    IN p_productoId INT
)
BEGIN
    DECLARE v_activo BOOLEAN;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    IF NOT EXISTS (SELECT 1 FROM productos WHERE id = p_productoId) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'El producto no existe';
    END IF;

    SELECT activo INTO v_activo
    FROM productos
    WHERE id = p_productoId
    FOR UPDATE;

    IF v_activo = FALSE THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'El producto ya estaba eliminado';
    END IF;

    UPDATE productos
    SET activo = FALSE
    WHERE id = p_productoId;

    COMMIT;
END//
DELIMITER ;


-- Requisito: RF-7.1, PA-7.1.1, PA-7.1.2, PA-7.1.3
DELIMITER //
CREATE PROCEDURE crear_categoria(
    IN p_nombre      VARCHAR(255),
    IN p_descripcion VARCHAR(255),
    IN p_padre       INT
)
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    IF p_nombre IS NULL OR TRIM(p_nombre) = '' THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'El nombre es obligatorio';
    END IF;

    -- El padre es opcional: solo se comprueba si viene informado
    IF p_padre IS NOT NULL THEN
        IF NOT EXISTS (SELECT 1 FROM categorias WHERE id = p_padre) THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'La categoria padre no existe';
        END IF;
    END IF;

    INSERT INTO categorias (nombre, descripcion, categoria_padre_id)
    VALUES (p_nombre, p_descripcion, p_padre);

    COMMIT;
END//
DELIMITER ;

-- Requisito: RF-7.2, PA-7.2.2, PA-7.2.3
DELIMITER //
CREATE PROCEDURE eliminar_categoria(
    IN p_categoriaId INT
)
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    IF NOT EXISTS (SELECT 1 FROM categorias WHERE id = p_categoriaId) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'La categoria no existe';
    END IF;

    IF EXISTS (SELECT 1 FROM productos WHERE categoria_id = p_categoriaId) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'No se puede eliminar: tiene productos asociados';
    END IF;

    IF EXISTS (SELECT 1 FROM categorias WHERE categoria_padre_id = p_categoriaId) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'No se puede eliminar: tiene subcategorias';
    END IF;

    DELETE FROM categorias WHERE id = p_categoriaId;

    COMMIT;
END//
DELIMITER ;


-- Requisito: RF-7.3, PA-7.3.1, PA-7.3.2
-- Un producto tiene una sola categoria: la asignacion reemplaza a la anterior.
DELIMITER //
CREATE PROCEDURE asigna_categoria(
IN p_categoriaId INT ,
IN p_productoId INT 
)
BEGIN
   
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;
    
IF NOT EXISTS (SELECT 1 FROM categorias WHERE categorias.id=p_categoriaId) 
  THEN SIGNAL SQLSTATE '45000'
  SET MESSAGE_TEXT = 'la categoria no existe  ';
  END IF;
IF NOT EXISTS (SELECT 1 FROM productos WHERE productos.id=p_productoId) 
  THEN SIGNAL SQLSTATE '45000'
  SET MESSAGE_TEXT = 'el producto no existe  ';
  END IF ;
  
update productos
SET  categoria_padre_id=p_categoriaId
WHERE id=p_productoId;
COMMIT;
END//
DELIMITER ;



-- Requisito: RF-6.4, PA-6.4.1, PA-6.4.4 a PA-6.4.6

DELIMITER //
CREATE OR REPLACE PROCEDURE alta_direccion(
 IN p_clienteId INT,
 IN p_calle VARCHAR(255) ,
 IN p_codigo_postal VARCHAR(255), 
 IN p_provincia VARCHAR(255), 
 IN p_ciudad VARCHAR(255)
 )
 BEGIN 
 DECLARE EXIT HANDLER FOR SQLEXCEPTION
 BEGIN 
   ROLLBACK;
   RESIGNAL;
 END;
 START TRANSACTION;

 IF NOT EXISTS (SELECT 1 FROM clientes WHERE clientes.id=p_clienteId)
 THEN  SIGNAL SQLSTATE '45000'
  SET MESSAGE_TEXT = 'el cliente no existe ';
  END IF ;
  
  IF p_clienteId IS NULL 
  OR p_calle IS NULL 
  OR p_codigo_postal IS NULL 
  OR  p_provincia IS NULL 
  OR p_ciudad IS NULL 
  THEN SIGNAL SQLSTATE '45000'
  SET MESSAGE_TEXT = 'Los datos no pueden ser  vacios  ';
  END IF;
  INSERT INTO direcciones (calle,codigo_postal,provincia,ciudad)VALUES
  (p_direccionId, p_calle, p_codigo_postal, p_provincia, p_ciudad);
 COMMIT ;
 END//
 DELIMITER ;
 
-- Requisito: RF-2.1, PA-2.1.3
-- Funcion: calcular_importe_pedido
-- Recibe el identificador de un pedido y devuelve
-- su importe total, calculado como la suma de la cantidad
-- multiplicada por el precio unitario de cada linea.
-- Si el pedido no tiene lineas, devuelve 0.
DELIMITER //
CREATE FUNCTION calcular_importe_ (p_pedidoId INT) 
RETURNS DECIMAL(10,2)
NOT DETERMINISTIC 
BEGIN 
				DECLARE cantidad_productos INT;
				DECLARE precio_unit DECIMAL(10,2);
				DECLARE importe DECIMAL(10,2);
				
				SELECT SUM(cantidad * precio_unitario) INTO importe FROM linea_pedidos WHERE pedido_id = p_pedidoId;
				RETURN importe;
	END//
delimiter ;

-- Requisito: RF-3.4, PA-3.4.5, PA-3.4.6, PA-3.4.7
-- Funcion: obtener_gasto_mensual
-- Recibe el identificador de un cliente y devuelve
-- el importe total gastado durante el mes y año actuales.
-- Solo se consideran los pedidos pagados o enviados.
-- Si no existen compras durante ese mes, devuelve 0.

delimiter //
CREATE FUNCTION obtener_gasto_mensual (cliente_id INT)
RETURNS DECIMAL(10,2)
NOT DETERMINISTIC
BEGIN
				DECLARE gasto_mensual DECIMAL(10,2);
				SELECT COALESCE(SUM(pedidos.precio_total), 0) INTO gasto_mensual FROM pedidos JOIN direcciones ON pedidos.direccion_id=direcciones.id WHERE direcciones.clienteId=cliente_id AND MONTH(pedidos.fecha_pago)=MONTH(CURDATE()) AND YEAR(pedidos.fecha_pago)=YEAR(CURDATE()) AND pedidos.estado_enum IN ('pagado', 'enviado');
				RETURN gasto_mensual;
		END //
	delimiter ;

SELECT obtener_gasto_mensual(2);

-- Requisito: RF-4.2, PA-4.2.2, RN-006
-- Funcion: comprobar_stock
-- Recibe el identificador de un producto y la cantidad
-- de unidades que se desean comprar.
-- Devuelve TRUE si existe stock suficiente y la cantidad
-- solicitada es positiva.
-- Devuelve FALSE si el stock es insuficiente, la cantidad
-- no es positiva o el producto no existe.


delimiter //
CREATE FUNCTION comprobar_stock (id_producto INT , cantidad_unidades INT)
RETURNS BOOLEAN 
NOT DETERMINISTIC
BEGIN
					DECLARE cantidad_unidad INT;
					DECLARE es_posible BOOLEAN;
					
					SELECT productos.stock INTO cantidad_unidad FROM productos WHERE productos.id=id_producto;
					
					if cantidad_unidad IS NULL OR cantidad_unidad<cantidad_unidades OR cantidad_unidades<=0 then
						SET es_posible=FALSE; 
					ELSE 
						SET es_posible=TRUE;
					END if;
			RETURN es_posible;
	END //
	delimiter ;
	
-- Requisito: RF-6.4 (PA-6.4.4, PA-6.4.5, PA-6.4.6)
-- Funcion: contar_direcciones_ciudad
-- Recibe el identificador de un cliente y el nombre
-- de una ciudad.
-- Devuelve el numero de direcciones que tiene
-- registradas ese cliente en dicha ciudad.
-- Si no tiene ninguna, devuelve 0.

 //
CREATE FUNCTION contar_direcciones_ciudad (id_cliente INT , nombre_ciudad VARCHAR(255))
RETURNS INT
NOT DETERMINISTIC
BEGIN
					DECLARE numeros_ciudades INT;
					
					SELECT COUNT(direcciones.ciudad) INTO numeros_ciudades FROM direcciones JOIN clientes ON direcciones.clienteId = clientes.id WHERE clientes.id=id_cliente AND direcciones.ciudad=nombre_ciudad;
					RETURN numeros_ciudades;
			END//
	delimiter ;
	
SELECT contar_direcciones_ciudad(1,'Sevilla');



-- Requisito: RF-5.1 (Consultar historial de pedidos)
-- Funcion: obtener_numero_pedidos
-- Recibe el identificador de un cliente.
-- Devuelve el numero total de pedidos realizados
-- por dicho cliente, independientemente de su estado.
-- Si no tiene pedidos, devuelve 0.


delimiter //
CREATE FUNCTION obtener_numero_pedidos ( id_cliente INT)
RETURNS INT
NOT DETERMINISTIC
BEGIN

				DECLARE num_pedidos INT ;
				SELECT COUNT(pedidos.id) INTO num_pedidos FROM pedidos JOIN direcciones ON pedidos.direccion_id=direcciones.id JOIN clientes ON direcciones.clienteId = clientes.id WHERE clientes.id=id_cliente;
				RETURN num_pedidos;
		END//
delimiter ;

SELECT obtener_numero_pedidos(1);

-- Requisito: RF-3.4 (Confirmar pedido)
-- Funcion: obtener_gasto_disponible
-- Recibe el identificador de un cliente.
-- Devuelve la cantidad de dinero que puede gastar
-- durante el mes actual, teniendo en cuenta que
-- el limite mensual es de 100 euros.
-- Si ha alcanzado o superado el limite, devuelve 0.

delimiter //
CREATE FUNCTION obtener_gasto_disponible(id_cliente INT)
RETURNS DECIMAL(10,2)
NOT DETERMINISTIC 
BEGIN 
					DECLARE gastado DECIMAL (10,2);
					DECLARE disponible_para_gastar DECIMAL(10,2);
					
					SELECT obtener_gasto_mensual(clientes.id) INTO gastado  FROM clientes WHERE clientes.id=id_cliente;
					
					SET disponible_para_gastar = ABS(100-gastado);
					
					if gastado >=100 then
						SET disponible_para_gastar =0.0;
					END if;
				RETURN disponible_para_gastar;
		END //
	delimiter ;
	
SELECT obtener_gasto_disponible(2);
-- Requisitos: RF-2.2 y RF-4.2
-- Funcion: comprobar_disponibilidad_pedido
-- Recibe el identificador de un pedido.
-- Devuelve TRUE si todos los productos del pedido
-- tienen stock suficiente para las cantidades solicitadas.
-- Devuelve FALSE si al menos un producto no tiene
-- stock suficiente, el pedido no existe o esta vacio.

delimiter //
CREATE FUNCTION  comprobar_disponibilidad_pedido(id_pedido INT)
RETURNS BOOLEAN 
NOT DETERMINISTIC
BEGIN 
						DECLARE productos_sin_stock INT ;
						DECLARE stock_disp INT;
						
						SELECT COUNT(*) INTO stock_disp FROM linea_pedidos WHERE linea_pedidos.pedido_id=id_pedido;
						
						SELECT COUNT(*) INTO productos_sin_stock FROM linea_pedidos WHERE linea_pedidos.pedido_id=id_pedido AND comprobar_stock(linea_pedidos.producto_id,linea_pedidos.cantidad) = FALSE;
						
						if stock_disp = 0 OR productos_sin_stock>0 then
							RETURN FALSE;
						else
							RETURN TRUE;
						END if;
			END //
	delimiter ; 
	
 SELECT comprobar_disponibilidad_pedido(1);	

-- VISTA 1: Catalogo de productos
-- Requisito: RF-3.1 (Consultar catalogo)
-- Muestra los productos, su precio, stock y categoria.

CREATE OR REPLACE VIEW vista_catalogo_productos AS
SELECT productos.id AS producto_id,
       productos.nombre AS nombre_producto,
       productos.descripcion,
       productos.precio,
       productos.stock,
       categorias.nombre AS nombre_categoria
FROM productos
JOIN categorias ON productos.categoria_id = categorias.id;



-- VISTA 2: Resumen de pedidos
-- Requisitos:
-- RF-2.1 (Consultar pedidos)
-- RF-5.1 (Consultar historial de pedidos)
-- Muestra los pedidos junto con los datos del cliente,
-- importe, estado, fechas y metodo de pago.

CREATE OR REPLACE VIEW vista_resumen_pedidos AS
SELECT pedidos.id AS pedido_id,
       clientes.id AS cliente_id,
       clientes.nombre,
       clientes.apellido,
       pedidos.precio_total,
       pedidos.estado_enum,
       pedidos.fecha_pago,
       pedidos.fecha_envio,
       pedidos.fecha_cancelacion,
       pedidos.metodo_pago
FROM pedidos
JOIN direcciones ON pedidos.direccion_id = direcciones.id
JOIN clientes ON direcciones.clienteId = clientes.id;



-- VISTA 3: Estadisticas de ventas por producto
-- Ampliacion para la gestion comercial del proyecto.
-- Muestra las unidades vendidas y los ingresos generados
-- por cada producto, incluyendo los productos no vendidos.
-- Solo contabiliza pedidos pagados o enviados.

CREATE OR REPLACE VIEW vista_estadisticas_productos AS
SELECT productos.id AS producto_id,
       productos.nombre,
       COALESCE(SUM(
           CASE
               WHEN pedidos.estado_enum IN ('pagado', 'enviado')
               THEN linea_pedidos.cantidad
               ELSE 0
           END
       ), 0) AS unidades_vendidas,
       COALESCE(SUM(
           CASE
               WHEN pedidos.estado_enum IN ('pagado', 'enviado')
               THEN linea_pedidos.cantidad * linea_pedidos.precio_unitario
               ELSE 0
           END
       ), 0) AS ingresos_totales
FROM productos
LEFT JOIN linea_pedidos 
    ON productos.id = linea_pedidos.producto_id
LEFT JOIN pedidos 
    ON linea_pedidos.pedido_id = pedidos.id
GROUP BY productos.id, productos.nombre;



-- VISTA 4: Gasto de los clientes
-- Requisitos:
-- RF-3.4 (Confirmar pedido)
-- RF-5.1 (Consultar historial de pedidos)
-- Muestra el numero de pedidos, el gasto mensual
-- y el importe disponible hasta alcanzar el limite mensual.
-- Reutiliza las funciones creadas anteriormente.

CREATE OR REPLACE VIEW vista_gasto_clientes AS
SELECT clientes.id AS cliente_id,
       clientes.nombre,
       clientes.apellido,
       obtener_numero_pedidos(clientes.id) AS numero_pedidos,
       obtener_gasto_mensual(clientes.id) AS gasto_mensual,
       obtener_gasto_disponible(clientes.id) AS gasto_disponible
FROM clientes;



-- VISTA 5: Estado del inventario
-- Requisito: RF-1.4 (Consultar inventario)
-- Muestra el stock, el valor del inventario y clasifica
-- los productos segun su disponibilidad.
-- Se establece un umbral orientativo de 10 unidades
-- para considerar que un producto tiene stock bajo.

CREATE OR REPLACE VIEW vista_inventario AS
SELECT productos.id AS producto_id,
       productos.nombre,
       productos.stock,
       productos.precio,
       productos.stock * productos.precio AS valor_inventario,
       CASE
           WHEN productos.stock = 0 THEN 'Sin stock'
           WHEN productos.stock <= 10 THEN 'Stock bajo'
           ELSE 'Stock disponible'
       END AS estado_stock
FROM productos;


SELECT * FROM vista_catalogo_productos;

SELECT * FROM vista_resumen_pedidos;

SELECT * FROM vista_estadisticas_productos;

SELECT * FROM vista_gasto_clientes;

SELECT * FROM vista_inventario;
