-- 017 · Administración: los gastos fijos pagados se desmarcan solos al empezar cada mes
-- Correr en Supabase → SQL Editor ANTES de subir la versión nueva de administracion/index.html.
--
-- pagado_mes = mes en que se marcó pagado ('2026-12'). El panel lo muestra tachado solo si es el mes actual
-- (hora de Montevideo); al cambiar de mes aparece sin tachar, sin tocar nada.
-- La columna pagado se sigue llenando igual, pero lo que manda es pagado_mes.

alter table public.balance_gastos add column pagado_mes text;

-- los que hoy están marcados quedan como pagados en el mes actual
update public.balance_gastos
  set pagado_mes = to_char(now() at time zone 'America/Montevideo', 'YYYY-MM')
  where pagado;
