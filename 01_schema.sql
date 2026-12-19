-- ============================================================================
-- Proyecto 01: E-commerce 3FN, Control de Inventario con Triggers y KPIs
-- Archivo: 01_schema.sql
-- ============================================================================

PRAGMA foreign_keys = ON;

CREATE TABLE categorias (
    id          INTEGER PRIMARY KEY AUTOINCREMENT,
    nombre      TEXT NOT NULL UNIQUE,
    descripcion TEXT NOT NULL
);

CREATE TABLE productos (
    id              INTEGER PRIMARY KEY AUTOINCREMENT,
    sku             TEXT NOT NULL UNIQUE,
    nombre          TEXT NOT NULL,
    categoria_id    INTEGER NOT NULL REFERENCES categorias(id),
    precio_unitario REAL NOT NULL CHECK (precio_unitario > 0),
    costo_unitario  REAL NOT NULL CHECK (costo_unitario >= 0),
    stock           INTEGER NOT NULL CHECK (stock >= 0),
    activo          INTEGER NOT NULL DEFAULT 1 CHECK (activo IN (0, 1))
);

CREATE TABLE clientes (
    id              INTEGER PRIMARY KEY AUTOINCREMENT,
    nombre          TEXT NOT NULL,
    email           TEXT NOT NULL UNIQUE,
    ciudad          TEXT NOT NULL,
    fecha_registro  TEXT NOT NULL -- Formato YYYY-MM-DD
);

CREATE TABLE ordenes (
    id              INTEGER PRIMARY KEY AUTOINCREMENT,
    cliente_id      INTEGER NOT NULL REFERENCES clientes(id),
    fecha_orden     TEXT NOT NULL, -- Formato YYYY-MM-DD HH:MM:SS
    estado          TEXT NOT NULL CHECK (estado IN ('pendiente', 'pagada', 'enviada', 'entregada', 'cancelada')),
    descuento_monto REAL NOT NULL DEFAULT 0 CHECK (descuento_monto >= 0)
);

CREATE TABLE detalle_orden (
    id                      INTEGER PRIMARY KEY AUTOINCREMENT,
    orden_id                INTEGER NOT NULL REFERENCES ordenes(id) ON DELETE CASCADE,
    producto_id             INTEGER NOT NULL REFERENCES productos(id),
    cantidad                INTEGER NOT NULL CHECK (cantidad > 0),
    precio_unitario_venta   REAL NOT NULL CHECK (precio_unitario_venta > 0),
    UNIQUE (orden_id, producto_id)
);

CREATE TABLE pagos (
    id          INTEGER PRIMARY KEY AUTOINCREMENT,
    orden_id    INTEGER NOT NULL REFERENCES ordenes(id),
    metodo      TEXT NOT NULL CHECK (metodo IN ('tarjeta', 'transferencia', 'paypal', 'efectivo')),
    monto       REAL NOT NULL CHECK (monto > 0),
    fecha_pago  TEXT NOT NULL,
    estado      TEXT NOT NULL CHECK (estado IN ('aprobado', 'rechazado', 'reembolsado'))
);

-- Índices para consultas analíticas y llaves foráneas
CREATE INDEX idx_productos_categoria ON productos(categoria_id);
CREATE INDEX idx_ordenes_cliente_fecha ON ordenes(cliente_id, fecha_orden);
CREATE INDEX idx_ordenes_fecha ON ordenes(fecha_orden);
CREATE INDEX idx_detalle_producto ON detalle_orden(producto_id);
CREATE INDEX idx_pagos_orden ON pagos(orden_id);

-- ============================================================================
-- Triggers de control de inventario
-- ============================================================================

-- 1. Validar que el producto esté activo y tenga stock suficiente antes de vender
CREATE TRIGGER trg_validar_stock_antes_detalle
BEFORE INSERT ON detalle_orden
FOR EACH ROW
BEGIN
    SELECT RAISE(ABORT, 'Producto inexistente o inactivo')
    WHERE NOT EXISTS (
        SELECT 1 FROM productos WHERE id = NEW.producto_id AND activo = 1
    );

    SELECT RAISE(ABORT, 'Stock insuficiente para completar el detalle de orden')
    WHERE (SELECT stock FROM productos WHERE id = NEW.producto_id) < NEW.cantidad;
END;

-- 2. Descontar inventario automáticamente al insertar línea de orden
CREATE TRIGGER trg_descontar_stock_detalle
AFTER INSERT ON detalle_orden
FOR EACH ROW
BEGIN
    UPDATE productos
    SET stock = stock - NEW.cantidad
    WHERE id = NEW.producto_id;
END;

-- 3. Reponer inventario si se cambia el estado de la orden a 'cancelada'
CREATE TRIGGER trg_reponer_stock_cancelacion
AFTER UPDATE OF estado ON ordenes
FOR EACH ROW
WHEN NEW.estado = 'cancelada' AND OLD.estado != 'cancelada'
BEGIN
    UPDATE productos
    SET stock = stock + COALESCE(
        (SELECT d.cantidad
         FROM detalle_orden d
         WHERE d.orden_id = NEW.id AND d.producto_id = productos.id),
        0
    )
    WHERE id IN (SELECT producto_id FROM detalle_orden WHERE orden_id = NEW.id);
END;

-- 4. Ajustar stock si se modifica la cantidad de una línea de orden activa
CREATE TRIGGER trg_ajustar_stock_update_detalle
BEFORE UPDATE OF cantidad ON detalle_orden
FOR EACH ROW
BEGIN
    SELECT RAISE(ABORT, 'Stock insuficiente para incrementar cantidad')
    WHERE (SELECT stock FROM productos WHERE id = NEW.producto_id) + OLD.cantidad < NEW.cantidad;
END;

CREATE TRIGGER trg_aplicar_ajuste_stock_update_detalle
AFTER UPDATE OF cantidad ON detalle_orden
FOR EACH ROW
BEGIN
    UPDATE productos
    SET stock = stock + OLD.cantidad - NEW.cantidad
    WHERE id = NEW.producto_id;
END;

-- ============================================================================
-- Vistas analíticas
-- ============================================================================

CREATE VIEW vw_resumen_ordenes AS
SELECT
    o.id AS orden_id,
    o.fecha_orden,
    o.estado,
    c.id AS cliente_id,
    c.nombre AS cliente,
    c.ciudad,
    COUNT(d.id) AS lineas,
    COALESCE(SUM(d.cantidad), 0) AS unidades_totales,
    ROUND(COALESCE(SUM(d.cantidad * d.precio_unitario_venta), 0), 2) AS subtotal,
    ROUND(o.descuento_monto, 2) AS descuento,
    ROUND(MAX(COALESCE(SUM(d.cantidad * d.precio_unitario_venta), 0) - o.descuento_monto, 0), 2) AS total_neto,
    ROUND(COALESCE(SUM(d.cantidad * p.costo_unitario), 0), 2) AS costo_total,
    ROUND(
        MAX(COALESCE(SUM(d.cantidad * d.precio_unitario_venta), 0) - o.descuento_monto, 0)
        - COALESCE(SUM(d.cantidad * p.costo_unitario), 0),
        2
    ) AS margen_bruto
FROM ordenes o
JOIN clientes c ON c.id = o.cliente_id
LEFT JOIN detalle_orden d ON d.orden_id = o.id
LEFT JOIN productos p ON p.id = d.producto_id
GROUP BY o.id;

CREATE VIEW vw_ventas_por_categoria AS
SELECT
    cat.id AS categoria_id,
    cat.nombre AS categoria,
    COUNT(DISTINCT o.id) AS ordenes_con_categoria,
    COALESCE(SUM(d.cantidad), 0) AS unidades_vendidas,
    ROUND(COALESCE(SUM(d.cantidad * d.precio_unitario_venta), 0), 2) AS ingresos_brutos,
    ROUND(COALESCE(SUM(d.cantidad * p.costo_unitario), 0), 2) AS costo_total,
    ROUND(COALESCE(SUM(d.cantidad * (d.precio_unitario_venta - p.costo_unitario)), 0), 2) AS utilidad_bruta
FROM categorias cat
LEFT JOIN productos p ON p.categoria_id = cat.id
LEFT JOIN detalle_orden d ON d.producto_id = p.id
LEFT JOIN ordenes o ON o.id = d.orden_id AND o.estado != 'cancelada'
GROUP BY cat.id, cat.nombre;
