import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../models/estreno.dart';

/// Notificaciones locales programadas en el celular.
///
/// Android guarda cada aviso como una alarma del sistema, así que llega
/// aunque la app esté cerrada (y se reprograma solo si el celular se
/// reinicia). En web no hay alarmas del sistema: ahí todo esto no hace nada.
///
/// Tipos de aviso:
/// - Estreno favorito: un día antes del estreno a las 10:00 am.
/// - Función comprada: el día de la función a las 9:00 am y 1 hora antes.
class NotificacionesService {
  static final _plugin = FlutterLocalNotificationsPlugin();
  static bool _listo = false;

  /// Solo en la app de Android.
  static bool get disponible =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  /// Payload de la notificación tocada (`estreno:4650` o `compra:<uuid>`).
  static final _toques = StreamController<String>.broadcast();
  static Stream<String> get toques => _toques.stream;

  /// Si la app se abrió desde una notificación, su payload.
  static String? payloadInicial;

  static const _canalEstrenos = AndroidNotificationDetails(
    'estrenos',
    'Estrenos favoritos',
    channelDescription:
        'Aviso un día antes del estreno de las películas que marcaste',
    importance: Importance.high,
    priority: Priority.high,
  );
  static const _canalFunciones = AndroidNotificationDetails(
    'funciones',
    'Recordatorios de funciones',
    channelDescription:
        'Recordatorio de las funciones para las que compraste boletos',
    importance: Importance.high,
    priority: Priority.high,
  );

  /// Prepara el plugin y la zona horaria. Se llama al arrancar la app
  /// (y en la tarea de segundo plano).
  static Future<void> inicializar({bool leerToqueInicial = true}) async {
    if (!disponible || _listo) return;
    tzdata.initializeTimeZones();
    try {
      final zona = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(zona.identifier));
    } catch (_) {
      tz.setLocalLocation(tz.getLocation('America/Mexico_City'));
    }
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      ),
      onDidReceiveNotificationResponse: (r) {
        if (r.payload != null) _toques.add(r.payload!);
      },
    );
    if (leerToqueInicial) {
      final inicio = await _plugin.getNotificationAppLaunchDetails();
      if (inicio?.didNotificationLaunchApp ?? false) {
        payloadInicial = inicio!.notificationResponse?.payload;
      }
    }
    _listo = true;
  }

  static AndroidFlutterLocalNotificationsPlugin? get _android => _plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();

  /// Pide permiso de notificaciones (Android 13+). Regresa si quedó permitido.
  static Future<bool> pedirPermisos() async {
    if (!disponible) return false;
    await inicializar();
    final ok = await _android?.requestNotificationsPermission() ?? true;
    // Alarmas exactas (Android 12+): si no se dan, los avisos llegan
    // igual pero con unos minutos de margen.
    if (ok && !(await _android?.canScheduleExactNotifications() ?? true)) {
      await _android?.requestExactAlarmsPermission();
    }
    return ok;
  }

  static Future<AndroidScheduleMode> _modo() async =>
      (await _android?.canScheduleExactNotifications() ?? false)
      ? AndroidScheduleMode.exactAllowWhileIdle
      : AndroidScheduleMode.inexactAllowWhileIdle;

  static Future<void> _programar({
    required int id,
    required tz.TZDateTime cuando,
    required String titulo,
    required String cuerpo,
    required String payload,
    required AndroidNotificationDetails canal,
  }) async {
    if (!disponible) return;
    await inicializar();
    final limite = tz.TZDateTime.now(tz.local).add(const Duration(seconds: 5));
    if (cuando.isBefore(limite)) return;
    await _plugin.zonedSchedule(
      id: id,
      scheduledDate: cuando,
      title: titulo,
      body: cuerpo,
      payload: payload,
      notificationDetails: NotificationDetails(android: canal),
      androidScheduleMode: await _modo(),
    );
  }

  // ---------------- Estrenos ----------------

  static int _idEstreno(int estrenoId) => 100000 + estrenoId;

  /// Momento del aviso: un día antes del estreno a las 10:00 am.
  static DateTime momentoAvisoEstreno(Estreno e) {
    final f = e.fechaEstreno;
    return DateTime(f.year, f.month, f.day - 1, 10);
  }

  /// Programa el aviso de un estreno favorito. Si ya pasaron las 10:00 am
  /// del día anterior pero el estreno es mañana, avisa de inmediato.
  static Future<void> programarEstreno(Estreno e) async {
    if (!disponible) return;
    await inicializar();
    final ahora = tz.TZDateTime.now(tz.local);
    final aviso = momentoAvisoEstreno(e);
    var cuando = tz.TZDateTime(
      tz.local,
      aviso.year,
      aviso.month,
      aviso.day,
      aviso.hour,
    );
    final hoy = DateTime(ahora.year, ahora.month, ahora.day);
    final faltanDias = e.fechaEstreno.difference(hoy).inDays;
    if (cuando.isBefore(ahora)) {
      if (faltanDias != 1) return; // ya se estrenó o es hoy
      cuando = ahora.add(const Duration(seconds: 10)); // es mañana: avisar ya
    }
    await _programar(
      id: _idEstreno(e.id),
      cuando: cuando,
      titulo: '🎬 ¡Mañana se estrena ${e.titulo}!',
      cuerpo:
          'Ya puedes ver horarios y apartar tus asientos en Cartelera Cinemex.',
      payload: 'estreno:${e.id}',
      canal: _canalEstrenos,
    );
  }

  static Future<void> cancelarEstreno(int estrenoId) async {
    if (!disponible) return;
    await inicializar();
    await _plugin.cancel(id: _idEstreno(estrenoId));
  }

  // ---------------- Funciones compradas ----------------

  /// Dos ids por compra (mañana del día / 1 hora antes), derivados del uuid.
  static int _idCompra(String compraId, int cual) =>
      1000000 +
      int.parse(compraId.replaceAll('-', '').substring(0, 7), radix: 16) * 2 +
      cual;

  /// Programa los recordatorios de una función comprada.
  static Future<void> programarFuncion({
    required String compraId,
    required String pelicula,
    required String cine,
    required DateTime inicio,
    required int sala,
    required List<String> asientos,
  }) async {
    if (!disponible) return;
    await inicializar();
    final empieza = tz.TZDateTime(
      tz.local,
      inicio.year,
      inicio.month,
      inicio.day,
      inicio.hour,
      inicio.minute,
    );
    final hora = _hora(inicio);

    // 1) El día de la función a las 9:00 am (si la función es más tarde)
    final manana = tz.TZDateTime(
      tz.local,
      inicio.year,
      inicio.month,
      inicio.day,
      9,
    );
    if (manana.isBefore(empieza.subtract(const Duration(hours: 2)))) {
      await _programar(
        id: _idCompra(compraId, 0),
        cuando: manana,
        titulo: '🍿 Hoy vas al cine',
        cuerpo: '$pelicula a las $hora en $cine.',
        payload: 'compra:$compraId',
        canal: _canalFunciones,
      );
    }
    // 2) Una hora antes
    await _programar(
      id: _idCompra(compraId, 1),
      cuando: empieza.subtract(const Duration(hours: 1)),
      titulo: '⏰ Tu función empieza en 1 hora',
      cuerpo:
          '$pelicula · $cine · Sala $sala · Asientos ${asientos.join(', ')}',
      payload: 'compra:$compraId',
      canal: _canalFunciones,
    );
  }

  // ---------------- Prueba y consulta ----------------

  /// Programa un aviso de prueba en [segundos]. Sirve para demostrar que
  /// llega con la app cerrada.
  static Future<void> probar({int segundos = 10}) async {
    if (!disponible) return;
    await inicializar();
    await _programar(
      id: 999,
      cuando: tz.TZDateTime.now(tz.local).add(Duration(seconds: segundos)),
      titulo: '🔔 Notificación de prueba',
      cuerpo: 'Así te avisaremos un día antes de tus estrenos favoritos.',
      payload: 'prueba',
      canal: _canalEstrenos,
    );
  }

  /// Avisos que siguen pendientes en este celular.
  static Future<List<PendingNotificationRequest>> pendientes() async {
    if (!disponible) return [];
    await inicializar();
    return _plugin.pendingNotificationRequests();
  }

  static String _hora(DateTime d) {
    final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
    return '$h:${d.minute.toString().padLeft(2, '0')} ${d.hour < 12 ? 'AM' : 'PM'}';
  }
}
