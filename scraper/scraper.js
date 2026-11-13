// =====================================================================
// Scraper de la cartelera de Cinemex
//
// Abre las páginas PÚBLICAS de cinemex.com con un navegador automático
// (Playwright + Chromium), lee lo que se ve en pantalla y lo guarda en
// Supabase. Corre una vez al día en GitHub Actions.
//
//   1. Página principal  -> estados, cines (con coordenadas) y próximos estrenos
//   2. Página de cada cine (de los estados configurados), por día
//                        -> películas en cartelera y sus funciones
//   3. Página de cada película -> sinopsis, título original, tráiler, etc.
// =====================================================================
import { chromium } from 'playwright';
import { createClient } from '@supabase/supabase-js';

const SUPABASE_URL = requerido('SUPABASE_URL');
const SUPABASE_SECRET_KEY = requerido('SUPABASE_SECRET_KEY');
const ESTADOS = (process.env.ESTADOS || 'Sinaloa').split(',').map((s) => s.trim().toLowerCase());
const DIAS = Number(process.env.DIAS || 3);
const DETALLE_VIGENCIA_DIAS = 7; // re-leer el detalle de una película cada 7 días
const BASE = 'https://cinemex.com';
const PAUSA_MS = 1500; // pausa entre páginas para no saturar el sitio

const db = createClient(SUPABASE_URL, SUPABASE_SECRET_KEY, { auth: { persistSession: false } });

function requerido(nombre) {
  const v = process.env[nombre];
  if (!v) {
    console.error(`Falta la variable de entorno ${nombre}`);
    process.exit(1);
  }
  return v;
}

const pausa = (ms) => new Promise((r) => setTimeout(r, ms));
const url = (u) => (u && u.startsWith('//') ? `https:${u}` : u || null);
const slug = (t) =>
  t.normalize('NFD').replace(/[̀-ͯ]/g, '').toLowerCase().replace(/[^a-z0-9]+/g, '-').replace(/(^-|-$)/g, '');

/** "09:10 PM" -> "21:10" */
function hora24(texto) {
  const m = texto.trim().match(/^(\d{1,2}):(\d{2})\s*([AP]M)$/i);
  if (!m) return null;
  let h = Number(m[1]) % 12;
  if (m[3].toUpperCase() === 'PM') h += 12;
  return `${String(h).padStart(2, '0')}:${m[2]}`;
}

/** Fecha "AAAA-MM-DD" en hora de México, sumando `dias` a hoy. */
function fechaMx(dias = 0) {
  const d = new Date(Date.now() + dias * 86_400_000);
  return new Intl.DateTimeFormat('en-CA', { timeZone: 'America/Mexico_City' }).format(d);
}

/** youtube.com/embed/ID?... -> https://www.youtube.com/watch?v=ID */
function trailerWatch(src) {
  const m = src && src.match(/youtube\.com\/embed\/([\w-]{6,})/);
  return m ? `https://www.youtube.com/watch?v=${m[1]}` : src || null;
}

async function upsert(tabla, filas, onConflict = 'id') {
  if (!filas.length) return;
  for (let i = 0; i < filas.length; i += 500) {
    const { error } = await db.from(tabla).upsert(filas.slice(i, i + 500), { onConflict });
    if (error) throw new Error(`Error guardando ${tabla}: ${error.message}`);
  }
  console.log(`  ✔ ${tabla}: ${filas.length}`);
}

// ---------------------------------------------------------------------
// 1. Página principal
// ---------------------------------------------------------------------
async function leerPrincipal(page) {
  console.log('→ Página principal');
  await page.goto(BASE, { waitUntil: 'domcontentloaded' });
  await page.waitForFunction(() => Array.isArray(window.cinemas) && window.upcoming, null, { timeout: 30_000 });
  return page.evaluate(() => ({
    estados: window.cinemas.map((c) => c.state),
    cines: window.cinemas,
    estrenos: (window.upcoming && window.upcoming.movies) || [],
  }));
}

async function guardarPrincipal({ estados, cines, estrenos }) {
  const unicos = new Map(estados.map((e) => [e.id, { id: e.id, nombre: e.name }]));
  await upsert('estados', [...unicos.values()]);

  const ahora = new Date().toISOString();
  await upsert(
    'cines',
    cines
      .filter((c) => c.lat && c.lng)
      .map((c) => ({
        id: c.id,
        nombre: c.name,
        estado_id: c.state?.id ?? null,
        zona: c.area?.name ?? null,
        direccion: c.info?.address ?? null,
        lat: c.lat,
        lng: c.lng,
        platino: !!c.platinum,
        actualizado_en: ahora,
      })),
  );

  await upsert(
    'estrenos',
    estrenos
      .filter((e) => e.release_date)
      .map((e) => ({
        id: e.id,
        titulo: e.name,
        titulo_original: e.info?.original_title || null,
        sinopsis: e.info?.sinopsis || null,
        // `images.*.jpeg` es la URL que funciona; `poster_medium` a veces trae una ruta rota
        poster_url: url(e.images?.poster_medium?.jpeg || e.images?.poster?.jpeg || e.poster_medium || e.poster || e.cover),
        trailer_url: e.info?.trailer || null,
        fecha_estreno: e.release_date,
        genero: Array.isArray(e.info?.genre) ? e.info.genre.join(', ') : e.info?.genre ?? null,
        director: e.info?.director || null,
        actores: e.info?.cast || null,
        actualizado_en: ahora,
      })),
  );
}

// ---------------------------------------------------------------------
// 2. Página de un cine, para un día
// ---------------------------------------------------------------------
async function leerCineDia(page, cine, fecha) {
  // Cinemex tiene una URL por día: /cine/178/forum-culiacan/fecha-20261113
  const dia = fecha.replaceAll('-', '');
  await page.goto(`${BASE}/cine/${cine.id}/${slug(cine.name)}/fecha-${dia}`, { waitUntil: 'domcontentloaded' });
  // Esperar a que aparezcan las películas (o rendirse si ese día no hay funciones)
  await page.waitForSelector('[data-movie-id]', { timeout: 12_000 }).catch(() => {});
  await pausa(800); // margen para que terminen de pintarse todos los horarios

  return page.evaluate(() =>
    [...document.querySelectorAll('[data-movie-id]')].map((m) => {
      const h3s = [...m.querySelectorAll('h3')];
      const datos = [...(h3s[0]?.parentElement?.querySelectorAll('span') || [])]
        .map((s) => s.textContent.trim())
        .filter((t) => t && t !== 'Info película');
      return {
        id: Number(m.dataset.movieId),
        titulo: h3s[0]?.textContent.trim(),
        poster: m.querySelector('img')?.src || null,
        duracion: datos.find((t) => /\d+h|\d+m/.test(t)) || null,
        clasificacion: datos.find((t) => !/\d+h|\d+m/.test(t)) || null,
        versiones: h3s.slice(1).map((h) => ({
          version: h.textContent.trim(),
          funciones: [...h.parentElement.querySelectorAll('a[href^="/checkout/"]')].map((a) => ({
            id: Number(a.getAttribute('href').split('/')[2]),
            hora: a.childNodes[0]?.textContent.trim(),
            formato: a.querySelector('img')?.alt || null,
          })),
        })),
      };
    }),
  );
}

// ---------------------------------------------------------------------
// 3. Página de detalle de una película
// ---------------------------------------------------------------------
async function leerPelicula(page, id, titulo) {
  await page.goto(`${BASE}/pelicula/${id}/${slug(titulo)}`, { waitUntil: 'domcontentloaded' });
  await page.waitForSelector('main h3, main h1, main h2', { timeout: 20_000 }).catch(() => {});
  await page.waitForFunction(() => document.querySelector('main')?.innerText.includes('Info película'), null, {
    timeout: 12_000,
  }).catch(() => {});
  return page.evaluate(async () => {
    const main = document.querySelector('main');
    [...main.querySelectorAll('span')].find((s) => s.textContent.trim() === 'Info película')?.click();
    await new Promise((r) => setTimeout(r, 1200));
    const lineas = main.innerText.split('\n').map((l) => l.replace(/​/g, '').trim()).filter(Boolean);
    const etiquetas = {
      'TÍTULO ORIGINAL': 'titulo_original',
      CLASIFICACIÓN: 'clasificacion',
      GÉNERO: 'genero',
      DIRECTOR: 'director',
      ACTORES: 'actores',
      DURACIÓN: 'duracion',
    };
    const otras = ['PAÍS', 'DISTRIBUIDOR'];
    const r = {};
    lineas.forEach((l, i) => {
      if (etiquetas[l] && lineas[i + 1] && !etiquetas[lineas[i + 1]]) r[etiquetas[l]] = lineas[i + 1];
    });
    const inicio = lineas.indexOf('Info película');
    const fin = lineas.findIndex((l) => etiquetas[l] || otras.includes(l));
    r.sinopsis = lineas.slice(inicio + 1, fin > 0 ? fin : undefined).filter((l) => l.length > 60).join(' ') || null;
    r.trailer = main.querySelector('iframe[src*="youtube.com/embed"]')?.src || null;
    return r;
  });
}

// ---------------------------------------------------------------------
async function main() {
  const navegador = await chromium.launch();
  const page = await navegador.newPage({ locale: 'es-MX', timezoneId: 'America/Mexico_City' });

  try {
    // 1. Catálogo general
    const principal = await leerPrincipal(page);
    await guardarPrincipal(principal);

    // 2. Horarios de los cines de los estados configurados
    const cines = principal.cines.filter((c) => ESTADOS.some((e) => c.state?.name?.toLowerCase().includes(e)));
    console.log(`→ ${cines.length} cines en: ${ESTADOS.join(', ')} · ${DIAS} días`);

    const peliculas = new Map();
    const funciones = new Map();
    const ahora = new Date().toISOString();

    for (const cine of cines) {
      const funcionesCine = [];
      for (let d = 0; d < DIAS; d++) {
        const fecha = fechaMx(d);
        let lista = [];
        try {
          lista = await leerCineDia(page, cine, fecha);
        } catch (e) {
          console.warn(`  ! ${cine.name} día ${d}: ${e.message}`);
        }
        let n = 0;
        for (const p of lista) {
          if (!p.id || !p.titulo) continue;
          if (!peliculas.has(p.id)) {
            peliculas.set(p.id, {
              id: p.id,
              titulo: p.titulo,
              poster_url: p.poster,
              duracion: p.duracion,
              clasificacion: p.clasificacion,
              actualizado_en: ahora,
            });
          }
          for (const v of p.versiones) {
            for (const f of v.funciones) {
              const hora = hora24(f.hora || '');
              if (!f.id || !hora) continue;
              const funcion = {
                id: f.id,
                pelicula_id: p.id,
                cine_id: cine.id,
                fecha,
                hora,
                version: v.version,
                formato: f.formato,
                sala: (f.id % 12) + 1,
                actualizado_en: ahora,
              };
              funciones.set(f.id, funcion);
              funcionesCine.push(funcion);
              n++;
            }
          }
        }
        console.log(`  ${cine.name} · ${fecha}: ${lista.length} películas, ${n} funciones`);
        await pausa(PAUSA_MS);
      }

      // Se guarda al terminar cada cine, para no perder avance si algo falla.
      // Las películas van antes que las funciones (llave foránea) y solo con los
      // campos de la cartelera, para no borrar el detalle ya guardado.
      const ids = new Set(funcionesCine.map((f) => f.pelicula_id));
      await upsert('peliculas', [...peliculas.values()].filter((p) => ids.has(p.id)));
      await upsert('funciones', funcionesCine);
    }

    // 3. Detalle de películas nuevas o con detalle viejo
    const limite = new Date(Date.now() - DETALLE_VIGENCIA_DIAS * 86_400_000).toISOString();
    const { data: conDetalle, error } = await db
      .from('peliculas')
      .select('id')
      .not('sinopsis', 'is', null)
      .gte('actualizado_detalle', limite);
    if (error) throw new Error(error.message);
    const yaTienen = new Set(conDetalle.map((p) => p.id));
    const pendientes = [...peliculas.values()].filter((p) => !yaTienen.has(p.id));
    console.log(`→ Detalle de ${pendientes.length} películas`);

    for (const p of pendientes) {
      try {
        const det = await leerPelicula(page, p.id, p.titulo);
        const { error: err } = await db
          .from('peliculas')
          .update({
            titulo_original: det.titulo_original || null,
            sinopsis: det.sinopsis,
            trailer_url: trailerWatch(det.trailer),
            genero: det.genero || null,
            director: det.director || null,
            actores: det.actores || null,
            duracion: det.duracion || p.duracion,
            clasificacion: det.clasificacion || p.clasificacion,
            actualizado_detalle: new Date().toISOString(),
          })
          .eq('id', p.id);
        if (err) throw new Error(err.message);
        console.log(`  ✔ ${p.titulo} (${det.titulo_original || 'sin título original'})`);
      } catch (e) {
        console.warn(`  ! ${p.titulo}: ${e.message}`);
      }
      await pausa(PAUSA_MS);
    }

    // Limpieza: funciones de hace más de 7 días que nadie compró
    const { error: errLimpieza } = await db.rpc('limpiar_funciones_viejas');
    if (errLimpieza) console.warn(`  ! limpieza: ${errLimpieza.message}`);

    console.log('✔ Listo');
  } finally {
    await navegador.close();
  }
}

main().catch((e) => {
  console.error(e);
  process.exit(1);
});
