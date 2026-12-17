-- 020 · Administración → Balance → pestaña "Cierre de mes"
-- Una fila por mes ('YYYY-MM'). Lo que antes era la planilla "Cierre de mes".
-- gastos = [{ "concepto": "Materia prima e insumos", "monto": 42537, "inversion": false }, …]
--   Las categorías van dentro de cada mes: un mes nuevo arranca con las del último cierre
--   (se agregan o borran desde la app sin tocar la base).
-- La comisión de PedidosYa = pdy_ventas × pdy_comision_pct / 100 y se suma a los gastos (la calcula la app).
-- Los % y totales los calcula la app (no se guardan).

create table public.cierres_mes (
  id bigint generated always as identity not null,
  mes text not null,
  ventas numeric not null default 0,
  dias integer,
  gastos jsonb not null default '[]'::jsonb,
  pdy_ventas numeric not null default 0,
  pdy_comision_pct numeric not null default 35,
  pdy_mercaderia_pct numeric not null default 30,
  meta_excedente_pct numeric not null default 20,
  created_at timestamp with time zone not null default now(),
  updated_at timestamp with time zone not null default now(),
  constraint cierres_mes_pkey primary key (id),
  constraint cierres_mes_mes_key unique (mes)
);

alter table public.cierres_mes enable row level security;
create policy "acceso publico cierres_mes" on public.cierres_mes
  as permissive for all to anon using (true) with check (true);

-- Cierre de octubre 2026 (de la planilla)
insert into public.cierres_mes (mes, ventas, dias, gastos, pdy_ventas, pdy_comision_pct, pdy_mercaderia_pct, meta_excedente_pct)
values ('2026-10', 191305, 30, '[
  {"concepto":"Materia prima e insumos","monto":42537,"inversion":false},
  {"concepto":"Descartables","monto":2167,"inversion":false},
  {"concepto":"Software y herramientas","monto":2461,"inversion":false},
  {"concepto":"Publicidad","monto":14000,"inversion":false},
  {"concepto":"Alquiler y servicios","monto":52143,"inversion":false},
  {"concepto":"Impuestos","monto":2061,"inversion":false},
  {"concepto":"Sueldo dueño","monto":35000,"inversion":false},
  {"concepto":"Sueldo empleado","monto":32500,"inversion":false},
  {"concepto":"Mantenimiento y arreglos","monto":1509,"inversion":false},
  {"concepto":"Inversión","monto":16034,"inversion":true}
]'::jsonb, 23410.75, 35, 30, 20);
