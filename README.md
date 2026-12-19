# 01 — E-commerce 3FN, Triggers de Inventario y KPIs

- **Nivel:** Medio
- **Qué hace:** Modela una tienda en línea normalizada en Tercera Forma Normal (3FN) con categorías, productos, clientes, órdenes, detalle de orden y pagos. Incluye triggers automáticos para validar y descontar stock al vender, ajustar cambios de cantidad y reponer inventario ante cancelaciones, además de vistas y consultas de KPIs y cohortes.
- **Conceptos clave:**
  - Diseño relacional 3FN, integridad referencial (`FOREIGN KEY`) y restricciones `CHECK` / `UNIQUE`.
  - Triggers `BEFORE INSERT`, `AFTER INSERT` y `AFTER UPDATE OF estado` con `RAISE(ABORT, ...)`.
  - Vistas de agregación (`vw_resumen_ordenes`, `vw_ventas_por_categoria`).
  - Cálculo de KPIs mensuales (AOV, margen bruto, clientes activos) y matriz de cohortes de retención.
- **Cómo ejecutarlo:**

```bash
cat 01_schema.sql 02_seed.sql 03_queries.sql | sqlite3 :memory:
```
