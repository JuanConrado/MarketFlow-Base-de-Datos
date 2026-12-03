-- =====================================================================
-- Sistema de Inventario y Ventas para Minimarkets
-- Archivo : sql/06_seed.sql
-- Rol #3  : Datos de prueba
-- =====================================================================
-- Las fechas son relativas al día en que se crea la base.
-- Los triggers de 05 ya están activos: descuentan stock, calculan
-- ventas.total y auditan precios mientras se cargan estos datos.
-- =====================================================================
SET NAMES utf8mb4;
USE minimarket;

START TRANSACTION;

INSERT INTO sucursales (id_sucursal, nombre, direccion, telefono) VALUES
  (1, 'Minimarket Norte',  'Calle 84 # 46-20, Barranquilla', '6053000001'),
  (2, 'Minimarket Centro', 'Carrera 44 # 38-11, Barranquilla', '6053000002');

INSERT INTO categorias (id_categoria, nombre, descripcion) VALUES
  (1, 'Lácteos',  'Leche, queso y yogur'),
  (2, 'Bebidas',  'Gaseosas, jugos y agua'),
  (3, 'Aseo',     'Limpieza del hogar y cuidado personal'),
  (4, 'Granos',   'Arroz, frijol y lenteja'),
  (5, 'Snacks',   'Papas, galletas y dulces'),
  (6, 'Panadería', NULL);

INSERT INTO proveedores (id_proveedor, nit, razon_social, telefono, email) VALUES
  (1, '900100001-1', 'Lácteos del Caribe S.A.S.',     '3010000001', 'ventas@lacteos.example'),
  (2, '900100002-2', 'Bebidas La Costa S.A.S.',       '3010000002', 'ventas@bebidas.example'),
  (3, '900100003-3', 'Distribuidora El Granero Ltda.', '3010000003', 'ventas@granero.example'),
  (4, '900100004-4', 'Aseo Total S.A.S.',             '3010000004', NULL);

INSERT INTO productos (id_producto, codigo_barras, nombre, id_categoria, precio_venta, activo) VALUES
  ( 1, '7700000000011', 'Leche entera 1 L',          1,  4800, TRUE),
  ( 2, '7700000000028', 'Queso costeño 500 g',       1, 13500, TRUE),
  ( 3, '7700000000035', 'Yogur de fresa 200 g',      1,  2900, TRUE),
  ( 4, '7700000000042', 'Gaseosa cola 1.5 L',        2,  6500, TRUE),
  ( 5, '7700000000059', 'Agua 600 ml',               2,  2000, TRUE),
  ( 6, '7700000000066', 'Jugo de mango 1 L',         2,  5200, TRUE),
  ( 7, '7700000000073', 'Detergente 1 kg',           3, 11900, TRUE),
  ( 8, '7700000000080', 'Jabón de baño x3',          3,  8900, TRUE),
  ( 9, '7700000000097', 'Papel higiénico x4',        3,  7800, TRUE),
  (10, '7700000000103', 'Arroz 1 kg',                4,  4600, TRUE),
  (11, '7700000000110', 'Frijol rojo 500 g',         4,  5900, TRUE),
  (12, '7700000000127', 'Lenteja 500 g',             4,  4200, TRUE),
  (13, '7700000000134', 'Papas fritas 105 g',        5,  5500, TRUE),
  (14, '7700000000141', 'Galletas de chocolate x6',  5,  4900, TRUE),
  (15, '7700000000158', 'Pan tajado 450 g',          6,  6200, TRUE),
  -- Desactivado: sirve para probar que no se puede vender.
  (16, '7700000000165', 'Chocolatina descontinuada', 5,  1500, FALSE);

INSERT INTO clientes (id_cliente, documento, nombres, apellidos, telefono, email, fecha_registro) VALUES
  (1, '1140000001', 'Ana',     'Torres',  '3000000001', 'ana@example.com',    CURRENT_DATE - INTERVAL 90 DAY),
  (2, '1140000002', 'Carlos',  'Pérez',   '3000000002', 'carlos@example.com', CURRENT_DATE - INTERVAL 75 DAY),
  (3, '1140000003', 'Laura',   'Gómez',   '3000000003', NULL,                 CURRENT_DATE - INTERVAL 60 DAY),
  (4, '1140000004', 'Miguel',  'Díaz',    NULL,         'miguel@example.com', CURRENT_DATE - INTERVAL 50 DAY),
  (5, '1140000005', 'Sofía',   'Ramírez', '3000000005', 'sofia@example.com',  CURRENT_DATE - INTERVAL 45 DAY),
  (6, '1140000006', 'Julián',  'Castro',  '3000000006', NULL,                 CURRENT_DATE - INTERVAL 40 DAY);

INSERT INTO empleados (id_empleado, documento, nombres, apellidos, cargo, id_sucursal, fecha_ingreso, activo) VALUES
  (1, '1045000001', 'Paula',  'Rincón',  'ADMINISTRADOR', 1, CURRENT_DATE - INTERVAL 700 DAY, TRUE),
  (2, '1045000002', 'Diego',  'Salas',   'CAJERO',        1, CURRENT_DATE - INTERVAL 400 DAY, TRUE),
  (3, '1045000003', 'Marta',  'León',    'BODEGUERO',     1, CURRENT_DATE - INTERVAL 350 DAY, TRUE),
  (4, '1045000004', 'Andrés', 'Molina',  'ADMINISTRADOR', 2, CURRENT_DATE - INTERVAL 600 DAY, TRUE),
  (5, '1045000005', 'Camila', 'Ortega',  'CAJERO',        2, CURRENT_DATE - INTERVAL 300 DAY, TRUE),
  (6, '1045000006', 'Luis',   'Barrios', 'BODEGUERO',     2, CURRENT_DATE - INTERVAL 250 DAY, TRUE);

-- El inventario empieza en 0; las compras de abajo lo llenan.
INSERT INTO inventario (id_sucursal, id_producto, stock, stock_minimo)
SELECT s.id_sucursal, p.id_producto, 0,
       CASE WHEN p.id_categoria IN (1, 2) THEN 10 ELSE 5 END
FROM sucursales s CROSS JOIN productos p
WHERE p.activo;

-- ---------------------------------------------------------------------
-- Compras
-- ---------------------------------------------------------------------
INSERT INTO compras (id_compra, fecha, id_proveedor, id_sucursal, id_empleado) VALUES
  (1, CURRENT_DATE - INTERVAL 40 DAY + INTERVAL  8 HOUR, 1, 1, 3),
  (2, CURRENT_DATE - INTERVAL 40 DAY + INTERVAL  9 HOUR, 2, 1, 3),
  (3, CURRENT_DATE - INTERVAL 39 DAY + INTERVAL  8 HOUR, 3, 1, 3),
  (4, CURRENT_DATE - INTERVAL 39 DAY + INTERVAL 10 HOUR, 4, 1, 3),
  (5, CURRENT_DATE - INTERVAL 38 DAY + INTERVAL  8 HOUR, 1, 2, 6),
  (6, CURRENT_DATE - INTERVAL 38 DAY + INTERVAL  9 HOUR, 2, 2, 6),
  (7, CURRENT_DATE - INTERVAL 37 DAY + INTERVAL  8 HOUR, 3, 2, 6),
  (8, CURRENT_DATE - INTERVAL 37 DAY + INTERVAL 10 HOUR, 4, 2, 6);

INSERT INTO detalle_compra (id_compra, id_producto, cantidad, costo_unitario) VALUES
  (1,  1, 40, 3600), (1,  2, 15, 10200), (1,  3, 30, 2000),
  (2,  4, 30, 4700), (2,  5, 50, 1200),  (2,  6, 14, 3800),
  (3, 10, 40, 3500), (3, 11, 20, 4300),  (3, 12, 20, 3000),
  (3, 13, 25, 3900), (3, 14, 25, 3500),  (3, 15,  8, 4500),
  (4,  7, 15, 8800), (4,  8,  7, 6400),  (4,  9, 20, 5600),
  (5,  1, 30, 3650), (5,  2, 12, 10300), (5,  3, 25, 2050),
  (6,  4, 25, 4750), (6,  5, 40, 1250),  (6,  6, 20, 3850),
  (7, 10, 30, 3550), (7, 11, 15, 4350),  (7, 12, 15, 3050),
  (7, 13,  9, 3950), (7, 14, 20, 3550),  (7, 15, 12, 4550),
  (8,  7, 10, 8900), (8,  8, 10, 6500),  (8,  9, 15, 5650);

-- No hay trigger de compras (lo hace sp_registrar_compra), así que aquí
-- se calculan el total y el stock directamente.
UPDATE compras c
JOIN (SELECT id_compra, SUM(cantidad * costo_unitario) AS total
      FROM detalle_compra GROUP BY id_compra) d ON d.id_compra = c.id_compra
SET c.total = d.total;

UPDATE inventario i
JOIN (SELECT c.id_sucursal, d.id_producto, SUM(d.cantidad) AS unidades
      FROM compras c JOIN detalle_compra d ON d.id_compra = c.id_compra
      GROUP BY c.id_sucursal, d.id_producto) e
  ON e.id_sucursal = i.id_sucursal AND e.id_producto = i.id_producto
SET i.stock = i.stock + e.unidades;

-- ---------------------------------------------------------------------
-- Ventas (la 8 la hace un cajero de Centro cubriendo turno en Norte)
-- ---------------------------------------------------------------------
INSERT INTO ventas (id_venta, fecha, id_sucursal, id_empleado, id_cliente, metodo_pago) VALUES
  ( 1, CURRENT_DATE - INTERVAL 30 DAY + INTERVAL  9 HOUR, 1, 2, 1,    'EFECTIVO'),
  ( 2, CURRENT_DATE - INTERVAL 28 DAY + INTERVAL 10 HOUR, 1, 2, NULL, 'QR'),
  ( 3, CURRENT_DATE - INTERVAL 27 DAY + INTERVAL 11 HOUR, 2, 5, 2,    'TARJETA'),
  ( 4, CURRENT_DATE - INTERVAL 25 DAY + INTERVAL 15 HOUR, 2, 5, NULL, 'EFECTIVO'),
  ( 5, CURRENT_DATE - INTERVAL 22 DAY + INTERVAL 17 HOUR, 1, 2, 3,    'TRANSFERENCIA'),
  ( 6, CURRENT_DATE - INTERVAL 20 DAY + INTERVAL  8 HOUR, 2, 5, 4,    'QR'),
  ( 7, CURRENT_DATE - INTERVAL 17 DAY + INTERVAL 18 HOUR, 1, 2, NULL, 'EFECTIVO'),
  ( 8, CURRENT_DATE - INTERVAL 14 DAY + INTERVAL 12 HOUR, 1, 5, 5,    'TARJETA'),
  ( 9, CURRENT_DATE - INTERVAL 12 DAY + INTERVAL 16 HOUR, 2, 5, 6,    'EFECTIVO'),
  (10, CURRENT_DATE - INTERVAL  9 DAY + INTERVAL  9 HOUR, 1, 2, 1,    'QR'),
  (11, CURRENT_DATE - INTERVAL  6 DAY + INTERVAL 13 HOUR, 2, 5, NULL, 'EFECTIVO'),
  (12, CURRENT_DATE - INTERVAL  4 DAY + INTERVAL 19 HOUR, 1, 2, 2,    'TARJETA'),
  (13, CURRENT_DATE - INTERVAL  2 DAY + INTERVAL 10 HOUR, 2, 5, 3,    'QR'),
  (14, CURRENT_DATE - INTERVAL  1 DAY + INTERVAL 14 HOUR, 1, 2, 4,    'EFECTIVO');

-- Cantidades por venta; el precio se toma del catálogo.
CREATE TEMPORARY TABLE tmp_lineas (id_venta INT UNSIGNED, id_producto INT UNSIGNED, cantidad INT);

INSERT INTO tmp_lineas VALUES
  ( 1,  1, 4), ( 1, 10, 3), ( 1, 15, 2),
  ( 2,  5, 6), ( 2, 13, 2),
  ( 3,  1, 3), ( 3,  2, 1), ( 3, 13, 3),
  ( 4,  4, 2), ( 4, 14, 3),
  ( 5,  7, 1), ( 5,  8, 2), ( 5,  9, 2),
  ( 6, 10, 5), ( 6, 11, 2), ( 6, 12, 2),
  ( 7,  4, 4), ( 7, 13, 4), ( 7,  6, 3),
  ( 8,  2, 2), ( 8, 15, 2), ( 8,  1, 5),
  ( 9, 13, 3), ( 9,  5, 8),
  (10,  6, 3), (10, 14, 4), (10,  5, 5),
  (11,  9, 2), (11,  7, 1),
  (12,  1, 6), (12, 10, 4), (12,  3, 6),
  (13,  2, 2), (13,  3, 4), (13, 15, 1),
  (14,  4, 3), (14, 12, 2);

INSERT INTO detalle_venta (id_venta, id_producto, cantidad, precio_unitario)
SELECT t.id_venta, t.id_producto, t.cantidad, p.precio_venta
FROM tmp_lineas t JOIN productos p ON p.id_producto = t.id_producto
ORDER BY t.id_venta, t.id_producto;

DROP TEMPORARY TABLE tmp_lineas;

-- Una venta anulada: vuelve el stock, como lo hace sp_anular_venta.
UPDATE ventas SET estado = 'ANULADA' WHERE id_venta = 11;
UPDATE inventario i
JOIN ventas v        ON v.id_sucursal = i.id_sucursal
JOIN detalle_venta d ON d.id_venta = v.id_venta AND d.id_producto = i.id_producto
SET i.stock = i.stock + d.cantidad
WHERE v.id_venta = 11;

-- Cambios de precio: llenan auditoria_precios. Las ventas ya hechas
-- conservan el precio viejo.
UPDATE productos SET precio_venta =  5100 WHERE id_producto = 1;
UPDATE productos SET precio_venta =  6900 WHERE id_producto = 4;
UPDATE productos SET precio_venta = 11500 WHERE id_producto = 7;

COMMIT;
