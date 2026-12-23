-- 025 · Las tareas fijas que Mise sumaba a la lista de producción (mise_tareas) pasan a Tareas del día (rutinas), rol Empleado.
-- No borra nada: mise_tareas queda como estaba, pero Mise ya no la usa. Se puede correr más de una vez.
-- dias: 0 = lunes … 6 = domingo.

insert into public.rutinas (id, rol, nombre, dias, momento, position) values
  ('mt43', 'empleado', 'Limpiar baño', '{0}', 'libre', 30),
  ('mt44', 'empleado', 'Limpieza y orden exterior y interior de heladera cocina', '{3}', 'libre', 31),
  ('mt45', 'empleado', 'Lavar trapos', '{3}', 'libre', 32),
  ('mt46', 'empleado', 'Limpieza profunda de piso cocina', '{2}', 'libre', 33),
  ('mt47', 'empleado', 'Limpiar vidrios de ventanas', '{4}', 'libre', 34),
  ('mt48', 'empleado', 'Limpiar espejos salón', '{4}', 'libre', 35),
  ('mt49', 'empleado', 'Cambiar hielera', '{0,1,2,3,4,5,6}', 'libre', 36)
on conflict (id) do nothing;
