// Reproductor de YouTube según la plataforma:
// - Web: un <iframe> normal de YouTube (el método más confiable en navegador).
// - Android: youtube_player_iframe (WebView dentro de la app).
export 'reproductor_movil.dart'
    if (dart.library.js_interop) 'reproductor_web.dart';
