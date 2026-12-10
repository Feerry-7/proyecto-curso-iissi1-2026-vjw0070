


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
 


