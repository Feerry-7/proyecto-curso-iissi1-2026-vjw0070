RN-001: Cantidad máxima y mínima pedido.
El número de unidades mínimo en un pedido nunca
podrá ser menor que cero y nunca mayor que 100 unidades.

DELIMITER //

CREATE TRIGGER cantidad_insert
BEFORE INSERT ON linea_pedidos FOR EACH ROW
BEGIN
  DECLARE v_total INT;

  SELECT coalesce(SUM(cantidad), 0) INTO v_total
  FROM linea_pedidos
  WHERE pedido_id = NEW.pedido_id;

  IF NEW.cantidad < 0 OR v_total + NEW.cantidad > 100 THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'RN-001: las unidades de un pedido deben estar entre 0 y 100';
  END IF;
END//

CREATE TRIGGER cantidad_update
BEFORE UPDATE ON linea_pedidos FOR EACH ROW
BEGIN
  DECLARE v_total INT;

  -- suma del resto de líneas del pedido, sin contar la que se modifica
  SELECT coalesce(SUM(cantidad), 0) INTO v_total
  FROM linea_pedidos
  WHERE pedido_id = NEW.pedido_id
    AND id <> NEW.id;

  IF NEW.cantidad < 0 OR v_total + NEW.cantidad > 100 THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'RN-001: las unidades de un pedido deben estar entre 0 y 100';
  END IF;
END//

DELIMITER ;



RN-002: Comprobación dirección.
La dirección del pedido debe pertenecer al cliente del pedido.

-- en un trigger new solo accede a la  tabla pedidos 

delimiter //
CREATE TRIGGER direccion_insert
BEFORE INSERT ON pedidos FOR EACH ROW
BEGIN
  IF NOT EXISTS  (SELECT 1  FROM direcciones WHERE id = NEW.direccion_id  AND clienteId = NEW.cliente_id)  THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'la dirección no pertenece al cliente del pedido';
  END IF;
END//

delimiter; 

RN-003: Máxima categoría por pedido.
No se puede comprar de dos categorías diferentes en un mismo pedido.

DELIMITER  //
CREATE TRIGGER categoria_insert
BEFORE INSERT ON linea_pedidos FOR EACH ROW
BEGIN
  DECLARE v_categoria INT;
  SELECT categoria_id INTO v_categoria 
  FROM productos WHERE productos.id = NEW.producto_id;

  IF EXISTS (
    SELECT 1
    FROM linea_pedidos l
    JOIN productos p ON p.id = l.producto_id
    WHERE l.pedido_id = NEW.pedido_id
      AND p.categoria_id <> v_categoria
  ) THEN
    SIGNAL SQLSTATE '45000'
     SET MESSAGE_TEXT = ' no se puede comprar de dos categorías diferentes en un pedido';
  END IF;
END//

DELIMITER;

RN-004: Máximo gasto mensual.
No se puede comprar más de 100€ al mes.

DELIMITER  //
CREATE TRIGGER gasto_mensual
BEFORE INSERT ON linea_pedidos FOR EACH ROW
BEGIN
  DECLARE v_cliente INT;
  DECLARE v_fecha DATETIME;
  DECLARE v_precio DECIMAL(10,2);
  DECLARE v_gastado DECIMAL(10,2);

  SELECT productos.precio INTO v_precio FROM productos WHERE id = NEW.producto_id;
  SET NEW.precio_unitario = v_precio;

  SELECT cliente_id, fecha_pedido INTO v_cliente, v_fecha
  FROM pedidos WHERE id = NEW.pedido_id;

  SELECT coalesce(SUM(l.cantidad * l.precio_unitario), 0) INTO v_gastado
  FROM linea_pedidos l
  JOIN pedidos p ON p.id = l.pedido_id
  WHERE p.cliente_id = v_cliente
    AND YEAR(p.fecha_pedido) = YEAR(v_fecha)
    AND MONTH(p.fecha_pedido) = MONTH(v_fecha)
    AND p.fecha_cancelacion IS NULL;

  IF v_gastado + NEW.cantidad * v_precio > 100 THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = ' no se puede comprar más de 100€ al mes';
  END IF;
END//

DELIMITER; 


RN-005: Máximo direcciones por ciudad.
No se puede poner más de 3 direcciones con el mismo código postal. (por cliente)
delimiter //
CREATE TRIGGER direcciones_maximo_porcodigopostal
BEFORE INSERT ON direcciones FOR EACH ROW
BEGIN
  IF (SELECT COUNT(*) FROM direcciones
      WHERE clienteId = NEW.clienteId
        AND codigo_postal = NEW.codigo_postal) >= 3 THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = ' no se puede tener más de 3 direcciones con el mismo código postal';
  END IF;
END//
delimiter; 



RN-006: Actualización del stock.
Al pasar a "enviado" se descuenta el stock automáticamente.

delimiter //
CREATE TRIGGER descontar_stock_automaticamente
AFTER UPDATE ON pedidos FOR EACH ROW
BEGIN
  IF OLD.fecha_envio IS NULL AND NEW.fecha_envio IS NOT NULL THEN
    UPDATE productos p
    JOIN linea_pedidos l ON l.producto_id = p.id
    SET p.stock = p.stock - l.cantidad
    WHERE l.pedido_id = NEW.id;
  END IF;
END//

delimiter;

RN-007:Comprobacion del stock.
No se puede comprar mas de la cantidad del stock.
delimiter //
CREATE TRIGGER rn007_stock_insert
BEFORE INSERT ON linea_pedidos FOR EACH ROW
BEGIN
  IF NEW.cantidad > (SELECT stock FROM productos WHERE id = NEW.producto_id) THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'RN-007: no se puede comprar más cantidad que el stock';
  END IF;
END//

DELIMITER ;
