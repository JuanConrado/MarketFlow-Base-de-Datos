-- =====================================================================
-- Sistema de Inventario y Ventas para Minimarkets
-- Archivo : sql/03_procedures.sql
-- Rol #2  : Procedimientos almacenados
-- =====================================================================
-- Requiere: 01_schema.sql ejecutado.
-- Los triggers de 05_triggers.sql (descuento de stock, total de venta,
-- control de stock suficiente) deben existir para que las ventas
-- funcionen completas: sp_registrar_venta NO calcula stock ni total,
-- eso lo hacen trg_detalle_venta_bi y trg_detalle_venta_ai.
-- =====================================================================

USE minimarket;

DELIMITER $$

-- ---------------------------------------------------------------------
-- PROCEDIMIENTO 1: registrar venta
-- p_items es un JSON con el formato:
--   [{"id_producto": 1, "cantidad": 2}, {"id_producto": 5, "cantidad": 1}]
-- No calcula stock ni total: lo hacen los triggers (trg_detalle_venta_bi
-- rechaza líneas sin stock con SIGNAL, trg_detalle_venta_ai descuenta el
-- stock y actualiza ventas.total). Cualquier error revierte toda la venta.
-- ---------------------------------------------------------------------
DROP PROCEDURE IF EXISTS sp_registrar_venta$$
CREATE PROCEDURE sp_registrar_venta(
  IN  p_id_sucursal INT UNSIGNED,
  IN  p_id_empleado INT UNSIGNED,
  IN  p_id_cliente  INT UNSIGNED,        -- NULL = consumidor final
  IN  p_metodo_pago VARCHAR(20),
  IN  p_items       JSON,
  OUT p_id_venta    INT UNSIGNED
)
BEGIN
  DECLARE v_n           INT DEFAULT 0;
  DECLARE v_i           INT DEFAULT 0;
  DECLARE v_id_producto INT UNSIGNED;
  DECLARE v_cantidad    INT;
  DECLARE v_precio      DECIMAL(12,2);

  DECLARE EXIT HANDLER FOR SQLEXCEPTION
  BEGIN
    ROLLBACK;
    RESIGNAL;
  END;

  SET v_n = JSON_LENGTH(p_items);

  IF v_n IS NULL OR v_n = 0 THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'La venta debe tener al menos un producto';
  END IF;

  START TRANSACTION;

  -- Encabezado (total = 0; el trigger lo recalcula al insertar cada línea)
  INSERT INTO ventas (id_sucursal, id_empleado, id_cliente, metodo_pago, total)
  VALUES (p_id_sucursal, p_id_empleado, p_id_cliente, p_metodo_pago, 0);

  SET p_id_venta = LAST_INSERT_ID();

  -- Líneas de detalle
  WHILE v_i < v_n DO
    SET v_id_producto = JSON_UNQUOTE(JSON_EXTRACT(p_items, CONCAT('$[', v_i, '].id_producto')));
    SET v_cantidad    = JSON_UNQUOTE(JSON_EXTRACT(p_items, CONCAT('$[', v_i, '].cantidad')));

    IF v_id_producto IS NULL OR v_cantidad IS NULL OR v_cantidad <= 0 THEN
      SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Cada línea necesita id_producto y cantidad > 0';
    END IF;

    IF NOT EXISTS (
      SELECT 1 FROM productos WHERE id_producto = v_id_producto AND activo = TRUE
    ) THEN
      SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Producto no existe o está inactivo';
    END IF;

    SELECT precio_venta INTO v_precio
    FROM productos
    WHERE id_producto = v_id_producto;

    -- El precio se copia al detalle: es el precio histórico de la venta
    INSERT INTO detalle_venta (id_venta, id_producto, cantidad, precio_unitario)
    VALUES (p_id_venta, v_id_producto, v_cantidad, v_precio);

    SET v_i = v_i + 1;
  END WHILE;

  COMMIT;
END$$

-- ---------------------------------------------------------------------
-- PROCEDIMIENTO 2: registrar compra (entrada de mercancía)
-- p_items es un JSON con el formato:
--   [{"id_producto": 1, "cantidad": 10, "costo_unitario": 2500.00}]
-- No hay trigger para compras, así que aquí se suma el inventario
-- y se calcula compras.total.
-- ---------------------------------------------------------------------
DROP PROCEDURE IF EXISTS sp_registrar_compra$$
CREATE PROCEDURE sp_registrar_compra(
  IN  p_id_proveedor INT UNSIGNED,
  IN  p_id_sucursal  INT UNSIGNED,
  IN  p_id_empleado  INT UNSIGNED,
  IN  p_items        JSON,
  OUT p_id_compra    INT UNSIGNED
)
BEGIN
  DECLARE v_n           INT DEFAULT 0;
  DECLARE v_i           INT DEFAULT 0;
  DECLARE v_id_producto INT UNSIGNED;
  DECLARE v_cantidad    INT;
  DECLARE v_costo       DECIMAL(12,2);

  DECLARE EXIT HANDLER FOR SQLEXCEPTION
  BEGIN
    ROLLBACK;
    RESIGNAL;
  END;

  SET v_n = JSON_LENGTH(p_items);

  IF v_n IS NULL OR v_n = 0 THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'La compra debe tener al menos un producto';
  END IF;

  START TRANSACTION;

  INSERT INTO compras (id_proveedor, id_sucursal, id_empleado, total)
  VALUES (p_id_proveedor, p_id_sucursal, p_id_empleado, 0);

  SET p_id_compra = LAST_INSERT_ID();

  WHILE v_i < v_n DO
    SET v_id_producto = JSON_UNQUOTE(JSON_EXTRACT(p_items, CONCAT('$[', v_i, '].id_producto')));
    SET v_cantidad    = JSON_UNQUOTE(JSON_EXTRACT(p_items, CONCAT('$[', v_i, '].cantidad')));
    SET v_costo       = JSON_UNQUOTE(JSON_EXTRACT(p_items, CONCAT('$[', v_i, '].costo_unitario')));

    IF v_id_producto IS NULL OR v_cantidad IS NULL OR v_cantidad <= 0
       OR v_costo IS NULL OR v_costo <= 0 THEN
      SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Cada línea necesita id_producto, cantidad > 0 y costo_unitario > 0';
    END IF;

    IF NOT EXISTS (
      SELECT 1 FROM productos WHERE id_producto = v_id_producto
    ) THEN
      SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Producto no existe';
    END IF;

    INSERT INTO detalle_compra (id_compra, id_producto, cantidad, costo_unitario)
    VALUES (p_id_compra, v_id_producto, v_cantidad, v_costo);

    -- Suma al inventario de la sede; crea la fila si el producto aún no existe allí
    -- (VALUES() funciona tanto en MySQL 8 como en MariaDB 10.6+)
    INSERT INTO inventario (id_sucursal, id_producto, stock)
    VALUES (p_id_sucursal, v_id_producto, v_cantidad)
    ON DUPLICATE KEY UPDATE stock = stock + VALUES(stock);

    SET v_i = v_i + 1;
  END WHILE;

  -- Total de la compra a partir de su detalle
  UPDATE compras
  SET total = (
    SELECT COALESCE(SUM(cantidad * costo_unitario), 0)
    FROM detalle_compra
    WHERE id_compra = p_id_compra
  )
  WHERE id_compra = p_id_compra;

  COMMIT;
END$$

-- ---------------------------------------------------------------------
-- PROCEDIMIENTO 3: anular venta
-- Marca la venta como ANULADA y devuelve el stock de cada línea a su sede.
-- SELECT ... FOR UPDATE bloquea la venta para que no se anule dos veces
-- en paralelo.
-- ---------------------------------------------------------------------
DROP PROCEDURE IF EXISTS sp_anular_venta$$
CREATE PROCEDURE sp_anular_venta(
  IN p_id_venta INT UNSIGNED
)
BEGIN
  DECLARE v_estado   VARCHAR(10);
  DECLARE v_sucursal INT UNSIGNED;

  DECLARE EXIT HANDLER FOR SQLEXCEPTION
  BEGIN
    ROLLBACK;
    RESIGNAL;
  END;

  IF NOT EXISTS (SELECT 1 FROM ventas WHERE id_venta = p_id_venta) THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'La venta no existe';
  END IF;

  START TRANSACTION;

  SELECT estado, id_sucursal
  INTO v_estado, v_sucursal
  FROM ventas
  WHERE id_venta = p_id_venta
  FOR UPDATE;

  IF v_estado <> 'COMPLETADA' THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Solo se pueden anular ventas COMPLETADAS';
  END IF;

  -- Devolver stock (no hay trigger de anulación, lo hace el procedimiento)
  UPDATE inventario i
  JOIN detalle_venta dv
    ON dv.id_producto = i.id_producto
  SET i.stock = i.stock + dv.cantidad
  WHERE dv.id_venta = p_id_venta
    AND i.id_sucursal = v_sucursal;

  UPDATE ventas
  SET estado = 'ANULADA'
  WHERE id_venta = p_id_venta;

  COMMIT;
END$$

DELIMITER ;

-- =====================================================================
-- EJEMPLOS DE USO (ejecutar después de 06_seed.sql y 05_triggers.sql)
-- =====================================================================
-- Venta de 2 unidades del producto 1 y 1 del producto 5 en la sucursal 1:
-- CALL sp_registrar_venta(1, 2, NULL, 'EFECTIVO',
--      '[{"id_producto": 1, "cantidad": 2}, {"id_producto": 5, "cantidad": 1}]',
--      @id_venta);
-- SELECT @id_venta, fn_total_venta(@id_venta), fn_stock_sucursal(1, 1);
--
-- Compra de 10 unidades del producto 1 a proveedor 1 en la sucursal 1:
-- CALL sp_registrar_compra(1, 1, 1,
--      '[{"id_producto": 1, "cantidad": 10, "costo_unitario": 2500.00}]',
--      @id_compra);
--
-- Anular la venta:
-- CALL sp_anular_venta(@id_venta);
