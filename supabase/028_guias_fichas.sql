-- 028 · Las fichas de Guías y Negocio viven en la base (antes estaban escritas en guias/index.html).
-- Al editar una ficha hay que actualizar updated_at: así la app sabe que tiene que bajarla de nuevo.
create table if not exists public.guias_fichas (
  seccion text not null check (seccion in ('guia', 'negocio')),
  num text not null,
  nombre text not null,
  categoria text,
  rinde text,
  html text not null,
  position integer not null default 0,
  updated_at timestamptz not null default now(),
  primary key (seccion, num)
);
alter table public.guias_fichas enable row level security;
revoke all on public.guias_fichas from anon;
create policy "con acceso" on public.guias_fichas as permissive for all to authenticated
  using ((select public.mi_acceso()) is not null) with check ((select public.mi_acceso()) is not null);
