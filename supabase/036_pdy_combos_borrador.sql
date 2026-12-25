-- 036 · Administración → Costos PedidosYa → Combos: activo o borrador
-- borrador = true: es una prueba, se muestra abajo, aparte de los activos. Los combos que ya existen quedan activos.
-- La app crea los combos nuevos como borrador. No cambia nada en PedidosYa.

alter table public.pdy_combos add column borrador boolean not null default false;
