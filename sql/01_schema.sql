-- =====================================================================
-- Proyecto Final - Bases de Datos (Universidad del Norte)
-- Sistema de Inventario y Ventas para Minimarkets
-- Archivo : sql/01_schema.sql
-- Rol #1  : Modelo de datos (tablas, llaves y restricciones)
-- Motor   : MySQL 8.0 (InnoDB, utf8mb4)
-- =====================================================================
-- Este script se ejecuta PRIMERO desde /docker-entrypoint-initdb.d.
-- Crea la base de datos y las 12 tablas. No crea funciones,
-- procedimientos, vistas, triggers ni datos (eso va en los archivos
-- 02 a 06).
--
-- NOTA (rol 4): se agregó "IF NOT EXISTS" al CREATE DATABASE original.
-- El contenedor de MySQL ya crea la base "minimarket" automáticamente
-- (variable MYSQL_DATABASE en docker-compose.yml) y le da permisos ahí
-- mismo al usuario de la app (proyecto_user) sobre esa base. Sin
-- "IF NOT EXISTS", este CREATE DATABASE fallaría porque la base ya
-- existiría cuando corre este script. Con "IF NOT EXISTS" no pasa nada
-- si ya existe, y el script sigue siendo válido para correrlo también
-- por fuera de Docker. El resto del script queda igual a como lo
-- mandó el rol 1.
-- =====================================================================

CREATE DATABASE IF NOT EXISTS minimarket
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_unicode_ci;

USE minimarket;

-- ---------------------------------------------------------------------
-- 1. SUCURSALES: cada punto de venta del negocio
-- ---------------------------------------------------------------------
CREATE TABLE sucursales (
  id_sucursal   INT UNSIGNED  NOT NULL AUTO_INCREMENT,
  nombre        VARCHAR(80)   NOT NULL,
  direccion     VARCHAR(150)  NOT NULL,
  telefono      VARCHAR(20)   NULL,
  activa        BOOLEAN       NOT NULL DEFAULT TRUE,
  CONSTRAINT pk_sucursales PRIMARY KEY (id_sucursal),
  CONSTRAINT uq_sucursales_nombre UNIQUE (nombre)
) ENGINE = InnoDB;

-- ---------------------------------------------------------------------
-- 2. CATEGORIAS: clasificación de productos (lácteos, aseo, bebidas...)
-- ---------------------------------------------------------------------
CREATE TABLE categorias (
  id_categoria  INT UNSIGNED  NOT NULL AUTO_INCREMENT,
  nombre        VARCHAR(60)   NOT NULL,
  descripcion   VARCHAR(200)  NULL,
  CONSTRAINT pk_categorias PRIMARY KEY (id_categoria),
  CONSTRAINT uq_categorias_nombre UNIQUE (nombre)
) ENGINE = InnoDB;

-- ---------------------------------------------------------------------
-- 3. PROVEEDORES: empresas que surten los productos
-- ---------------------------------------------------------------------
CREATE TABLE proveedores (
  id_proveedor  INT UNSIGNED  NOT NULL AUTO_INCREMENT,
  nit           VARCHAR(20)   NOT NULL,
  razon_social  VARCHAR(120)  NOT NULL,
  telefono      VARCHAR(20)   NULL,
  email         VARCHAR(120)  NULL,
  activo        BOOLEAN       NOT NULL DEFAULT TRUE,
  CONSTRAINT pk_proveedores PRIMARY KEY (id_proveedor),
  CONSTRAINT uq_proveedores_nit UNIQUE (nit)
) ENGINE = InnoDB;

-- ---------------------------------------------------------------------
-- 4. PRODUCTOS: catálogo general (igual para todas las sucursales).
--    El stock NO va aquí: depende de la sucursal (ver INVENTARIO).
-- ---------------------------------------------------------------------
CREATE TABLE productos (
  id_producto    INT UNSIGNED   NOT NULL AUTO_INCREMENT,
  codigo_barras  VARCHAR(20)    NOT NULL,
  nombre         VARCHAR(120)   NOT NULL,
  id_categoria   INT UNSIGNED   NOT NULL,
  precio_venta   DECIMAL(12,2)  NOT NULL,
  activo         BOOLEAN        NOT NULL DEFAULT TRUE,
  CONSTRAINT pk_productos PRIMARY KEY (id_producto),
  CONSTRAINT uq_productos_codigo UNIQUE (codigo_barras),
  CONSTRAINT fk_productos_categoria FOREIGN KEY (id_categoria)
    REFERENCES categorias (id_categoria)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT ck_productos_precio CHECK (precio_venta > 0)
) ENGINE = InnoDB;

-- ---------------------------------------------------------------------
-- 5. INVENTARIO: existencias de cada producto en cada sucursal
--    (entidad asociativa SUCURSAL N:M PRODUCTO)
-- ---------------------------------------------------------------------
CREATE TABLE inventario (
  id_sucursal    INT UNSIGNED  NOT NULL,
  id_producto    INT UNSIGNED  NOT NULL,
  stock          INT           NOT NULL DEFAULT 0,
  stock_minimo   INT           NOT NULL DEFAULT 5,
  CONSTRAINT pk_inventario PRIMARY KEY (id_sucursal, id_producto),
  CONSTRAINT fk_inventario_sucursal FOREIGN KEY (id_sucursal)
    REFERENCES sucursales (id_sucursal)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_inventario_producto FOREIGN KEY (id_producto)
    REFERENCES productos (id_producto)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT ck_inventario_stock   CHECK (stock >= 0),
  CONSTRAINT ck_inventario_minimo  CHECK (stock_minimo >= 0)
) ENGINE = InnoDB;

-- ---------------------------------------------------------------------
-- 6. CLIENTES: compradores registrados (la venta puede no tener cliente:
--    "consumidor final")
-- ---------------------------------------------------------------------
CREATE TABLE clientes (
  id_cliente      INT UNSIGNED  NOT NULL AUTO_INCREMENT,
  documento       VARCHAR(20)   NOT NULL,
  nombres         VARCHAR(60)   NOT NULL,
  apellidos       VARCHAR(60)   NOT NULL,
  telefono        VARCHAR(20)   NULL,
  email           VARCHAR(120)  NULL,
  fecha_registro  DATE          NOT NULL DEFAULT (CURRENT_DATE),
  CONSTRAINT pk_clientes PRIMARY KEY (id_cliente),
  CONSTRAINT uq_clientes_documento UNIQUE (documento)
) ENGINE = InnoDB;

-- ---------------------------------------------------------------------
-- 7. EMPLEADOS: personal de cada sucursal
-- ---------------------------------------------------------------------
CREATE TABLE empleados (
  id_empleado    INT UNSIGNED  NOT NULL AUTO_INCREMENT,
  documento      VARCHAR(20)   NOT NULL,
  nombres        VARCHAR(60)   NOT NULL,
  apellidos      VARCHAR(60)   NOT NULL,
  cargo          ENUM('CAJERO','BODEGUERO','ADMINISTRADOR') NOT NULL,
  id_sucursal    INT UNSIGNED  NOT NULL,
  fecha_ingreso  DATE          NOT NULL,
  activo         BOOLEAN       NOT NULL DEFAULT TRUE,
  CONSTRAINT pk_empleados PRIMARY KEY (id_empleado),
  CONSTRAINT uq_empleados_documento UNIQUE (documento),
  CONSTRAINT fk_empleados_sucursal FOREIGN KEY (id_sucursal)
    REFERENCES sucursales (id_sucursal)
    ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE = InnoDB;

-- ---------------------------------------------------------------------
-- 8. VENTAS: encabezado de cada venta (factura)
--    total: lo mantiene un trigger (rol #3) a partir de DETALLE_VENTA.
--    id_sucursal se guarda aparte del empleado porque un empleado
--    puede cubrir turnos en otra sucursal.
-- ---------------------------------------------------------------------
CREATE TABLE ventas (
  id_venta      INT UNSIGNED   NOT NULL AUTO_INCREMENT,
  fecha         DATETIME       NOT NULL DEFAULT CURRENT_TIMESTAMP,
  id_sucursal   INT UNSIGNED   NOT NULL,
  id_empleado   INT UNSIGNED   NOT NULL,
  id_cliente    INT UNSIGNED   NULL,
  metodo_pago   ENUM('EFECTIVO','TARJETA','TRANSFERENCIA','QR') NOT NULL,
  total         DECIMAL(12,2)  NOT NULL DEFAULT 0,
  estado        ENUM('COMPLETADA','ANULADA') NOT NULL DEFAULT 'COMPLETADA',
  CONSTRAINT pk_ventas PRIMARY KEY (id_venta),
  CONSTRAINT fk_ventas_sucursal FOREIGN KEY (id_sucursal)
    REFERENCES sucursales (id_sucursal)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_ventas_empleado FOREIGN KEY (id_empleado)
    REFERENCES empleados (id_empleado)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_ventas_cliente FOREIGN KEY (id_cliente)
    REFERENCES clientes (id_cliente)
    ON UPDATE CASCADE ON DELETE SET NULL,
  CONSTRAINT ck_ventas_total CHECK (total >= 0)
) ENGINE = InnoDB;

-- ---------------------------------------------------------------------
-- 9. DETALLE_VENTA: productos vendidos en cada venta
--    precio_unitario es el precio AL MOMENTO de la venta (histórico),
--    no una copia redundante de productos.precio_venta.
-- ---------------------------------------------------------------------
CREATE TABLE detalle_venta (
  id_venta         INT UNSIGNED   NOT NULL,
  id_producto      INT UNSIGNED   NOT NULL,
  cantidad         INT            NOT NULL,
  precio_unitario  DECIMAL(12,2)  NOT NULL,
  CONSTRAINT pk_detalle_venta PRIMARY KEY (id_venta, id_producto),
  CONSTRAINT fk_dventa_venta FOREIGN KEY (id_venta)
    REFERENCES ventas (id_venta)
    ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT fk_dventa_producto FOREIGN KEY (id_producto)
    REFERENCES productos (id_producto)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT ck_dventa_cantidad CHECK (cantidad > 0),
  CONSTRAINT ck_dventa_precio   CHECK (precio_unitario > 0)
) ENGINE = InnoDB;

-- ---------------------------------------------------------------------
-- 10. COMPRAS: pedidos recibidos de proveedores (entrada de mercancía)
-- ---------------------------------------------------------------------
CREATE TABLE compras (
  id_compra     INT UNSIGNED   NOT NULL AUTO_INCREMENT,
  fecha         DATETIME       NOT NULL DEFAULT CURRENT_TIMESTAMP,
  id_proveedor  INT UNSIGNED   NOT NULL,
  id_sucursal   INT UNSIGNED   NOT NULL,
  id_empleado   INT UNSIGNED   NOT NULL,
  total         DECIMAL(12,2)  NOT NULL DEFAULT 0,
  CONSTRAINT pk_compras PRIMARY KEY (id_compra),
  CONSTRAINT fk_compras_proveedor FOREIGN KEY (id_proveedor)
    REFERENCES proveedores (id_proveedor)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_compras_sucursal FOREIGN KEY (id_sucursal)
    REFERENCES sucursales (id_sucursal)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_compras_empleado FOREIGN KEY (id_empleado)
    REFERENCES empleados (id_empleado)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT ck_compras_total CHECK (total >= 0)
) ENGINE = InnoDB;

-- ---------------------------------------------------------------------
-- 11. DETALLE_COMPRA: productos recibidos en cada compra
--     costo_unitario: lo que cobró el proveedor en ESA compra.
-- ---------------------------------------------------------------------
CREATE TABLE detalle_compra (
  id_compra       INT UNSIGNED   NOT NULL,
  id_producto     INT UNSIGNED   NOT NULL,
  cantidad        INT            NOT NULL,
  costo_unitario  DECIMAL(12,2)  NOT NULL,
  CONSTRAINT pk_detalle_compra PRIMARY KEY (id_compra, id_producto),
  CONSTRAINT fk_dcompra_compra FOREIGN KEY (id_compra)
    REFERENCES compras (id_compra)
    ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT fk_dcompra_producto FOREIGN KEY (id_producto)
    REFERENCES productos (id_producto)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT ck_dcompra_cantidad CHECK (cantidad > 0),
  CONSTRAINT ck_dcompra_costo    CHECK (costo_unitario > 0)
) ENGINE = InnoDB;

-- ---------------------------------------------------------------------
-- 12. AUDITORIA_PRECIOS: historial de cambios de precio de venta.
--     La llena un trigger AFTER UPDATE sobre productos (rol #3).
-- ---------------------------------------------------------------------
CREATE TABLE auditoria_precios (
  id_auditoria     INT UNSIGNED   NOT NULL AUTO_INCREMENT,
  id_producto      INT UNSIGNED   NOT NULL,
  precio_anterior  DECIMAL(12,2)  NOT NULL,
  precio_nuevo     DECIMAL(12,2)  NOT NULL,
  fecha_cambio     DATETIME       NOT NULL DEFAULT CURRENT_TIMESTAMP,
  usuario_bd       VARCHAR(100)   NOT NULL,
  CONSTRAINT pk_auditoria_precios PRIMARY KEY (id_auditoria),
  CONSTRAINT fk_auditoria_producto FOREIGN KEY (id_producto)
    REFERENCES productos (id_producto)
    ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE = InnoDB;

-- ---------------------------------------------------------------------
-- Índices para las consultas más frecuentes (reportes por fecha)
-- ---------------------------------------------------------------------
CREATE INDEX ix_ventas_fecha  ON ventas  (fecha);
CREATE INDEX ix_compras_fecha ON compras (fecha);
