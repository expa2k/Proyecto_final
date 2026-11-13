-- Apoyo para el scraper diario

-- Cuándo se leyó por última vez la página de detalle de cada película
alter table public.peliculas add column actualizado_detalle timestamptz;

-- Borra funciones de hace más de 7 días que no tienen compras.
-- Solo la puede ejecutar el scraper (llave secreta).
create or replace function public.limpiar_funciones_viejas()
returns integer
language sql
security invoker
set search_path = ''
as $$
  with borradas as (
    delete from public.funciones f
    where f.fecha < (now() at time zone 'America/Mexico_City')::date - 7
      and not exists (select 1 from public.compras c where c.funcion_id = f.id)
    returning 1
  )
  select count(*)::integer from borradas;
$$;

revoke execute on function public.limpiar_funciones_viejas() from public, anon, authenticated;
