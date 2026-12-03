-- =====================================================================
-- Sistema de Inventario y Ventas para Minimarkets
-- Archivo : sql/02_functions.sql
-- Rol #2  : Funciones almacenadas
-- =====================================================================
-- NOTA (rol 4): el rol 2 mandó funciones y procedimientos juntos en un
-- solo archivo ("02_03_funciones_y_procedimientos.sql"). Se separaron en
-- sql/02_functions.sql y sql/03_procedures.sql para que coincida con la
-- estructura de repositorio que pide el enunciado. El contenido no se
-- modificó.
-- =====================================================================

USE minimarket;

DELIMITER $$

-- ---------------------------------------------------------------------
-- FUNCIÓN 1: stock de un producto en una sucursal
-- Devuelve 0 si el producto no tiene fila de inventario en esa sede.
-- ---------------------------------------------------------------------
DROP FUNCTION IF EXISTS fn_stock_sucursal$$
CREATE FUNCTION fn_stock_sucursal(
  p_id_sucursal INT UNSIGNED,
  p_id_producto INT UNSIGNED
)
RETURNS INT
READS SQL DATA
BEGIN
  -- SUM sobre una fila o cero filas siempre devuelve una fila (0 si no hay datos),
  -- así se evita el error 1329 de SELECT INTO sin resultados.
  RETURN (
    SELECT COALESCE(SUM(stock), 0)
    FROM inventario
    WHERE id_sucursal = p_id_sucursal
      AND id_producto = p_id_producto
  );
END$$

-- ---------------------------------------------------------------------
-- FUNCIÓN 2: total de una venta calculado desde su detalle
-- Útil para verificar ventas.total (que mantiene trg_detalle_venta_ai).
-- ---------------------------------------------------------------------
DROP FUNCTION IF EXISTS fn_total_venta$$
CREATE FUNCTION fn_total_venta(
  p_id_venta INT UNSIGNED
)
RETURNS DECIMAL(12,2)
READS SQL DATA
BEGIN
  RETURN (
    SELECT COALESCE(SUM(cantidad * precio_unitario), 0)
    FROM detalle_venta
    WHERE id_venta = p_id_venta
  );
END$$

DELIMITER ;
