-- 027 · Cierra la base: se sacan las reglas abiertas a anon/public. Quedan solo las de cuentas con acceso.
do $$
declare p record;
begin
  for p in select tablename, policyname from pg_policies where schemaname = 'public' and (roles && array['anon','public']::name[])
  loop
    execute format('drop policy %I on public.%I', p.policyname, p.tablename);
  end loop;
end $$;
revoke all on all tables in schema public from anon;
