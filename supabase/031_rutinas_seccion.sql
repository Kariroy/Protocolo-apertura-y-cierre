-- 031 · Tareas del día por secciones: rutinas.seccion (opcional). Se juntan con las categorías de Mise que tengan el mismo nombre.
alter table public.rutinas add column if not exists seccion text;
update public.rutinas set seccion = 'Limpieza' where id in ('mt43','mt44','mt45','mt46','mt47','mt48') and seccion is null;
update public.rutinas set seccion = 'Producción' where id = 'mt49' and seccion is null;
