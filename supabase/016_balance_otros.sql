-- 016 · Administración: "Otros a pagar" (pestaña Balance)
-- Correr en Supabase → SQL Editor ANTES de subir la versión nueva de administracion/index.html.
--
-- Pagos únicos que no son gastos fijos ni facturas (honorarios, aguinaldos, sueldos sueltos…).
-- No se reinicia cada mes: al marcarlo pagado deja de restar en "Plata libre hoy"; se puede borrar.

create table public.balance_otros (
  id bigint generated always as identity not null,
  position integer not null default 0,
  concepto text not null,
  monto numeric not null default 0,
  pagado boolean not null default false,
  updated_at timestamp with time zone not null default now(),
  constraint balance_otros_pkey primary key (id)
);

alter table public.balance_otros enable row level security;
create policy "acceso publico balance_otros" on public.balance_otros
  as permissive for all to anon using (true) with check (true);

insert into public.balance_otros (position, concepto, monto) values
  (1, 'Honorario gestor', 2440),
  (2, 'Honorarios gestor', 6100),
  (3, 'Aguinaldo Fede', 6500),
  (4, 'Sueldo Fede diciembre', 15300);
