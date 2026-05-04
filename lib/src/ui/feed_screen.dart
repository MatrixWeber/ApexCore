import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:apex_core/src/app_services.dart';
import 'package:apex_core/src/models/interaction_state.dart';
import 'package:apex_core/src/models/apex_asset.dart';
import 'package:apex_core/src/ui/common.dart';
import 'package:apex_core/src/ui/detail_screen.dart';
import 'package:apex_core/src/ui/widgets/asset_media.dart';

class FeedScreen extends StatefulWidget {
  const FeedScreen({super.key, required this.services});

  final AppServices services;

  @override
  State<FeedScreen> createState() => _FeedScreenState();
}

class _FeedScreenState extends State<FeedScreen> {
  final _pageController = PageController();
  final _interactionByAssetId = <String, AssetInteractionFlags>{};

  List<ApexAsset> _assets = const [];
  Object? _cursor;
  bool _loading = true;
  bool _loadingMore = false;
  bool _hasMore = true;
  int _currentIndex = 0;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadInitial();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _loadInitial() async {
    setState(() {
      _loading = true;
      _error = null;
      _assets = const [];
      _cursor = null;
      _hasMore = true;
      _currentIndex = 0;
      _interactionByAssetId.clear();
    });

    await _loadNextPage(replace: true);
  }

  Future<void> _loadNextPage({bool replace = false}) async {
    if (_loadingMore || (!_hasMore && !replace)) {
      return;
    }

    setState(() => _loadingMore = true);

    try {
      final page = await widget.services.assets.fetchFeedPage(
        cursor: replace ? null : _cursor,
        limit: 8,
      );
      final interactions = await widget.services.interactions.loadForAssets(
        page.assets,
      );

      if (!mounted) {
        return;
      }

      setState(() {
        _assets = replace ? page.assets : [..._assets, ...page.assets];
        _cursor = page.cursor;
        _hasMore = page.hasMore;
        _loading = false;
        _loadingMore = false;
        _mergeInteractions(page.assets, interactions);
      });

      if (_assets.isNotEmpty) {
        _logVisibleAsset();
        _precacheNext();
      }
    } on FirebaseException catch (error) {
      _showLoadError(error.message ?? error.code);
    } on StateError catch (error) {
      _showLoadError(error.message);
    }
  }

  void _mergeInteractions(
    List<ApexAsset> assets,
    InteractionState interactions,
  ) {
    for (final asset in assets) {
      _interactionByAssetId[asset.id] = AssetInteractionFlags(
        isLiked: interactions.isLiked(asset.id),
        isSaved: interactions.isSaved(asset.id),
      );
    }
  }

  void _showLoadError(String message) {
    if (!mounted) {
      return;
    }
    setState(() {
      _error = message;
      _loading = false;
      _loadingMore = false;
    });
  }

  void _onPageChanged(int index) {
    setState(() => _currentIndex = index);

    _logVisibleAsset();
    _precacheNext();

    if (_hasMore && index >= _assets.length - 3) {
      _loadNextPage();
    }
  }

  void _logVisibleAsset() {
    if (_assets.isEmpty || _currentIndex >= _assets.length) {
      return;
    }
    widget.services.analytics.assetView(_assets[_currentIndex]);
  }

  void _precacheNext() {
    final nextIndex = _currentIndex + 1;
    if (nextIndex >= _assets.length) {
      return;
    }

    final url = _assets[nextIndex].previewImageUrl;
    if (url.startsWith('https://')) {
      precacheImage(NetworkImage(url), context);
    }
  }

  Future<void> _toggleLike(ApexAsset asset) async {
    final current = _interactionByAssetId[asset.id] ??
        const AssetInteractionFlags.empty();
    final next = !current.isLiked;

    setState(() {
      _interactionByAssetId[asset.id] = current.copyWith(isLiked: next);
    });

    try {
      await widget.services.interactions.setLiked(asset, liked: next);
      if (next) {
        await widget.services.analytics.like(asset);
      }
    } on FirebaseException catch (error) {
      _revertInteraction(asset.id, current, error.message ?? error.code);
    } on StateError catch (error) {
      _revertInteraction(asset.id, current, error.message);
    }
  }

  Future<void> _toggleSave(ApexAsset asset) async {
    final current = _interactionByAssetId[asset.id] ??
        const AssetInteractionFlags.empty();
    final next = !current.isSaved;

    setState(() {
      _interactionByAssetId[asset.id] = current.copyWith(isSaved: next);
    });

    try {
      await widget.services.interactions.setSaved(asset, saved: next);
      if (next) {
        await widget.services.analytics.save(asset);
      }
    } on FirebaseException catch (error) {
      _revertInteraction(asset.id, current, error.message ?? error.code);
    } on StateError catch (error) {
      _revertInteraction(asset.id, current, error.message);
    }
  }

  void _revertInteraction(
    String assetId,
    AssetInteractionFlags previous,
    String message,
  ) {
    if (!mounted) {
      return;
    }
    setState(() => _interactionByAssetId[assetId] = previous);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> _openDetail(ApexAsset asset) async {
    await widget.services.analytics.openDetail(asset);
    if (!mounted) {
      return;
    }
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AssetDetailScreen(asset: asset),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator.adaptive()),
      );
    }

    if (_error != null) {
      return Scaffold(
        appBar: AppBar(title: const Text('ApexCore')),
        body: ApexEmptyState(
          icon: Icons.cloud_off_outlined,
          title: 'Feed konnte nicht geladen werden',
          message: _error!,
          action: FilledButton.icon(
            onPressed: _loadInitial,
            icon: const Icon(Icons.refresh),
            label: const Text('Erneut versuchen'),
          ),
        ),
      );
    }

    if (_assets.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('ApexCore')),
        body: ApexEmptyState(
          icon: Icons.video_library_outlined,
          title: 'Noch keine Assets',
          message: widget.services.firebaseReady
              ? 'Der Feed ist bereit. Lege im Adminbereich Assets mit HTTPS-Medien-URLs an, sobald deine Medien extern gehostet sind.'
              : 'Firebase ist vorbereitet, aber noch nicht aktiviert. Der Feed bleibt bis zur FlutterFire-Konfiguration leer.',
          action: OutlinedButton.icon(
            onPressed: _loadInitial,
            icon: const Icon(Icons.refresh),
            label: const Text('Aktualisieren'),
          ),
        ),
      );
    }

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: _loadInitial,
        child: PageView.builder(
          controller: _pageController,
          scrollDirection: Axis.vertical,
          itemCount: _assets.length,
          onPageChanged: _onPageChanged,
          itemBuilder: (context, index) {
            final asset = _assets[index];
            final flags = _interactionByAssetId[asset.id] ??
                const AssetInteractionFlags.empty();

            return FeedAssetPage(
              asset: asset,
              active: index == _currentIndex,
              isLiked: flags.isLiked,
              isSaved: flags.isSaved,
              onLike: () => _toggleLike(asset),
              onSave: () => _toggleSave(asset),
              onOpenDetail: () => _openDetail(asset),
            );
          },
        ),
      ),
    );
  }
}

class FeedAssetPage extends StatelessWidget {
  const FeedAssetPage({
    super.key,
    required this.asset,
    required this.active,
    required this.isLiked,
    required this.isSaved,
    required this.onLike,
    required this.onSave,
    required this.onOpenDetail,
  });

  final ApexAsset asset;
  final bool active;
  final bool isLiked;
  final bool isSaved;
  final VoidCallback onLike;
  final VoidCallback onSave;
  final VoidCallback onOpenDetail;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onDoubleTap: onLike,
      child: Stack(
        fit: StackFit.expand,
        children: [
          AssetMedia(asset: asset, active: active),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.black54,
                  Colors.transparent,
                  Colors.black87,
                ],
              ),
            ),
          ),
          Positioned(
            left: 20,
            right: 92,
            bottom: 32,
            child: _AssetCopy(asset: asset, onOpenDetail: onOpenDetail),
          ),
          Positioned(
            right: 18,
            bottom: 38,
            child: _ActionRail(
              isLiked: isLiked,
              isSaved: isSaved,
              onLike: onLike,
              onSave: onSave,
              onOpenDetail: onOpenDetail,
            ),
          ),
        ],
      ),
    );
  }
}

class _AssetCopy extends StatelessWidget {
  const _AssetCopy({required this.asset, required this.onOpenDetail});

  final ApexAsset asset;
  final VoidCallback onOpenDetail;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ApexPill(
              label: asset.type == AssetType.motion ? 'Motion' : 'Image',
              icon: asset.type == AssetType.motion
                  ? Icons.play_arrow_rounded
                  : Icons.image_outlined,
            ),
            if (asset.isFeatured) const ApexPill(label: 'Featured'),
            if (asset.isPaid)
              ApexPill(
                label: '${asset.price.toStringAsFixed(2)} ${asset.currency}',
              ),
          ],
        ),
        const SizedBox(height: 14),
        Text(
          asset.title,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: textTheme.headlineMedium?.copyWith(
            fontWeight: FontWeight.w800,
            color: Colors.white,
          ),
        ),
        if (asset.description.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(
            asset.description,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: textTheme.bodyMedium?.copyWith(
              color: Colors.white.withValues(alpha: 0.78),
              height: 1.35,
            ),
          ),
        ],
        const SizedBox(height: 16),
        TextButton.icon(
          onPressed: onOpenDetail,
          icon: const Icon(Icons.open_in_full_rounded),
          label: const Text('Details'),
        ),
      ],
    );
  }
}

class _ActionRail extends StatelessWidget {
  const _ActionRail({
    required this.isLiked,
    required this.isSaved,
    required this.onLike,
    required this.onSave,
    required this.onOpenDetail,
  });

  final bool isLiked;
  final bool isSaved;
  final VoidCallback onLike;
  final VoidCallback onSave;
  final VoidCallback onOpenDetail;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _RoundActionButton(
          icon: isLiked ? Icons.favorite : Icons.favorite_border,
          color: isLiked ? Colors.pinkAccent : Colors.white,
          label: 'Like',
          onPressed: onLike,
        ),
        const SizedBox(height: 14),
        _RoundActionButton(
          icon: isSaved ? Icons.bookmark : Icons.bookmark_border,
          color: isSaved ? Theme.of(context).colorScheme.primary : Colors.white,
          label: 'Save',
          onPressed: onSave,
        ),
        const SizedBox(height: 14),
        _RoundActionButton(
          icon: Icons.info_outline,
          color: Colors.white,
          label: 'Details',
          onPressed: onOpenDetail,
        ),
      ],
    );
  }
}

class _RoundActionButton extends StatelessWidget {
  const _RoundActionButton({
    required this.icon,
    required this.color,
    required this.label,
    required this.onPressed,
  });

  final IconData icon;
  final Color color;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: label,
      button: true,
      child: IconButton.filledTonal(
        onPressed: onPressed,
        icon: Icon(icon, color: color),
        iconSize: 28,
      ),
    );
  }
}
