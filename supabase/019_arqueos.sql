-- 019 · Administración: Arqueo de caja (apartado Arqueo de caja)
-- Correr en Supabase → SQL Editor ANTES de subir la versión nueva de administracion/index.html.
--
-- Un arqueo por cierre de caja (puede haber más de uno por día: un turno cada uno).
-- Los totales de ventas ya están en Fudo; acá se guarda el desglose:
-- billetes  = { "2000": 5, "1000": 48, "50": 35, … }               cantidad de billetes/monedas por valor
-- tarjetas  = [{ "tipo": "Visa BPS", "monto": 550, "propina": 50 }, …] monto cobrado (con propina) y su propina
-- propina_efectivo = propina en efectivo del cierre.
-- La propina (tarjetas + efectivo) se suma por semana y se reparte por día entre los que trabajaron.
-- propina_en_caja = true si la propina en efectivo está mezclada con el efectivo contado (se descuenta).
-- Los totales los calcula la app (no se guardan).

create table public.arqueos (
  id bigint generated always as identity not null,
  fecha date not null,
  turno text default 'Día completo',
  responsable text,
  billetes jsonb not null default '{}'::jsonb,
  tarjetas jsonb not null default '[]'::jsonb,
  propina_efectivo numeric not null default 0,
  propina_en_caja boolean not null default false,
  created_at timestamp with time zone not null default now(),
  updated_at timestamp with time zone not null default now(),
  constraint arqueos_pkey primary key (id)
);

create index arqueos_fecha_idx on public.arqueos (fecha desc);

alter table public.arqueos enable row level security;
create policy "acceso publico arqueos" on public.arqueos
  as permissive for all to anon using (true) with check (true);
