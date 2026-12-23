-- 030 · Cada rol tiene las secciones que ve: rutinas_roles.secciones ('tareas','stock','guias') y rutinas_roles.mise. Administración ve todo.
-- La base lo exige: sin la sección no se leen ni se escriben sus tablas.

alter table public.rutinas_roles add column if not exists secciones text[] not null default '{tareas,stock,guias}';

create or replace function public.mis_secciones()
returns text[] language sql stable security definer set search_path to '' as $$
  select case when public.soy_admin() then '{tareas,mise,stock,guias,administracion}'::text[]
  else coalesce((
    select array_agg(distinct s) from public.rutinas_roles r
    cross join lateral unnest(r.secciones || case when r.mise then '{mise}'::text[] else '{}'::text[] end) s
    where r.id = any(public.mis_roles())), '{}'::text[]) end
$$;
revoke all on function public.mis_secciones() from public, anon;
grant execute on function public.mis_secciones() to authenticated, service_role;

create or replace function public.entrar_app()
returns jsonb language plpgsql volatile security definer set search_path to '' as $$
declare v_mail text; v_nombre text; v public.accesos;
begin
  select lower(i.email), left(coalesce(i.identity_data->>'full_name', i.identity_data->>'name', ''), 80)
    into v_mail, v_nombre
    from auth.identities i where i.user_id = (select auth.uid()) and i.provider = 'google' limit 1;
  if v_mail is null then return jsonb_build_object('estado', 'denegado', 'roles', '[]'::jsonb, 'secciones', '[]'::jsonb); end if;
  insert into public.accesos (email, nombre, estado) values (v_mail, v_nombre, 'pendiente') on conflict (email) do nothing;
  update public.accesos set nombre = v_nombre where email = v_mail and coalesce(nombre, '') = '' and v_nombre <> '';
  select * into v from public.accesos where email = v_mail;
  return jsonb_build_object('estado', v.estado, 'roles', to_jsonb(v.roles), 'secciones', to_jsonb(public.mis_secciones()));
end $$;

do $$
declare x record; c text;
begin
  -- lo que se usa todos los días: leer y escribir con la sección
  for x in select * from (values ('protocolos_dia', 'tareas'), ('rutinas_marcas', 'tareas'), ('mise_lista', 'mise'),
      ('stock_registros', 'stock'), ('stock_registro_items', 'stock'), ('pedidos_borrador', 'stock')) v(t, s) loop
    execute format('drop policy if exists "con acceso" on public.%I', x.t);
    execute format('drop policy if exists "con la seccion" on public.%I', x.t);
    c := format('%L = any((select public.mis_secciones())::text[])', x.s);
    execute format('create policy "con la seccion" on public.%I as permissive for all to authenticated using (%s) with check (%s)', x.t, c, c);
  end loop;
  -- listas: leer con la sección (cambiarlas sigue siendo de Administración)
  for x in select * from (values ('protocolos_items', 'tareas'), ('protocolos_config', 'tareas'), ('mise_items', 'mise'), ('mise_tareas', 'mise'),
      ('stock_items', 'stock'), ('guias_estado', 'guias')) v(t, s) loop
    execute format('drop policy if exists "leer con acceso" on public.%I', x.t);
    execute format('create policy "leer con acceso" on public.%I as permissive for select to authenticated using (%L = any((select public.mis_secciones())::text[]))', x.t, x.s);
  end loop;
end $$;

-- el estado de la mise se ve en Tareas; escribirlo es de quien hace la mise
drop policy if exists "con acceso" on public.mise_registros;
drop policy if exists "leer con acceso" on public.mise_registros;
drop policy if exists "con la seccion" on public.mise_registros;
create policy "leer con acceso" on public.mise_registros as permissive for select to authenticated using ((select public.mis_secciones())::text[] && '{tareas,mise}'::text[]);
create policy "con la seccion" on public.mise_registros as permissive for all to authenticated
  using ('mise' = any((select public.mis_secciones())::text[])) with check ('mise' = any((select public.mis_secciones())::text[]));

drop policy if exists "leer guias" on public.guias_fichas;
create policy "leer guias" on public.guias_fichas as permissive for select to authenticated using (seccion = 'guia' and 'guias' = any((select public.mis_secciones())::text[]));

insert into public.rutinas_roles (id, nombre, position, mise, secciones)
values ('produccion', 'Producción', (select coalesce(max(position), 0) + 1 from public.rutinas_roles), false, '{stock,guias}')
on conflict (id) do nothing;
