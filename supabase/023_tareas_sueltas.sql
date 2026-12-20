-- 023 · Protocolos → Tareas del día (Fase 2): tareas sueltas del encargado
--   rutinas.fecha = la tarea es solo de ese día (no se repite). null = tarea fija (días / mes / "1.er miércoles").
alter table public.rutinas add column if not exists fecha date;
