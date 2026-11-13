import 'dart:ui_web' as ui_web;

import 'package:flutter/widgets.dart';
import 'package:web/web.dart' as web;

final _tiposRegistrados = <String>{};

/// Reproductor para web: inserta el <iframe> oficial de YouTube en la página.
class ReproductorYoutube extends StatelessWidget {
  const ReproductorYoutube({super.key, required this.videoId});

  final String videoId;

  @override
  Widget build(BuildContext context) {
    final tipo = 'youtube-$videoId';
    if (_tiposRegistrados.add(tipo)) {
      ui_web.platformViewRegistry.registerViewFactory(tipo, (int _) {
        final iframe = web.HTMLIFrameElement()
          ..src =
              'https://www.youtube-nocookie.com/embed/$videoId?autoplay=1&rel=0&playsinline=1'
          ..allow = 'autoplay; encrypted-media; picture-in-picture; fullscreen'
          ..allowFullscreen = true;
        iframe.style
          ..border = '0'
          ..width = '100%'
          ..height = '100%';
        return iframe;
      });
    }
    return HtmlElementView(viewType: tipo);
  }
}
