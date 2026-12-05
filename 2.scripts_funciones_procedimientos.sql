


--Requisito: RF-01, RI-003, RN-003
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
IF NOT EXISTS (SELECT 1 FROM categorias WHERE p_categoria=categorias.id)
THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT ='La categoria no existe ';
END IF; 
INSERT INTO productos(nombre,descripcion,precio,stock,categoria,imagen)VALUES 
(p_nombre,p_descripcion,p_precio,p_stock,p_categoria,p_imagen);
COMMIT;
END//
DELIMITER ;


--Requisito: RF-04, RF-05, RN-003modificar_precio 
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
SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='RAISE_APPLICATION_ERROR';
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


--Requisito: RF-21
--cancelar_pedido que reciba el identificador de un pedido y lo pase a estado Cancelado.

DELIMITER //
CREATE OR REPLACE PROCEDURE cancelar_pedido(
IN p_pedidoId INT 
)
BEGIN 
DECLARE estado VARCHAR(20);
DECLARE EXIT HANDLER FOR SQLEXCEPTION
 BEGIN 
   ROLLBACK;
   RESIGNAL;
 END;
 START TRANSACTION;
SELECT estado_enum INTO estado
FROM  pedidos
WHERE id=p_pedidoId;

IF NOT EXISTS (SELECT 1 FROM pedidos WHERE pedidos.id=p_pedidoId) THEN
SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='el pedido no existe ';
END IF ;
IF estado  IN ('enviado','cancelado')
THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='ya no se puede cancelar el pedido';
END IF ;
UPDATE pedidos
SET estado='cancelado'
WHERE id=p_pedidoId;

COMMIT;
END//
DELIMITER ;



