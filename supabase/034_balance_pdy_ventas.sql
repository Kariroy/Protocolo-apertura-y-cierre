-- 034 · Administración → Balance: ventas de PedidosYa
-- pdy_ventas = venta bruta de PedidosYa de los 7 días hasta la fecha del balance. null = sin cargar (no cuenta en el promedio).
-- La comisión (35 %, la misma de "Costos PedidosYa") y el neto los calcula la app. No suma a los activos: solo se usa en la proyección.

alter table public.balances add column pdy_ventas numeric;
