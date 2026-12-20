-- 021 · Protocolos → sección "Rutinas" (arriba de Apertura y Cierre)
-- Copia de las Rutinas de la app personal Planes, pero compartidas en el local.
--   rutinas_roles  = los desplegables de arriba (ej. "General", "Barista", "Cocina", "Encargado").
--   rutinas        = cada rutina: qué, qué días, en qué momento del día, hora, si pasa al día siguiente.
--   rutinas_marcas = una fila por rutina y día marcado: 'hecha' (✓) o 'no' (✗). Sin fila = sin marcar.
-- Los id de roles y rutinas los genera la app (texto), así se crean sin esperar a la base.

create table public.rutinas_roles (
  id text not null,
  nombre text not null,
  position integer not null default 0,
  created_at timestamp with time zone not null default now(),
  constraint rutinas_roles_pkey primary key (id)
);

create table public.rutinas (
  id text not null,
  rol text not null default 'general',
  nombre text not null,
  dias integer[] not null default '{}',        -- semanal: 0 = lunes … 6 = domingo
  mes_dias integer[],                          -- mensual: días del mes (1–31; si el mes no tiene ese día, va el último)
  nth jsonb,                                   -- "1.er miércoles", "último viernes": { "n": [1..4 | -1], "d": [0..6] }
  momento text not null default 'manana',      -- manana | tarde | noche | libre
  hora text not null default '',               -- 'HH:MM' o vacío
  pasa integer not null default 0,             -- 0 = queda ese día · 1 = pasa al día siguiente · 2 = pasa, pero no de semana
  notas text,
  position integer not null default 0,
  creada date not null default (now() at time zone 'America/Montevideo')::date,
  updated_at timestamp with time zone not null default now(),
  constraint rutinas_pkey primary key (id)
);

create table public.rutinas_marcas (
  dia date not null,
  rutina_id text not null references public.rutinas(id) on delete cascade,
  estado text not null check (estado in ('hecha', 'no')),
  updated_at timestamp with time zone not null default now(),
  constraint rutinas_marcas_pkey primary key (dia, rutina_id)
);

alter table public.rutinas_roles  enable row level security;
alter table public.rutinas        enable row level security;
alter table public.rutinas_marcas enable row level security;

create policy "acceso publico rutinas_roles" on public.rutinas_roles
  as permissive for all to anon using (true) with check (true);
create policy "acceso publico rutinas" on public.rutinas
  as permissive for all to anon using (true) with check (true);
create policy "acceso publico rutinas_marcas" on public.rutinas_marcas
  as permissive for all to anon using (true) with check (true);

alter publication supabase_realtime add table public.rutinas;
alter publication supabase_realtime add table public.rutinas_marcas;
alter publication supabase_realtime add table public.rutinas_roles;

-- Primer rol, con id fijo (así dos celulares no crean cada uno el suyo).
insert into public.rutinas_roles (id, nombre, position) values ('general', 'General', 0)
on conflict (id) do nothing;
