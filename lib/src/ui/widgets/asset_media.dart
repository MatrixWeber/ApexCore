import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import 'package:apex_core/src/models/apex_asset.dart';

class AssetMedia extends StatelessWidget {
  const AssetMedia({
    super.key,
    required this.asset,
    required this.active,
    this.borderRadius = BorderRadius.zero,
  });

  final ApexAsset asset;
  final bool active;
  final BorderRadius borderRadius;

  @override
  Widget build(BuildContext context) {
    final videoUrl = asset.previewVideoUrl;

    return ClipRRect(
      borderRadius: borderRadius,
      child: ColoredBox(
        color: const Color(0xFF0F111A),
        child: asset.hasVideoPreview && videoUrl != null
            ? MotionPreview(
                videoUrl: videoUrl,
                fallbackImageUrl: asset.previewImageUrl,
                active: active,
              )
            : NetworkImagePreview(imageUrl: asset.previewImageUrl),
      ),
    );
  }
}

class NetworkImagePreview extends StatelessWidget {
  const NetworkImagePreview({super.key, required this.imageUrl});

  final String imageUrl;

  @override
  Widget build(BuildContext context) {
    if (imageUrl.isEmpty) {
      return const _MediaError(message: 'No preview image URL');
    }

    return Image.network(
      imageUrl,
      fit: BoxFit.cover,
      width: double.infinity,
      height: double.infinity,
      loadingBuilder: (context, child, loadingProgress) {
        if (loadingProgress == null) {
          return child;
        }
        return const Center(child: CircularProgressIndicator.adaptive());
      },
      errorBuilder: (context, error, stackTrace) {
        return const _MediaError(message: 'Preview image unavailable');
      },
    );
  }
}

class MotionPreview extends StatefulWidget {
  const MotionPreview({
    super.key,
    required this.videoUrl,
    required this.fallbackImageUrl,
    required this.active,
  });

  final String videoUrl;
  final String fallbackImageUrl;
  final bool active;

  @override
  State<MotionPreview> createState() => _MotionPreviewState();
}

class _MotionPreviewState extends State<MotionPreview> {
  VideoPlayerController? _controller;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _initialize();
  }

  @override
  void didUpdateWidget(covariant MotionPreview oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.videoUrl != widget.videoUrl) {
      _disposeController();
      _initialize();
      return;
    }

    _syncPlayback();
  }

  Future<void> _initialize() async {
    final uri = Uri.tryParse(widget.videoUrl);
    if (uri == null || uri.scheme != 'https') {
      setState(() => _error = ArgumentError('Video URL must be HTTPS.'));
      return;
    }

    final controller = VideoPlayerController.networkUrl(uri);
    _controller = controller;

    try {
      await controller.initialize();
      if (!mounted || _controller != controller) {
        return;
      }
      await controller.setLooping(true);
      await controller.setVolume(0);
      if (widget.active) {
        await controller.play();
      }
      if (mounted) {
        setState(() => _error = null);
      }
    } on Exception catch (error) {
      if (mounted) {
        setState(() => _error = error);
      }
    }
  }

  Future<void> _syncPlayback() async {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) {
      return;
    }

    try {
      if (widget.active && !controller.value.isPlaying) {
        await controller.play();
      } else if (!widget.active && controller.value.isPlaying) {
        await controller.pause();
      }
    } on Exception catch (error) {
      if (mounted) {
        setState(() => _error = error);
      }
    }
  }

  @override
  void dispose() {
    _disposeController();
    super.dispose();
  }

  void _disposeController() {
    final controller = _controller;
    _controller = null;
    controller?.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;

    if (_error != null || controller == null || !controller.value.isInitialized) {
      return Stack(
        fit: StackFit.expand,
        children: [
          NetworkImagePreview(imageUrl: widget.fallbackImageUrl),
          const Align(
            alignment: Alignment.center,
            child: Icon(Icons.play_circle_fill_rounded, size: 64),
          ),
        ],
      );
    }

    return FittedBox(
      fit: BoxFit.cover,
      child: SizedBox(
        width: controller.value.size.width,
        height: controller.value.size.height,
        child: VideoPlayer(controller),
      ),
    );
  }
}

class _MediaError extends StatelessWidget {
  const _MediaError({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.broken_image_outlined, size: 42),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ],
        ),
      ),
    );
  }
}
