import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:apex_core/src/models/apex_asset.dart';

class AssetPage {
  const AssetPage({
    required this.assets,
    required this.cursor,
    required this.hasMore,
  });

  final List<ApexAsset> assets;
  final Object? cursor;
  final bool hasMore;
}

abstract interface class AssetRepository {
  Future<AssetPage> fetchFeedPage({Object? cursor, int limit = 10});
}

class FirestoreAssetRepository implements AssetRepository {
  const FirestoreAssetRepository(this._firestore);

  final FirebaseFirestore _firestore;

  @override
  Future<AssetPage> fetchFeedPage({Object? cursor, int limit = 10}) async {
    Query<Map<String, dynamic>> query = _firestore
        .collection('assets')
        .where('isActive', isEqualTo: true)
        .orderBy('isFeatured', descending: true)
        .orderBy('createdAt', descending: true)
        .limit(limit);

    if (cursor is DocumentSnapshot<Map<String, dynamic>>) {
      query = query.startAfterDocument(cursor);
    }

    final snapshot = await query.get();
    final assets = snapshot.docs.map(ApexAsset.fromDocument).toList();

    return AssetPage(
      assets: assets,
      cursor: snapshot.docs.isEmpty ? cursor : snapshot.docs.last,
      hasMore: snapshot.docs.length == limit,
    );
  }
}

class EmptyAssetRepository implements AssetRepository {
  const EmptyAssetRepository();

  @override
  Future<AssetPage> fetchFeedPage({Object? cursor, int limit = 10}) async {
    return const AssetPage(assets: [], cursor: null, hasMore: false);
  }
}
