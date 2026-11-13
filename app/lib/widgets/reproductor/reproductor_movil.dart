import 'package:flutter/widgets.dart';
import 'package:youtube_player_iframe/youtube_player_iframe.dart';

/// Reproductor para Android: YouTube dentro de un WebView.
class ReproductorYoutube extends StatefulWidget {
  const ReproductorYoutube({super.key, required this.videoId});

  final String videoId;

  @override
  State<ReproductorYoutube> createState() => _ReproductorYoutubeState();
}

class _ReproductorYoutubeState extends State<ReproductorYoutube> {
  late final _controlador = YoutubePlayerController.fromVideoId(
    videoId: widget.videoId,
    autoPlay: true,
    params: const YoutubePlayerParams(
      showFullscreenButton: true,
      strictRelatedVideos: true,
      showVideoAnnotations: false,
    ),
  );

  @override
  void dispose() {
    _controlador.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      YoutubePlayer(controller: _controlador, aspectRatio: 16 / 9);
}
