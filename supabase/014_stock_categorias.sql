-- 014 · Stock y Pedidos: color de cada categoría (⚙ Configuración)
-- Correr en Supabase → SQL Editor ANTES de subir la versión nueva de pedidos/index.html.
--
-- Una fila por categoría que tenga color. nombre = el texto exacto de stock_items.categoria;
-- color = color en hex (ej. '#d3e3f4'). Se guarda junto con "Guardar cambios" de ⚙.

create table public.stock_categorias (
  nombre text not null,
  color text not null default '',
  updated_at timestamp with time zone not null default now(),
  constraint stock_categorias_pkey primary key (nombre)
);

alter table public.stock_categorias enable row level security;
create policy "acceso publico stock_categorias" on public.stock_categorias
  as permissive for all to anon using (true) with check (true);
