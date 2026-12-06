


--Requisito: RF-1.1
--alta_producto que dé de alta un producto nuevo en el catálogo. 
--Recibe como parámetros el nombre, la descripción, el precio, el stock inicial y la categoría. La foto puede ser opcional.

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

INSERT INTO productos(nombre,descripcion,precio,stock,categoria,imagen)VALUES 
(p_nombre,p_descripcion,p_precio,p_stock,p_categoria,p_imagen);
COMMIT;
END//
DELIMITER ;


--Requisito: RF-1.2
--que reciba el identificador de un producto y un nuevo precio, y actualice el precio de ese producto.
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
WHERE id=p_pedidoId;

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
SET estado_enum='cancelado'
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



--activo	Significado
--1	Producto a la venta, sale en el catálogo
--0	Producto retirado, no sale en el catálogo, pero sigue en la base de datos para que los pedidos antiguos conserven sus líneas
ALTER TABLE productos ADD COLUMN activo BOOLEAN NOT NULL DEFAULT TRUE;

DELIMITER //
DROP PROCEDURE IF EXISTS cancelar_pedido//
CREATE PROCEDURE cancelar_pedido(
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

    IF NOT EXISTS (SELECT 1 FROM pedidos WHERE id = p_pedidoId) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'El pedido no existe';
    END IF;

    SELECT estado_enum INTO v_estado
    FROM pedidos
    WHERE id = p_pedidoId
    FOR UPDATE;

    IF v_estado <> 'pagado' THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Ya no se puede cancelar el pedido';
    END IF;

    UPDATE pedidos
    SET estado_enum = 'cancelado'
    WHERE id = p_pedidoId;

    COMMIT;
END//
DELIMITER ;


-- Requisito: RF-2.2, PA-2.2.1 a PA-2.2.5
DELIMITER //
DROP PROCEDURE IF EXISTS cambiar_estado_pedido//
CREATE PROCEDURE cambiar_estado_pedido(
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

    IF p_nuevo_estado IS NULL THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'El nuevo estado no puede ser nulo';
    END IF;

    IF p_nuevo_estado = 'cancelado' THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Para cancelar usa el procedimiento cancelar_pedido';
    END IF;

    IF NOT EXISTS (SELECT 1 FROM pedidos WHERE id = p_pedidoId) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'El pedido no existe';
    END IF;

    SELECT estado_enum INTO v_estado
    FROM pedidos
    WHERE id = p_pedidoId
    FOR UPDATE;

    -- Con 3 estados, el unico avance posible es pagado -> enviado
    IF NOT (v_estado = 'pagado' AND p_nuevo_estado = 'enviado') THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Cambio de estado no valido';
    END IF;

    UPDATE pedidos
    SET estado_enum = p_nuevo_estado
    WHERE id = p_pedidoId;

    COMMIT;
END//
DELIMITER ;
