# Cartelera Cinemex

Proyecto final de **Cómputo en la Nube**: una app Android para consultar la cartelera de Cinemex, ver horarios por cine cercano, ver el tráiler, comprar boletos (simulado) y recibir un aviso un día antes de los estrenos favoritos.

## Estructura

| Carpeta | Qué es | Tecnología |
|---|---|---|
| `app/` | App móvil (Android) | Flutter |
| `panel_web/` | Panel web (front-end) | Flutter Web |
| `supabase/` | Backend: base de datos, Edge Functions, cron | Supabase (Postgres + TypeScript) |
| `scraper/` | Lee la cartelera pública de cinemex.com cada día y la guarda en Supabase | Node.js + Playwright (en GitHub Actions) |

## Cómo correrlo

Requisitos: Flutter (stable) y Android SDK (viene con Android Studio). Para Supabase no hace falta instalar nada: se usa con `npx supabase`.

```bash
cd app
flutter pub get
flutter run -d chrome      # para ver el diseño rápido
flutter run                # con un celular Android conectado por USB
```

Para generar el APK:

```bash
cd app
flutter build apk --release
# queda en app/build/app/outputs/flutter-apk/app-release.apk
```

## De dónde salen los datos

Un navegador automático (`scraper/`) abre las páginas públicas de cinemex.com una vez al día, desde GitHub Actions (`.github/workflows/scraper.yml`):

1. **Página principal:** estados, 279 cines con coordenadas y próximos estrenos (con título original, sinopsis, tráiler y fecha de estreno).
2. **Página de cada cine** de los estados configurados: películas en cartelera y sus funciones de los próximos días.
3. **Página de cada película:** sinopsis, título original, tráiler, género, director y actores.

Todo se guarda en Supabase. La app y el panel web solo leen de Supabase.

## Librerías

**App (Flutter)**
- [`supabase_flutter`](https://pub.dev/packages/supabase_flutter): conexión con la base de datos en Supabase.
- [`geolocator`](https://pub.dev/packages/geolocator): ubicación del usuario y distancia a cada cine.
- [`youtube_player_iframe`](https://pub.dev/packages/youtube_player_iframe): tráiler de YouTube dentro de la app (Android).
- [`web`](https://pub.dev/packages/web): reproductor de YouTube con iframe en la versión web.
- [`url_launcher`](https://pub.dev/packages/url_launcher): botón "Ver en YouTube".
- [`qr_flutter`](https://pub.dev/packages/qr_flutter): código QR del boleto.
- [`flutter_local_notifications`](https://pub.dev/packages/flutter_local_notifications): avisos de estreno y recordatorios de función programados en Android (llegan con la app cerrada).
- [`timezone`](https://pub.dev/packages/timezone) y [`flutter_timezone`](https://pub.dev/packages/flutter_timezone): hora local para programar los avisos.
- [`workmanager`](https://pub.dev/packages/workmanager): revisión diaria en segundo plano de las fechas de estreno.
- [`shared_preferences`](https://pub.dev/packages/shared_preferences): copia local de los favoritos para la tarea en segundo plano.

**Scraper (Node.js)**
- [`playwright`](https://playwright.dev): navegador automático (Chromium) que lee cinemex.com.
- [`@supabase/supabase-js`](https://supabase.com/docs/reference/javascript): guarda los datos en Supabase.

## Referencias

_(links usados durante el desarrollo)_
