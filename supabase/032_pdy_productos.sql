-- 032 · Administración → "Costos PedidosYa"
-- Una fila por producto de Fudo (fudo_id = id del producto): si está en PedidosYa, a qué precio, el descuento (%) que se está probando y un comentario.
-- Nombre, precio del local y costo salen de Fudo (/api/fudo-productos). La comisión y los márgenes los calcula la app.

create table public.pdy_productos (
  fudo_id bigint not null,
  disponible boolean not null default false,
  precio numeric check (precio > 0),
  descuento numeric check (descuento > 0 and descuento < 100),
  comentario text,
  updated_at timestamp with time zone not null default now(),
  constraint pdy_productos_pkey primary key (fudo_id)
);

alter table public.pdy_productos enable row level security;
revoke all on public.pdy_productos from anon;
grant select, insert, update, delete on public.pdy_productos to authenticated;
create policy "solo administracion" on public.pdy_productos as permissive for all to authenticated
  using ((select public.soy_admin())) with check ((select public.soy_admin()));

-- Precios de la planilla "Rentabilidad de pedidos ya Montevideo", hoja Montevideo
insert into public.pdy_productos (fudo_id, disponible, precio, comentario) values
  (1, true, 165, null),
  (6, true, 145, null),
  (13, true, 225, 'Tamaño mas grande para pdy'),
  (15, true, 245, 'Tamaño mas grande para pdy'),
  (16, true, 245, 'Tamaño mas grande para pdy'),
  (18, true, 285, 'Tamaño mas grande para pdy'),
  (19, true, 245, 'Tamaño mas grande para pdy'),
  (20, true, 265, 'Tamaño mas grande para pdy'),
  (21, true, 245, 'Tamaño mas grande para pdy'),
  (26, true, 265, null),
  (27, true, 295, null),
  (31, true, 325, null),
  (32, true, 395, null),
  (41, true, 465, null),
  (42, true, 465, null),
  (43, true, 465, null),
  (44, true, 465, null),
  (45, true, 465, null),
  (47, true, 325, null),
  (48, true, 325, null),
  (49, true, 325, null),
  (50, true, 325, null),
  (51, true, 185, null),
  (52, true, 185, null),
  (53, true, 185, null),
  (54, true, 125, null),
  (55, true, 225, null),
  (56, true, 245, null),
  (57, true, 125, null),
  (59, true, 345, null),
  (60, true, 365, null),
  (61, true, 385, null),
  (62, true, 385, null),
  (66, true, 55, null),
  (70, true, 285, null),
  (71, true, 225, null),
  (72, true, 225, null),
  (73, true, 165, null),
  (74, true, 145, null),
  (77, true, 325, null),
  (78, true, 325, null),
  (79, true, 325, null),
  (80, true, 395, null),
  (83, true, 245, null),
  (98, true, 485, null),
  (102, true, 485, null),
  (103, true, 485, null),
  (104, true, 485, null);

-- Combos: varios productos con un precio. items = [{ "id": producto de Fudo, "cant": 1 }, …]
create table public.pdy_combos (
  id bigint generated always as identity not null,
  nombre text not null default 'Combo',
  items jsonb not null default '[]'::jsonb,
  precio numeric check (precio > 0),
  descuento numeric check (descuento > 0 and descuento < 100),
  created_at timestamp with time zone not null default now(),
  updated_at timestamp with time zone not null default now(),
  constraint pdy_combos_pkey primary key (id)
);

alter table public.pdy_combos enable row level security;
revoke all on public.pdy_combos from anon;
grant select, insert, update, delete on public.pdy_combos to authenticated;
create policy "solo administracion" on public.pdy_combos as permissive for all to authenticated
  using ((select public.soy_admin())) with check ((select public.soy_admin()));
