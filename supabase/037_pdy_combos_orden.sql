-- 037 · Administración → Costos PedidosYa → Combos: orden a mano (arrastrando el #)
-- orden = número con decimales: al mover un combo queda entre el de arriba y el de abajo, y se guarda solo esa fila.
-- Los que ya existen quedan como estaban; uno nuevo va al final (la hora en que se creó).

alter table public.pdy_combos add column orden double precision not null default extract(epoch from now());
update public.pdy_combos set orden = id;
