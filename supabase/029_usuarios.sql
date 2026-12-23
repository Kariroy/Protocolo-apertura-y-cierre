-- 029 · Usuarios: varios roles por cuenta, solicitudes de acceso y permisos en la base según el rol.
-- accesos.estado: 'activo' | 'pendiente' (pidió entrar) | 'denegado'. roles = ids de rutinas_roles.

alter table public.accesos add column if not exists roles text[] not null default '{}';
alter table public.accesos add column if not exists estado text not null default 'activo' check (estado in ('activo', 'pendiente', 'denegado'));
alter table public.accesos add column if not exists nombre text;
update public.accesos set roles = array[rol] where roles = '{}' and estado = 'activo';
alter table public.accesos alter column rol drop not null, alter column rol drop default;

-- roles de quien está conectado ('{}' = sin acceso)
create or replace function public.mis_roles()
returns text[] language sql stable security definer set search_path to '' as $$
  select coalesce((
    select a.roles from auth.identities i join public.accesos a on a.email = lower(i.email)
    where i.user_id = (select auth.uid()) and i.provider = 'google' and a.estado = 'activo' limit 1), '{}'::text[])
$$;
create or replace function public.soy_admin()
returns boolean language sql stable security definer set search_path to '' as $$
  select 'administracion' = any(public.mis_roles())
$$;
-- null = sin acceso; 'administracion' si lo tiene; si no, el primer rol
create or replace function public.mi_acceso()
returns text language sql stable security definer set search_path to '' as $$
  select case when public.soy_admin() then 'administracion' else (public.mis_roles())[1] end
$$;

-- lo llama la app al entrar: si la cuenta no figura, deja la solicitud. Devuelve { estado, roles }
create or replace function public.entrar_app()
returns jsonb language plpgsql volatile security definer set search_path to '' as $$
declare v_mail text; v_nombre text; v public.accesos;
begin
  select lower(i.email), left(coalesce(i.identity_data->>'full_name', i.identity_data->>'name', ''), 80)
    into v_mail, v_nombre
    from auth.identities i where i.user_id = (select auth.uid()) and i.provider = 'google' limit 1;
  if v_mail is null then return jsonb_build_object('estado', 'denegado', 'roles', '[]'::jsonb); end if;
  insert into public.accesos (email, nombre, estado) values (v_mail, v_nombre, 'pendiente') on conflict (email) do nothing;
  update public.accesos set nombre = v_nombre where email = v_mail and coalesce(nombre, '') = '' and v_nombre <> '';
  select * into v from public.accesos where email = v_mail;
  return jsonb_build_object('estado', v.estado, 'roles', to_jsonb(v.roles));
end $$;

revoke all on function public.mis_roles(), public.soy_admin(), public.mi_acceso(), public.entrar_app() from public, anon;
grant execute on function public.mis_roles(), public.soy_admin(), public.mi_acceso(), public.entrar_app() to authenticated, service_role;

-- siempre queda al menos una cuenta de Administración activa
create or replace function public.accesos_cuidar_admin()
returns trigger language plpgsql security definer set search_path to '' as $$
begin
  if not exists (select 1 from public.accesos where estado = 'activo' and 'administracion' = any(roles)) then
    raise exception 'Tiene que quedar al menos un usuario con Administración';
  end if;
  return null;
end $$;
revoke all on function public.accesos_cuidar_admin() from public, anon, authenticated;
drop trigger if exists accesos_cuidar on public.accesos;
create trigger accesos_cuidar after update or delete on public.accesos for each statement execute function public.accesos_cuidar_admin();

-- la lista de usuarios la maneja solo Administración
grant select, insert, update, delete on public.accesos to authenticated;
drop policy if exists "solo administracion" on public.accesos;
create policy "solo administracion" on public.accesos as permissive for all to authenticated
  using ((select public.soy_admin())) with check ((select public.soy_admin()));

-- plata: solo Administración
do $$
declare t text;
begin
  foreach t in array array['balances', 'balance_gastos', 'balance_proyeccion', 'balance_otros', 'arqueos', 'cierres_mes'] loop
    execute format('drop policy if exists "con acceso" on public.%I', t);
    execute format('drop policy if exists "solo administracion" on public.%I', t);
    execute format('create policy "solo administracion" on public.%I as permissive for all to authenticated using ((select public.soy_admin())) with check ((select public.soy_admin()))', t);
  end loop;
  -- listas y configuración: las ve cualquiera con acceso, las cambia solo Administración
  foreach t in array array['protocolos_items', 'protocolos_config', 'mise_items', 'mise_tareas', 'stock_items', 'guias_estado', 'rutinas_roles'] loop
    execute format('drop policy if exists "con acceso" on public.%I', t);
    execute format('drop policy if exists "leer con acceso" on public.%I', t);
    execute format('drop policy if exists "solo administracion" on public.%I', t);
    execute format('create policy "leer con acceso" on public.%I as permissive for select to authenticated using ((select public.mi_acceso()) is not null)', t);
    execute format('create policy "solo administracion" on public.%I as permissive for all to authenticated using ((select public.soy_admin())) with check ((select public.soy_admin()))', t);
  end loop;
end $$;

-- fichas: Guías la leen todos; Negocio, solo Administración
drop policy if exists "con acceso" on public.guias_fichas;
drop policy if exists "leer guias" on public.guias_fichas;
drop policy if exists "solo administracion" on public.guias_fichas;
create policy "leer guias" on public.guias_fichas as permissive for select to authenticated using (seccion = 'guia' and (select public.mi_acceso()) is not null);
create policy "solo administracion" on public.guias_fichas as permissive for all to authenticated using ((select public.soy_admin())) with check ((select public.soy_admin()));

-- tareas del día: cada uno ve las de sus roles; Encargado además suma tareas sueltas de hoy a cualquier rol
drop policy if exists "con acceso" on public.rutinas;
drop policy if exists "leer las mias" on public.rutinas;
drop policy if exists "encargado sueltas" on public.rutinas;
drop policy if exists "solo administracion" on public.rutinas;
create policy "leer las mias" on public.rutinas as permissive for select to authenticated
  using (rol = any((select public.mis_roles())::text[]) or (fecha is not null and 'encargado' = any((select public.mis_roles())::text[])));
create policy "encargado sueltas" on public.rutinas as permissive for all to authenticated
  using (fecha is not null and 'encargado' = any((select public.mis_roles())::text[]))
  with check (fecha is not null and 'encargado' = any((select public.mis_roles())::text[]));
create policy "solo administracion" on public.rutinas as permissive for all to authenticated using ((select public.soy_admin())) with check ((select public.soy_admin()));
