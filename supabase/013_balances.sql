-- 013 · Panel de control: Balance semanal (activos, pasivos y tendencia)
-- Correr en Supabase → SQL Editor ANTES de subir la versión nueva de panel/index.html.
--
-- Una fila por fecha (un balance por día; volver a guardar la misma fecha lo reemplaza).
-- activos = [{ "nombre": "Itaú", "monto": 120244.04, "cobrar": false }, …]
--   cobrar = true → plata a cobrar (Fiserv, PedidosYa…): cuenta en el total pero no en el "líquido".
-- pasivos = [{ "nombre": "Proveedor X", "monto": 1800 }, …]
-- Los totales los calcula el panel (no se guardan).

create table public.balances (
  id bigint generated always as identity not null,
  fecha date not null,
  activos jsonb not null default '[]'::jsonb,
  pasivos jsonb not null default '[]'::jsonb,
  nota text,
  created_at timestamp with time zone not null default now(),
  updated_at timestamp with time zone not null default now(),
  constraint balances_pkey primary key (id),
  constraint balances_fecha_key unique (fecha)
);

alter table public.balances enable row level security;
create policy "acceso publico balances" on public.balances
  as permissive for all to anon using (true) with check (true);
