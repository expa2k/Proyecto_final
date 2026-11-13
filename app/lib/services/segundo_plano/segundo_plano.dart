// Revisión diaria en segundo plano.
// - Android: workmanager corre una tarea cada ~24 h aunque la app esté cerrada.
// - Web: no existe, así que no hace nada.
export 'segundo_plano_web.dart' if (dart.library.io) 'segundo_plano_movil.dart';
