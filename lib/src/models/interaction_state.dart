class InteractionState {
  const InteractionState({
    required this.likedAssetIds,
    required this.savedAssetIds,
  });

  const InteractionState.empty()
      : likedAssetIds = const <String>{},
        savedAssetIds = const <String>{};

  final Set<String> likedAssetIds;
  final Set<String> savedAssetIds;

  bool isLiked(String assetId) => likedAssetIds.contains(assetId);

  bool isSaved(String assetId) => savedAssetIds.contains(assetId);
}

class AssetInteractionFlags {
  const AssetInteractionFlags({
    required this.isLiked,
    required this.isSaved,
  });

  const AssetInteractionFlags.empty()
      : isLiked = false,
        isSaved = false;

  final bool isLiked;
  final bool isSaved;

  AssetInteractionFlags copyWith({bool? isLiked, bool? isSaved}) {
    return AssetInteractionFlags(
      isLiked: isLiked ?? this.isLiked,
      isSaved: isSaved ?? this.isSaved,
    );
  }
}
