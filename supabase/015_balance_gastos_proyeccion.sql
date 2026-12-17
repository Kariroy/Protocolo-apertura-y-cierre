-- 015 · Panel de control: gastos fijos del mes y proyección a fin de mes (pestaña Balance)
-- Correr en Supabase → SQL Editor ANTES de subir la versión nueva de panel/index.html.

-- Gastos fijos del mes: lista editable con casilla "Pagado".
-- "Nuevo mes" en el panel pone pagado = false en todas las filas.
create table public.balance_gastos (
  id bigint generated always as identity not null,
  position integer not null default 0,
  concepto text not null,
  monto numeric not null default 0,      -- monto mensual
  pagado boolean not null default false,
  updated_at timestamp with time zone not null default now(),
  constraint balance_gastos_pkey primary key (id)
);

-- Datos de la proyección: una sola fila (id = 1).
-- recorte_pct y costo_pct en porcentaje (20 = 20 %). colchon null = usar el total mensual de gastos fijos.
create table public.balance_proyeccion (
  id integer not null default 1,
  ventas_30 numeric not null default 0,   -- ventas de los últimos 30 días (de Fudo)
  recorte_pct numeric not null default 20,
  costo_pct numeric not null default 30,
  colchon numeric,
  updated_at timestamp with time zone not null default now(),
  constraint balance_proyeccion_pkey primary key (id),
  constraint balance_proyeccion_una_fila check (id = 1)
);

alter table public.balance_gastos enable row level security;
alter table public.balance_proyeccion enable row level security;
create policy "acceso publico balance_gastos" on public.balance_gastos
  as permissive for all to anon using (true) with check (true);
create policy "acceso publico balance_proyeccion" on public.balance_proyeccion
  as permissive for all to anon using (true) with check (true);

-- Datos iniciales (los de la planilla "Flujo de caja")
insert into public.balance_proyeccion (id) values (1);
insert into public.balance_gastos (position, concepto, monto) values
  (1,  'Sueldo Aurelio', 35000),
  (2,  'Juli producción', 2000),
  (3,  'Sueldo Flor', 5000),
  (4,  'Publicidad Instagram', 6000),
  (5,  'Publicidad Maps', 6000),
  (6,  'Canva', 216.39),
  (7,  'Tienda de Puntos', 0),
  (8,  'Fudo', 1250.89),
  (9,  'BPS', 1070),
  (10, 'Alquiler', 35000),
  (11, 'Intendencia', 4482),
  (12, 'Antel', 825),
  (13, 'UTE', 5737),
  (14, 'OSE', 2703),
  (15, 'Control de plagas', 0),
  (16, 'Gestión de residuos', 1700);
