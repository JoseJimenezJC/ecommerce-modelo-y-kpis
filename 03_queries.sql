-- ============================================================================
-- Proyecto 01: E-commerce 3FN, Control de Inventario con Triggers y KPIs
-- Archivo: 03_queries.sql
-- ============================================================================

.headers on
.mode column

-- 1. Resumen de órdenes (vista 3FN con subtotal, descuento, total y margen)
SELECT '=== 1. RESUMEN DE ÓRDENES ===' AS seccion;
SELECT
    orden_id,
    substr(fecha_orden, 1, 10) AS fecha,
    estado,
    cliente,
    unidades_totales AS uds,
    subtotal,
    descuento,
    total_neto,
    margen_bruto
FROM vw_resumen_ordenes
ORDER BY orden_id;

-- 2. Desempeño por categoría (excluyendo órdenes canceladas)
SELECT '=== 2. VENTAS Y MARGEN POR CATEGORÍA ===' AS seccion;
SELECT
    categoria,
    ordenes_con_categoria AS ordenes,
    unidades_vendidas,
    ingresos_brutos,
    utilidad_bruta,
    ROUND(100.0 * utilidad_bruta / NULLIF(ingresos_brutos, 0), 2) AS margen_pct
FROM vw_ventas_por_categoria
ORDER BY ingresos_brutos DESC;

-- 3. Top productos vendidos y stock actual (verificando efecto de triggers)
SELECT '=== 3. PRODUCTOS: VENDIDOS VS STOCK ACTUAL ===' AS seccion;
SELECT
    p.sku,
    p.nombre,
    COALESCE(SUM(CASE WHEN o.estado != 'cancelada' THEN d.cantidad ELSE 0 END), 0) AS uds_vendidas,
    p.stock AS stock_actual,
    ROUND(COALESCE(SUM(CASE WHEN o.estado != 'cancelada' THEN d.cantidad * d.precio_unitario_venta ELSE 0 END), 0), 2) AS venta_total
FROM productos p
LEFT JOIN detalle_orden d ON d.producto_id = p.id
LEFT JOIN ordenes o ON o.id = d.orden_id
GROUP BY p.id, p.sku, p.nombre, p.stock
ORDER BY uds_vendidas DESC, venta_total DESC;

-- 4. KPIs mensuales: ingresos, órdenes válidas, ticket promedio (AOV) y clientes activos
SELECT '=== 4. KPIS MENSUALES ===' AS seccion;
SELECT
    strftime('%Y-%m', fecha_orden) AS mes,
    COUNT(*) AS total_ordenes,
    COUNT(DISTINCT cliente_id) AS clientes_unicos,
    ROUND(SUM(total_neto), 2) AS ingresos_netos,
    ROUND(AVG(total_neto), 2) AS ticket_promedio_aov,
    ROUND(SUM(margen_bruto), 2) AS margen_total
FROM vw_resumen_ordenes
WHERE estado != 'cancelada'
GROUP BY strftime('%Y-%m', fecha_orden)
ORDER BY mes;

-- 5. Análisis de cohortes: mes de registro vs mes relativo de recompra (Mes 0, 1, 2, 3)
SELECT '=== 5. ANÁLISIS DE COHORTES DE RETENCIÓN ===' AS seccion;
WITH cohorte_cliente AS (
    SELECT
        id AS cliente_id,
        strftime('%Y-%m', fecha_registro) AS cohorte,
        CAST(strftime('%Y', fecha_registro) AS INTEGER) * 12
            + CAST(strftime('%m', fecha_registro) AS INTEGER) AS mes_reg_abs
    FROM clientes
),
tamano_cohorte AS (
    SELECT cohorte, COUNT(*) AS clientes_cohorte
    FROM cohorte_cliente
    GROUP BY cohorte
),
actividad AS (
    SELECT DISTINCT
        cc.cohorte,
        (CAST(strftime('%Y', o.fecha_orden) AS INTEGER) * 12
            + CAST(strftime('%m', o.fecha_orden) AS INTEGER)) - cc.mes_reg_abs AS mes_indice,
        o.cliente_id
    FROM ordenes o
    JOIN cohorte_cliente cc ON cc.cliente_id = o.cliente_id
    WHERE o.estado != 'cancelada'
)
SELECT
    a.cohorte,
    tc.clientes_cohorte AS tamano,
    COUNT(DISTINCT CASE WHEN a.mes_indice = 0 THEN a.cliente_id END) AS mes_0,
    COUNT(DISTINCT CASE WHEN a.mes_indice = 1 THEN a.cliente_id END) AS mes_1,
    COUNT(DISTINCT CASE WHEN a.mes_indice = 2 THEN a.cliente_id END) AS mes_2,
    COUNT(DISTINCT CASE WHEN a.mes_indice = 3 THEN a.cliente_id END) AS mes_3,
    ROUND(
        100.0 * COUNT(DISTINCT CASE WHEN a.mes_indice = 1 THEN a.cliente_id END) / tc.clientes_cohorte,
        1
    ) AS retencion_m1_pct
FROM actividad a
JOIN tamano_cohorte tc ON tc.cohorte = a.cohorte
GROUP BY a.cohorte, tc.clientes_cohorte
ORDER BY a.cohorte;

-- 6. CLV (Customer Lifetime Value) y frecuencia de compra por cliente
SELECT '=== 6. CLV Y FRECUENCIA POR CLIENTE ===' AS seccion;
SELECT
    c.nombre,
    c.ciudad,
    c.fecha_registro,
    COUNT(v.orden_id) AS ordenes_validas,
    ROUND(COALESCE(SUM(v.total_neto), 0), 2) AS clv_total,
    ROUND(COALESCE(AVG(v.total_neto), 0), 2) AS gasto_promedio
FROM clientes c
LEFT JOIN vw_resumen_ordenes v ON v.cliente_id = c.id AND v.estado != 'cancelada'
GROUP BY c.id, c.nombre, c.ciudad, c.fecha_registro
ORDER BY clv_total DESC;

-- Prueba opcional de bloqueo por stock insuficiente (descomentar para verificar trigger):
-- INSERT INTO detalle_orden (orden_id, producto_id, cantidad, precio_unitario_venta)
-- VALUES (16, 2, 999, 1850.00);
