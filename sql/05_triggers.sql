-- =====================================================================
-- Sistema de Inventario y Ventas para Minimarkets
-- Archivo : sql/05_triggers.sql
-- Rol #3  : Triggers
-- =====================================================================
-- Los procedimientos NO deben repetir lo que se hace aquí:
--   * al vender, el stock se descuenta en trg_detalle_venta_ai
--   * ventas.total se calcula en trg_detalle_venta_ai
-- Las compras y las anulaciones las maneja el rol #2.
-- =====================================================================
SET NAMES utf8mb4;
USE minimarket;

DELIMITER $$

-- ---------------------------------------------------------------------
-- 1. VALIDACIÓN: rechaza la línea si la venta está anulada, el producto
--    está desactivado o no hay stock suficiente en la sede.
-- ---------------------------------------------------------------------
CREATE TRIGGER trg_detalle_venta_bi
BEFORE INSERT ON detalle_venta
FOR EACH ROW
BEGIN
  DECLARE v_sucursal INT UNSIGNED;
  DECLARE v_estado   VARCHAR(20);
  DECLARE v_activo   BOOLEAN;
  DECLARE v_stock    INT;
  DECLARE v_mensaje  VARCHAR(128);

  SELECT id_sucursal, estado INTO v_sucursal, v_estado
  FROM ventas WHERE id_venta = NEW.id_venta;

  IF v_estado = 'ANULADA' THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'No se pueden agregar productos a una venta anulada';
  END IF;

  SELECT activo INTO v_activo
  FROM productos WHERE id_producto = NEW.id_producto;

  IF v_activo = FALSE THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'El producto está desactivado';
  END IF;

  -- FOR UPDATE bloquea la fila: evita que dos cajas vendan a la vez
  -- la última unidad.
  SELECT stock INTO v_stock
  FROM inventario
  WHERE id_sucursal = v_sucursal AND id_producto = NEW.id_producto
  FOR UPDATE;

  -- Si el producto no existe en esa sede, v_stock queda NULL y cuenta como 0.
  IF COALESCE(v_stock, 0) < NEW.cantidad THEN
    SET v_mensaje = CONCAT('Stock insuficiente del producto ', NEW.id_producto,
                           ': hay ', COALESCE(v_stock, 0),
                           ' y se piden ', NEW.cantidad);
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_mensaje;
  END IF;
END$$

-- ---------------------------------------------------------------------
-- 2. ACTUALIZACIÓN AUTOMÁTICA: descuenta el stock de la sede y suma la
--    línea al total de la venta.
-- ---------------------------------------------------------------------
CREATE TRIGGER trg_detalle_venta_ai
AFTER INSERT ON detalle_venta
FOR EACH ROW
BEGIN
  UPDATE inventario i
  JOIN ventas v ON v.id_sucursal = i.id_sucursal
  SET i.stock = i.stock - NEW.cantidad
  WHERE v.id_venta = NEW.id_venta
    AND i.id_producto = NEW.id_producto;

  UPDATE ventas
  SET total = total + NEW.cantidad * NEW.precio_unitario
  WHERE id_venta = NEW.id_venta;
END$$

-- ---------------------------------------------------------------------
-- 3. AUDITORÍA: guarda cada cambio de precio y quién lo hizo.
--    Se usa USER() porque, dentro de un trigger, CURRENT_USER() devuelve
--    a quien CREÓ el trigger y no a quien cambió el precio.
-- ---------------------------------------------------------------------
CREATE TRIGGER trg_productos_au
AFTER UPDATE ON productos
FOR EACH ROW
BEGIN
  IF NEW.precio_venta <> OLD.precio_venta THEN
    INSERT INTO auditoria_precios
      (id_producto, precio_anterior, precio_nuevo, usuario_bd)
    VALUES
      (NEW.id_producto, OLD.precio_venta, NEW.precio_venta, LEFT(USER(), 100));
  END IF;
END$$

DELIMITER ;
