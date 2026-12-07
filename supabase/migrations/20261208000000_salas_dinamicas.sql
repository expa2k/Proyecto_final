-- =====================================================================
-- Salas dinámicas (épica E2, historias H_008 y H_009)
--
-- Cada función usa uno de cuatro diseños de sala. El diseño es fijo por
-- función (sale de su id, igual que los vendidos simulados), así que la
-- misma función se ve igual para todos. Los cines Platino usan siempre
-- la sala Platino. Las funciones que ya tenían compras antes de esta
-- migración se quedan con la Clásica (la sala de antes) para que sus
-- asientos vendidos sigan existiendo.
--
-- El servidor decide qué asientos existen: comprar_boletos rechaza los
-- que no están en el diseño de la función.
-- =====================================================================

-- Catálogo de diseños (las letras de las filas salen de "filas": A, B, ...)
create table public.disenos_sala (
  id                text primary key,
  filas             integer not null check (filas between 1 and 26),
  asientos_por_fila integer not null check (asientos_por_fila > 0),
  pasillos          integer[] not null default '{}'  -- pasillo después de estos números
);

insert into public.disenos_sala (id, filas, asientos_por_fila, pasillos) values
  ('clasica',  10, 14, '{3,11}'),
  ('compacta',  8, 10, '{5}'),
  ('grande',   12, 18, '{4,14}'),
  ('platino',   6,  8, '{2,6}');

alter table public.disenos_sala enable row level security;
create policy "lectura publica" on public.disenos_sala for select using (true);

-- Diseño congelado. Solo esta migración lo escribe: el scraper hace upsert
-- con sus propias columnas y no lo toca.
alter table public.funciones
  add column diseno_sala text references public.disenos_sala(id);

update public.funciones f
set diseno_sala = 'clasica'
where exists (select 1 from public.compras c where c.funcion_id = f.id);

-- Diseño de una función: congelado > cine Platino > sorteo fijo por id.
-- Regresa null si la función no existe.
create or replace function public.diseno_sala(p_funcion_id bigint)
returns text
language sql
stable
security invoker
set search_path = ''
as $$
  select coalesce(
    f.diseno_sala,
    case when c.platino then 'platino' end,
    (array['clasica','compacta','grande'])[abs(hashtext(p_funcion_id::text || '-sala')) % 3 + 1]
  )
  from public.funciones f
  join public.cines c on c.id = f.cine_id
  where f.id = p_funcion_id;
$$;

grant execute on function public.diseno_sala(bigint) to anon, authenticated;

-- Todos los asientos de un diseño ('A1' ... 'J14')
create or replace function public.asientos_sala(p_diseno text)
returns setof text
language sql
stable
security invoker
set search_path = ''
as $$
  select chr(64 + fila) || num
  from public.disenos_sala d,
       generate_series(1, d.filas) as fila,
       generate_series(1, d.asientos_por_fila) as num
  where d.id = p_diseno;
$$;

grant execute on function public.asientos_sala(text) to anon, authenticated;

-- Sala de una función para dibujarla en la app. No incluye el nombre del
-- diseño a propósito: la app no lo muestra.
create or replace function public.sala_funcion(p_funcion_id bigint)
returns json
language sql
stable
security invoker
set search_path = ''
as $$
  select json_build_object(
    'filas', d.filas,
    'asientos_por_fila', d.asientos_por_fila,
    'pasillos', d.pasillos
  )
  from public.disenos_sala d
  where d.id = public.diseno_sala(p_funcion_id);
$$;

grant execute on function public.sala_funcion(bigint) to anon, authenticated;

-- Vendidos reales + simulados (~20 %), ahora sobre los asientos del diseño.
-- Misma fórmula que antes: la Clásica conserva los mismos vendidos simulados.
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
  from public.asientos_sala(public.diseno_sala(p_funcion_id)) s
  where abs(hashtext(p_funcion_id::text || '-' || s)) % 100 < 20;
$$;

-- Compra: igual que antes; solo cambia contra qué asientos se valida.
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
  if exists (
    select 1 from unnest(p_asientos) a
    where a not in (select public.asientos_sala(public.diseno_sala(p_funcion_id)))
  ) then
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

-- La sala fija ya no se usa en ningún lado.
drop function public.asientos_sala();
