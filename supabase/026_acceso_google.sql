-- 026 · Entrar con Google. Quién tiene acceso: tabla accesos (correo → rol). mi_acceso() dice el rol de quien está conectado.
-- Los correos se cargan directo en la base, no acá (este repositorio es público):
--   insert into public.accesos (email, rol) values ('correo@gmail.com', 'administracion');
-- Suma reglas para cuentas con acceso; las abiertas para "anon" se sacan en 027.

create table if not exists public.accesos (
  email text primary key check (email = lower(email)),
  rol text not null default 'administracion',
  creado timestamptz not null default now()
);
alter table public.accesos enable row level security;
revoke all on public.accesos from anon, authenticated;

-- solo cuenta la identidad de Google (el correo lo verificó Google)
create or replace function public.mi_acceso()
returns text language sql stable security definer set search_path to '' as $$
  select a.rol
  from auth.identities i
  join public.accesos a on a.email = lower(i.email)
  where i.user_id = (select auth.uid()) and i.provider = 'google'
  limit 1
$$;
revoke all on function public.mi_acceso() from public, anon;
grant execute on function public.mi_acceso() to authenticated, service_role;

do $$
declare t text;
begin
  for t in select tablename from pg_tables where schemaname = 'public' and tablename not in ('accesos', 'notas_prueba')
  loop
    execute format('create policy "con acceso" on public.%I as permissive for all to authenticated using ((select public.mi_acceso()) is not null) with check ((select public.mi_acceso()) is not null)', t);
  end loop;
end $$;
