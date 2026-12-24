-- 033 · Puerta de solo lectura a Fudo, para consultar ventas, productos, gastos y medios de pago desde la base.
-- La llave se genera acá y queda en Vault: la usa fudo.pedir() y la valida /api/fudo-consulta (Cloudflare), donde están las claves de Fudo.
-- El esquema "fudo" no está publicado en la API: solo se usa desde el SQL Editor o con el conector de Supabase.
-- Cortar el acceso: delete from vault.secrets where name = 'fudo_puerta';

create extension if not exists http with schema extensions;

select vault.create_secret(encode(extensions.gen_random_bytes(32), 'hex'), 'fudo_puerta', 'Llave de /api/fudo-consulta (solo lectura)')
where not exists (select 1 from vault.secrets where name = 'fudo_puerta');

-- la llama Cloudflare para validar la llave: solo contesta sí o no
create or replace function public.fudo_puerta_ok(llave text)
 returns boolean language sql stable security definer set search_path to ''
as $$ select exists (select 1 from vault.decrypted_secrets where name = 'fudo_puerta' and decrypted_secret = llave) $$;
revoke all on function public.fudo_puerta_ok(text) from public, authenticated;
grant execute on function public.fudo_puerta_ok(text) to anon;

create schema if not exists fudo;
revoke all on schema fudo from public, anon, authenticated;

-- select fudo.pedir('products', '{"fields[product]":"name,price"}')
create or replace function fudo.pedir(ruta text, params jsonb default '{}'::jsonb)
 returns jsonb language plpgsql set search_path to ''
as $$
declare k text; r extensions.http_response;
begin
  select decrypted_secret into k from vault.decrypted_secrets where name = 'fudo_puerta';
  if k is null then raise exception 'No hay llave: el acceso a Fudo está cortado'; end if;
  perform extensions.http_set_curlopt('CURLOPT_TIMEOUT_MS', '60000');
  r := extensions.http(('GET',
    'https://protocolo-apertura-y-cierre.pages.dev/api/fudo-consulta?' || extensions.urlencode(params || jsonb_build_object('ruta', ruta)),
    array[extensions.http_header('X-Puerta', k)], null, null)::extensions.http_request);
  if r.status <> 200 then raise exception 'Fudo: % %', r.status, left(r.content, 300); end if;
  return r.content::jsonb;
end $$;

-- select * from fudo.ventas_dia('2026-12-01', '2026-12-23') → ventas cerradas por día (fecha de cierre, hora de Montevideo)
create or replace function fudo.ventas_dia(desde date, hasta date)
 returns table (dia date, ventas bigint, total numeric) language sql set search_path to ''
as $$
  select ((x->'attributes'->>'closedAt')::timestamptz at time zone 'America/Montevideo')::date,
         count(*) filter (where (x->'attributes'->>'total')::numeric > 0), sum((x->'attributes'->>'total')::numeric)
  from jsonb_array_elements(fudo.pedir('sales', jsonb_build_object(
    'filter[closedAt]', 'and(gte.' || desde || 'T03:00:00Z,lt.' || (hasta + 1) || 'T03:00:00Z)',
    'filter[saleState]', 'in.(CLOSED)'))->'data') x
  group by 1 order by 1 desc
$$;

revoke all on all functions in schema fudo from public, anon, authenticated;
