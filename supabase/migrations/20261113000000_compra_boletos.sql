-- =====================================================================
-- Compra simulada de boletos
--
-- Sala: filas A-J (10) x asientos 1-14. Ids de asiento tipo 'F7'.
-- Para que las salas no se vean vacías, ~20% de los asientos de cada
-- función aparecen "vendidos" de forma simulada (siempre los mismos para
-- la misma función). Las compras reales se guardan en asientos_ocupados.
-- =====================================================================

-- Todos los asientos de una sala
create or replace function public.asientos_sala()
returns setof text
language sql
immutable
set search_path = ''
as $$
  select fila || num
  from unnest(array['A','B','C','D','E','F','G','H','I','J']) as fila,
       generate_series(1, 14) as num;
$$;

-- Asientos que ya no se pueden comprar en una función:
-- los vendidos de verdad + los simulados.
create or replace function public.asientos_no_disponibles(p_funcion_id bigint)
returns setof text
language sql
stable
security invoker  -- asientos_ocupados ya es de lectura pública
set search_path = ''
as $$
  select a.asiento
  from public.asientos_ocupados a
  where a.funcion_id = p_funcion_id
  union
  select s
  from public.asientos_sala() s
  where abs(hashtext(p_funcion_id::text || '-' || s)) % 100 < 20;
$$;

grant execute on function public.asientos_no_disponibles(bigint) to anon, authenticated;

-- Compra: valida todo en el servidor y calcula el total con los precios
-- de la base de datos (el celular no puede inventar precios).
-- Es SECURITY DEFINER a propósito: nadie puede escribir directo en
-- compras/asientos_ocupados; la única forma es pasar por esta función.
create or replace function public.comprar_boletos(
  p_funcion_id bigint,
  p_boletos jsonb,      -- {"adulto": 2, "nino": 1}
  p_asientos text[]     -- {"F7","F8","F9"}
)
returns public.compras
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_usuario uuid := auth.uid();
  v_funcion public.funciones;
  v_cantidad integer := 0;
  v_total numeric(10,2) := 0;
  v_tipo text;
  v_num integer;
  v_precio numeric(8,2);
  v_compra public.compras;
begin
  if v_usuario is null then
    raise exception 'Necesitas una sesión para comprar' using errcode = '28000';
  end if;

  select * into v_funcion from public.funciones where id = p_funcion_id;
  if not found then
    raise exception 'La función no existe' using errcode = 'P0002';
  end if;
  if (v_funcion.fecha + v_funcion.hora) < (now() at time zone 'America/Mexico_City') then
    raise exception 'Esta función ya empezó' using errcode = 'P0001';
  end if;

  -- Boletos y total
  for v_tipo, v_num in select key, value::integer from jsonb_each_text(p_boletos) loop
    if v_num < 0 then
      raise exception 'Cantidad inválida' using errcode = '22023';
    end if;
    continue when v_num = 0;
    select precio into v_precio from public.tipos_boleto where id = v_tipo;
    if not found then
      raise exception 'Tipo de boleto inválido: %', v_tipo using errcode = '22023';
    end if;
    v_cantidad := v_cantidad + v_num;
    v_total := v_total + v_precio * v_num;
  end loop;

  if v_cantidad = 0 then
    raise exception 'Elige al menos un boleto' using errcode = '22023';
  end if;
  if v_cantidad > 10 then
    raise exception 'Máximo 10 boletos por compra' using errcode = '22023';
  end if;
  if coalesce(array_length(p_asientos, 1), 0) <> v_cantidad
     or (select count(distinct a) from unnest(p_asientos) a) <> v_cantidad then
    raise exception 'Elige un asiento distinto por cada boleto' using errcode = '22023';
  end if;
  if exists (select 1 from unnest(p_asientos) a where a not in (select public.asientos_sala())) then
    raise exception 'Asiento inválido' using errcode = '22023';
  end if;
  if exists (
    select 1 from unnest(p_asientos) a
    where a in (select public.asientos_no_disponibles(p_funcion_id))
  ) then
    raise exception 'Uno de los asientos ya fue vendido, elige otro' using errcode = '23505';
  end if;

  insert into public.compras (usuario_id, funcion_id, boletos, asientos, total)
  values (v_usuario, p_funcion_id, p_boletos, p_asientos, v_total)
  returning * into v_compra;

  -- La llave primaria (funcion_id, asiento) evita que dos personas
  -- compren el mismo asiento al mismo tiempo.
  insert into public.asientos_ocupados (funcion_id, asiento, compra_id)
  select p_funcion_id, a, v_compra.id from unnest(p_asientos) a;

  return v_compra;
exception
  when unique_violation then
    raise exception 'Uno de los asientos ya fue vendido, elige otro' using errcode = '23505';
end;
$$;

revoke execute on function public.comprar_boletos(bigint, jsonb, text[]) from public, anon;
grant execute on function public.comprar_boletos(bigint, jsonb, text[]) to authenticated;
