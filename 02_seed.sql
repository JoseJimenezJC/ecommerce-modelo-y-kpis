-- ============================================================================
-- Proyecto 01: E-commerce 3FN, Control de Inventario con Triggers y KPIs
-- Archivo: 02_seed.sql
-- ============================================================================

INSERT INTO categorias (nombre, descripcion) VALUES
('Electrónica', 'Dispositivos y accesorios tecnológicos'),
('Hogar', 'Artículos para cocina, descanso e iluminación'),
('Deportes', 'Equipamiento deportivo y entrenamiento'),
('Libros', 'Literatura técnica y de negocios');

INSERT INTO productos (sku, nombre, categoria_id, precio_unitario, costo_unitario, stock, activo) VALUES
('ELEC-001', 'Audífonos Bluetooth ANC',      1, 1299.00,  720.00, 40, 1),
('ELEC-002', 'Teclado Mecánico 75%',          1, 1850.00, 1050.00, 25, 1),
('ELEC-003', 'Hub USB-C 7 en 1',              1,  680.00,  340.00, 60, 1),
('HOG-001',  'Lámpara LED Escritorio',        2,  540.00,  260.00, 35, 1),
('HOG-002',  'Cafetera Prensa Francesa 1L',   2,  490.00,  230.00, 30, 1),
('DEP-001',  'Tapete Yoga Antideslizante',    3,  420.00,  190.00, 50, 1),
('DEP-002',  'Botella Térmica Acero 750ml',   3,  350.00,  150.00, 70, 1),
('LIB-001',  'SQL Práctico Avanzado',         4,  590.00,  250.00, 45, 1),
('LIB-002',  'Arquitectura de Datos Moderna', 4,  650.00,  290.00, 30, 1),
('ELEC-004', 'Mouse Ergonómico Inalámbrico',  1,  790.00,  410.00, 35, 1);

INSERT INTO clientes (nombre, email, ciudad, fecha_registro) VALUES
('Ana López',       'ana.lopez@correo.com',     'CDMX',        '2025-01-05'),
('Carlos Méndez',   'carlos.m@correo.com',      'Monterrey',   '2025-01-12'),
('Lucía Torres',    'lucia.t@correo.com',       'Guadalajara', '2025-01-20'),
('Miguel Ramírez',  'miguel.r@correo.com',      'Puebla',      '2025-02-03'),
('Sofía Herrera',   'sofia.h@correo.com',       'CDMX',        '2025-02-14'),
('Diego Vargas',    'diego.v@correo.com',       'Querétaro',   '2025-02-22'),
('Elena Castro',    'elena.c@correo.com',       'Monterrey',   '2025-03-04'),
('Javier Morales',  'javier.m@correo.com',      'Mérida',      '2025-03-15');

-- Órdenes distribuidas entre enero y abril 2025 para análisis de cohortes
INSERT INTO ordenes (cliente_id, fecha_orden, estado, descuento_monto) VALUES
(1, '2025-01-06 10:15:00', 'entregada', 100.00), -- Orden 1 (Cohorte 2025-01, mes 0)
(2, '2025-01-14 16:40:00', 'entregada',   0.00), -- Orden 2 (Cohorte 2025-01, mes 0)
(3, '2025-01-22 11:05:00', 'entregada',  50.00), -- Orden 3 (Cohorte 2025-01, mes 0)
(1, '2025-02-08 09:30:00', 'entregada',   0.00), -- Orden 4 (Cohorte 2025-01, mes 1)
(2, '2025-02-19 19:10:00', 'pagada',      0.00), -- Orden 5 (Luego será cancelada para reponer stock)
(4, '2025-02-05 14:20:00', 'entregada',  80.00), -- Orden 6 (Cohorte 2025-02, mes 0)
(5, '2025-02-15 18:00:00', 'entregada',   0.00), -- Orden 7 (Cohorte 2025-02, mes 0)
(6, '2025-02-24 12:45:00', 'entregada',   0.00), -- Orden 8 (Cohorte 2025-02, mes 0)
(1, '2025-03-10 15:10:00', 'entregada', 150.00), -- Orden 9 (Cohorte 2025-01, mes 2)
(3, '2025-03-12 13:00:00', 'entregada',   0.00), -- Orden 10 (Cohorte 2025-01, mes 2)
(5, '2025-03-18 17:30:00', 'entregada',  40.00), -- Orden 11 (Cohorte 2025-02, mes 1)
(7, '2025-03-06 10:00:00', 'entregada',   0.00), -- Orden 12 (Cohorte 2025-03, mes 0)
(8, '2025-03-19 20:15:00', 'pagada',      0.00), -- Orden 13 (Cohorte 2025-03, mes 0)
(4, '2025-04-02 11:25:00', 'enviada',     0.00), -- Orden 14 (Cohorte 2025-02, mes 2)
(7, '2025-04-08 09:50:00', 'pagada',     50.00), -- Orden 15 (Cohorte 2025-03, mes 1)
(1, '2025-04-12 16:05:00', 'pendiente',   0.00); -- Orden 16 (Cohorte 2025-01, mes 3)

-- Detalle de órdenes (dispara trg_validar_stock_antes_detalle y trg_descontar_stock_detalle)
INSERT INTO detalle_orden (orden_id, producto_id, cantidad, precio_unitario_venta) VALUES
(1,  1, 1, 1299.00),
(1,  3, 1,  680.00),
(2,  2, 1, 1850.00),
(2,  8, 1,  590.00),
(3,  4, 2,  540.00),
(4,  6, 1,  420.00),
(4,  7, 2,  350.00),
(5,  2, 3, 1850.00), -- Se descontará y luego se repondrá al cancelar orden 5
(6,  1, 1, 1299.00),
(6, 10, 1,  790.00),
(7,  5, 1,  490.00),
(7,  9, 1,  650.00),
(8,  3, 2,  680.00),
(9,  2, 1, 1850.00),
(9, 10, 1,  790.00),
(10, 8, 2,  590.00),
(11, 1, 1, 1299.00),
(12, 4, 1,  540.00),
(12, 5, 1,  490.00),
(13, 6, 2,  420.00),
(13, 7, 2,  350.00),
(14, 9, 2,  650.00),
(15, 3, 1,  680.00),
(15, 8, 1,  590.00),
(16, 7, 1,  350.00);

-- Cancelar orden 5 después de insertar su detalle para verificar reposición de stock
UPDATE ordenes SET estado = 'cancelada' WHERE id = 5;

-- Pagos asociados
INSERT INTO pagos (orden_id, metodo, monto, fecha_pago, estado) VALUES
(1,  'tarjeta',       1879.00, '2025-01-06 10:16:00', 'aprobado'),
(2,  'transferencia', 2440.00, '2025-01-14 16:45:00', 'aprobado'),
(3,  'paypal',        1030.00, '2025-01-22 11:06:00', 'aprobado'),
(4,  'tarjeta',       1120.00, '2025-02-08 09:31:00', 'aprobado'),
(5,  'tarjeta',       5550.00, '2025-02-19 19:11:00', 'reembolsado'),
(6,  'tarjeta',       2009.00, '2025-02-05 14:22:00', 'aprobado'),
(7,  'efectivo',      1140.00, '2025-02-15 18:05:00', 'aprobado'),
(8,  'paypal',        1360.00, '2025-02-24 12:46:00', 'aprobado'),
(9,  'tarjeta',       2490.00, '2025-03-10 15:12:00', 'aprobado'),
(10, 'transferencia', 1180.00, '2025-03-12 13:10:00', 'aprobado'),
(11, 'tarjeta',       1259.00, '2025-03-18 17:32:00', 'aprobado'),
(12, 'paypal',        1030.00, '2025-03-06 10:02:00', 'aprobado'),
(13, 'tarjeta',       1540.00, '2025-03-19 20:17:00', 'aprobado'),
(14, 'transferencia', 1300.00, '2025-04-02 11:30:00', 'aprobado'),
(15, 'tarjeta',       1220.00, '2025-04-08 09:52:00', 'aprobado');
