-- 018 · Administración: % de comisión de tarjeta en la proyección (pestaña Proyección)
-- Correr en Supabase → SQL Editor ANTES de subir la versión nueva de administracion/index.html.
--
-- comision_pct = % que se descuenta de las ventas proyectadas (lo que saca la tarjeta), en % (3 = 3 %).
-- Si una parte se cobra en efectivo, poner el promedio. Arranca en 0.

alter table public.balance_proyeccion add column comision_pct numeric not null default 0;
