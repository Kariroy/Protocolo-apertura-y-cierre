-- 035 · Administración → "Lista de compras"
-- Una fila por cosa a comprar: qué, para qué, categoría y precio (null = todavía sin buscar).

create table public.compras (
  id bigint generated always as identity not null,
  item text not null,
  para text,
  categoria text,
  precio numeric check (precio > 0),
  created_at timestamp with time zone not null default now(),
  updated_at timestamp with time zone not null default now(),
  constraint compras_pkey primary key (id)
);

alter table public.compras enable row level security;
revoke all on public.compras from anon;
grant select, insert, update, delete on public.compras to authenticated;
create policy "solo administracion" on public.compras as permissive for all to authenticated
  using ((select public.soy_admin())) with check ((select public.soy_admin()));
