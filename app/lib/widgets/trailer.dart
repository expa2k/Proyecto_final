import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:youtube_player_iframe/youtube_player_iframe.dart'
    show YoutubePlayerController;

import '../theme/app_theme.dart';
import 'reproductor/reproductor.dart';

/// Tráiler de YouTube que se reproduce dentro de la app.
///
/// Primero muestra la miniatura del video (ligero) y solo crea el
/// reproductor cuando el usuario la toca. Abajo hay un botón para abrirlo
/// en YouTube por si el reproductor interno falla.
class Trailer extends StatefulWidget {
  const Trailer({super.key, required this.url});

  /// Link de YouTube, p. ej. https://www.youtube.com/watch?v=ZTs05eSshng
  final String? url;

  @override
  State<Trailer> createState() => _TrailerState();
}

class _TrailerState extends State<Trailer> {
  bool _reproduciendo = false;
  late final String? _videoId = widget.url == null
      ? null
      : YoutubePlayerController.convertUrlToId(widget.url!);

  Future<void> _abrirEnYoutube() async {
    final uri = Uri.parse('https://www.youtube.com/watch?v=$_videoId');
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication) &&
        mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('No se pudo abrir YouTube')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final id = _videoId;
    if (id == null) {
      return AspectRatio(
        aspectRatio: 16 / 9,
        child: Container(
          color: AppTheme.superficie,
          alignment: Alignment.center,
          child: const Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.videocam_off_outlined,
                size: 40,
                color: AppTheme.textoSuave,
              ),
              SizedBox(height: 8),
              Text(
                'Tráiler no disponible',
                style: TextStyle(color: AppTheme.textoSuave),
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: AspectRatio(
            aspectRatio: 16 / 9,
            child: _reproduciendo
                ? ReproductorYoutube(videoId: id)
                : _miniatura(id),
          ),
        ),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            style: TextButton.styleFrom(foregroundColor: AppTheme.textoSuave),
            onPressed: _abrirEnYoutube,
            icon: const Icon(Icons.open_in_new, size: 16),
            label: const Text('Ver en YouTube'),
          ),
        ),
      ],
    );
  }

  Widget _miniatura(String id) {
    return InkWell(
      onTap: () => setState(() => _reproduciendo = true),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.network(
            'https://i.ytimg.com/vi/$id/hqdefault.jpg',
            fit: BoxFit.cover,
            webHtmlElementStrategy: kIsWeb
                ? WebHtmlElementStrategy.prefer
                : WebHtmlElementStrategy.never,
            errorBuilder: (_, _, _) => Container(color: AppTheme.superficie),
          ),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Colors.transparent, Colors.black54],
              ),
            ),
          ),
          Center(
            child: Container(
              width: 64,
              height: 64,
              decoration: const BoxDecoration(
                color: AppTheme.rojo,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.play_arrow_rounded,
                size: 40,
                color: Colors.white,
              ),
            ),
          ),
          const Positioned(
            left: 14,
            bottom: 12,
            child: Text(
              'Ver tráiler',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
            ),
          ),
        ],
      ),
    );
  }
}
