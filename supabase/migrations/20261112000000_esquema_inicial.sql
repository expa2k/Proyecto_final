-- =====================================================================
-- Cartelera Cinemex - esquema inicial
-- Catálogo (estados, cines, películas, estrenos, funciones): lo llena el
-- scraper diario y cualquiera lo puede LEER.
-- Operación (compras, asientos, favoritos): cada usuario (sesión anónima
-- de Supabase Auth) solo ve y toca lo suyo.
-- =====================================================================

-- ---------- Catálogo ----------
create table public.estados (
  id      integer primary key,          -- id de Cinemex
  nombre  text not null
);

create table public.cines (
  id             integer primary key,   -- id de Cinemex
  nombre         text not null,
  estado_id      integer references public.estados(id),
  zona           text,
  direccion      text,
  lat            double precision not null,
  lng            double precision not null,
  platino        boolean not null default false,
  actualizado_en timestamptz not null default now()
);

-- Películas en cartelera (tienen funciones)
create table public.peliculas (
  id              integer primary key,  -- id de Cinemex (/pelicula/{id})
  titulo          text not null,
  titulo_original text,
  sinopsis        text,
  poster_url      text,
  trailer_url     text,
  duracion        text,
  clasificacion   text,
  genero          text,
  director        text,
  actores         text,
  actualizado_en  timestamptz not null default now()
);

-- Próximos estrenos (Cinemex los maneja con otro id: /proximamente/{id})
create table public.estrenos (
  id              integer primary key,
  titulo          text not null,
  titulo_original text,
  sinopsis        text,
  poster_url      text,
  trailer_url     text,
  fecha_estreno   date not null,
  genero          text,
  director        text,
  actores         text,
  actualizado_en  timestamptz not null default now()
);

create table public.funciones (
  id           bigint primary key,      -- id de sesión de Cinemex (/checkout/{id})
  pelicula_id  integer not null references public.peliculas(id) on delete cascade,
  cine_id      integer not null references public.cines(id) on delete cascade,
  fecha        date not null,
  hora         time not null,
  version      text,                    -- Español, Subtitulada, 3D...
  formato      text,                    -- Confort, Premium, IMAX...
  sala         integer not null default 1,
  actualizado_en timestamptz not null default now()
);
create index funciones_pelicula_fecha_idx on public.funciones (pelicula_id, fecha);
create index funciones_cine_fecha_idx on public.funciones (cine_id, fecha);

create table public.tipos_boleto (
  id      text primary key,
  nombre  text not null,
  precio  numeric(8,2) not null check (precio >= 0),
  orden   integer not null default 0
);

insert into public.tipos_boleto (id, nombre, precio, orden) values
  ('adulto',       'Adulto',        85.00, 1),
  ('nino',         'Niño',          65.00, 2),
  ('estudiante',   'Estudiante',    70.00, 3),
  ('adulto_mayor', 'Adulto mayor',  60.00, 4);

-- ---------- Operación ----------
create table public.compras (
  id          uuid primary key default gen_random_uuid(),
  usuario_id  uuid not null default auth.uid() references auth.users(id) on delete cascade,
  funcion_id  bigint not null references public.funciones(id),
  boletos     jsonb not null,            -- {"adulto":2,"nino":1}
  asientos    text[] not null,           -- {"F7","F8","F9"}
  total       numeric(10,2) not null,
  creado_en   timestamptz not null default now()
);
create index compras_usuario_idx on public.compras (usuario_id);
create index compras_funcion_idx on public.compras (funcion_id);

-- Un asiento solo puede estar ocupado una vez por función
create table public.asientos_ocupados (
  funcion_id  bigint not null references public.funciones(id) on delete cascade,
  asiento     text not null,
  compra_id   uuid not null references public.compras(id) on delete cascade,
  primary key (funcion_id, asiento)
);
create index asientos_ocupados_compra_idx on public.asientos_ocupados (compra_id);

create table public.favoritos (
  usuario_id  uuid not null default auth.uid() references auth.users(id) on delete cascade,
  estreno_id  integer not null references public.estrenos(id) on delete cascade,
  creado_en   timestamptz not null default now(),
  primary key (usuario_id, estreno_id)
);
create index favoritos_estreno_idx on public.favoritos (estreno_id);
create index cines_estado_idx on public.cines (estado_id);
create index funciones_cine_idx on public.funciones (cine_id);

-- ---------- Seguridad (RLS) ----------
alter table public.estados           enable row level security;
alter table public.cines             enable row level security;
alter table public.peliculas         enable row level security;
alter table public.estrenos          enable row level security;
alter table public.funciones         enable row level security;
alter table public.tipos_boleto      enable row level security;
alter table public.compras           enable row level security;
alter table public.asientos_ocupados enable row level security;
alter table public.favoritos         enable row level security;

-- Catálogo: lectura pública. Escritura solo con la llave secreta (scraper).
create policy "lectura publica" on public.estados      for select using (true);
create policy "lectura publica" on public.cines        for select using (true);
create policy "lectura publica" on public.peliculas    for select using (true);
create policy "lectura publica" on public.estrenos     for select using (true);
create policy "lectura publica" on public.funciones    for select using (true);
create policy "lectura publica" on public.tipos_boleto for select using (true);

-- Asientos ocupados: todos los ven (para pintar la sala), nadie los escribe
-- directo; se escriben desde la Edge Function de compra.
create policy "lectura publica" on public.asientos_ocupados for select using (true);

-- Compras: cada quien ve las suyas. Se crean desde la Edge Function.
create policy "ver mis compras" on public.compras
  for select to authenticated using (usuario_id = (select auth.uid()));

-- Favoritos: cada quien maneja los suyos.
create policy "ver mis favoritos" on public.favoritos
  for select to authenticated using (usuario_id = (select auth.uid()));
create policy "agregar mis favoritos" on public.favoritos
  for insert to authenticated with check (usuario_id = (select auth.uid()));
create policy "quitar mis favoritos" on public.favoritos
  for delete to authenticated using (usuario_id = (select auth.uid()));
