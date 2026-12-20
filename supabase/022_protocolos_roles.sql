-- 022 · Protocolos → roles (Fase 1 del rediseño por roles)
--   protocolos_items.rol   = qué rol llena cada ítem de Apertura / Cierre (id de rutinas_roles).
--   protocolos_dia.roles_ok = qué roles ya terminaron su parte ese día: { "empleado": "2026-12-20T09:12:00Z", … }.
--                            El protocolo queda terminado (terminado = true) cuando terminaron todos los roles que tienen ítems.
--   rutinas_roles.mise     = si ese rol llena la lista de Mise and Please.

alter table public.protocolos_items add column if not exists rol text not null default 'empleado';
alter table public.protocolos_dia   add column if not exists roles_ok jsonb not null default '{}'::jsonb;
alter table public.rutinas_roles    add column if not exists mise boolean not null default false;

-- Arranque: caja, propina y horas los hace el Encargado; Mise la llena el Empleado.
update public.protocolos_items set rol = 'encargado'
 where txt in ('Realizar arqueo, cierre de lotes y cajas', 'Registrar propina', 'Registrar horas');
update public.rutinas_roles set mise = true where id = 'empleado';
