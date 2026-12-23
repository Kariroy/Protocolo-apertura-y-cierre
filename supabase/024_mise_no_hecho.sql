-- 024 · Mise: marcar ítems de la lista como "no hecho" (✗)
-- Suma la columna y hace que el registro diario (mise_registros.items) también la guarde.
-- No borra ni cambia datos existentes.

alter table public.mise_lista add column if not exists no_hecho boolean not null default false;

create or replace function public.mise_registrar_dia()
 returns trigger
 language plpgsql
 security definer
 set search_path to 'public'
as $function$
declare
  f date := (coalesce(new.created_at, now()) at time zone 'America/Montevideo')::date;
begin
  with filas as (
    select l.*,
           coalesce(l.tipo,
             case when exists (select 1 from mise_tareas t where t.txt = l.txt)
                  then 'tarea' else 'produccion' end) as tipo_ok
    from mise_lista l
    where (l.created_at at time zone 'America/Montevideo')::date = f
  )
  insert into mise_registros (fecha, prod_total, prod_hechas, tareas_total, tareas_hechas, items, updated_at)
  select f,
         count(*) filter (where tipo_ok = 'produccion'),
         count(*) filter (where tipo_ok = 'produccion' and done),
         count(*) filter (where tipo_ok = 'tarea'),
         count(*) filter (where tipo_ok = 'tarea' and done),
         coalesce(jsonb_agg(jsonb_build_object(
           'cat', cat, 'txt', txt, 'done', done, 'tipo', tipo_ok, 'comment', comment, 'no_hecho', no_hecho)
           order by "position"), '[]'::jsonb),
         now()
  from filas
  having count(*) > 0
  on conflict (fecha) do update set
    prod_total    = excluded.prod_total,
    prod_hechas   = excluded.prod_hechas,
    tareas_total  = excluded.tareas_total,
    tareas_hechas = excluded.tareas_hechas,
    items         = excluded.items,
    updated_at    = excluded.updated_at;
  return null;
end;
$function$;
