-- =====================================================================
-- Sistema de Inventario y Ventas para Minimarkets
-- Archivo : sql/04_views.sql
-- Rol #3  : Vistas
-- =====================================================================
SET NAMES utf8mb4;
USE minimarket;

-- ---------------------------------------------------------------------
-- 1. Una fila por producto vendido, con los nombres en vez de los códigos.
--    Combina 6 tablas.
-- ---------------------------------------------------------------------
CREATE VIEW vw_ventas_detalladas AS
SELECT v.id_venta,
       v.fecha,
       v.estado,
       v.metodo_pago,
       s.nombre                                 AS sucursal,
       CONCAT(e.nombres, ' ', e.apellidos)      AS empleado,
       COALESCE(CONCAT(c.nombres, ' ', c.apellidos), 'Consumidor final') AS cliente,
       p.codigo_barras,
       p.nombre                                 AS producto,
       d.cantidad,
       d.precio_unitario,
       d.cantidad * d.precio_unitario           AS subtotal,
       v.total                                  AS total_venta
FROM ventas v
JOIN sucursales s     ON s.id_sucursal = v.id_sucursal
JOIN empleados e      ON e.id_empleado = v.id_empleado
LEFT JOIN clientes c  ON c.id_cliente  = v.id_cliente
JOIN detalle_venta d  ON d.id_venta    = v.id_venta
JOIN productos p      ON p.id_producto = d.id_producto;

-- ---------------------------------------------------------------------
-- 2. Qué hay que volver a pedir en cada sede.
--    Omite productos y sedes desactivados.
-- ---------------------------------------------------------------------
CREATE VIEW vw_productos_bajo_stock AS
SELECT s.id_sucursal,
       s.nombre                    AS sucursal,
       p.id_producto,
       p.codigo_barras,
       p.nombre                    AS producto,
       c.nombre                    AS categoria,
       i.stock,
       i.stock_minimo,
       i.stock_minimo - i.stock    AS faltante
FROM inventario i
JOIN sucursales s  ON s.id_sucursal  = i.id_sucursal
JOIN productos p   ON p.id_producto  = i.id_producto
JOIN categorias c  ON c.id_categoria = p.id_categoria
WHERE i.stock <= i.stock_minimo
  AND p.activo
  AND s.activa;

-- ---------------------------------------------------------------------
-- 3. Resumen de ventas por sede. No cuenta las anuladas.
--    El LEFT JOIN deja ver también las sedes sin ventas.
-- ---------------------------------------------------------------------
CREATE VIEW vw_ventas_por_sucursal AS
SELECT s.id_sucursal,
       s.nombre                        AS sucursal,
       COUNT(v.id_venta)               AS num_ventas,
       COALESCE(SUM(v.total), 0)       AS total_vendido,
       COALESCE(ROUND(AVG(v.total), 2), 0) AS promedio_por_venta,
       MAX(v.fecha)                    AS ultima_venta
FROM sucursales s
LEFT JOIN ventas v ON v.id_sucursal = s.id_sucursal
                  AND v.estado = 'COMPLETADA'
GROUP BY s.id_sucursal, s.nombre;

-- ---------------------------------------------------------------------
-- 4. Cuánto se vende de cada producto en cada sede. No cuenta anuladas.
--    Para ver el ranking: ORDER BY unidades_vendidas DESC.
-- ---------------------------------------------------------------------
CREATE VIEW vw_productos_mas_vendidos AS
SELECT s.id_sucursal,
       s.nombre                             AS sucursal,
       p.id_producto,
       p.nombre                             AS producto,
       SUM(d.cantidad)                      AS unidades_vendidas,
       SUM(d.cantidad * d.precio_unitario)  AS total_vendido
FROM detalle_venta d
JOIN ventas v      ON v.id_venta    = d.id_venta
JOIN sucursales s  ON s.id_sucursal = v.id_sucursal
JOIN productos p   ON p.id_producto = d.id_producto
WHERE v.estado = 'COMPLETADA'
GROUP BY s.id_sucursal, s.nombre, p.id_producto, p.nombre;
