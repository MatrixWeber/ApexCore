import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:apex_core/src/models/interaction_state.dart';
import 'package:apex_core/src/models/saved_asset.dart';
import 'package:apex_core/src/models/apex_asset.dart';

abstract interface class InteractionRepository {
  Future<InteractionState> loadForAssets(List<ApexAsset> assets);

  Future<void> setLiked(ApexAsset asset, {required bool liked});

  Future<void> setSaved(ApexAsset asset, {required bool saved});

  Future<List<SavedAsset>> loadSavedAssets({int limit = 50});
}

class FirestoreInteractionRepository implements InteractionRepository {
  const FirestoreInteractionRepository({
    required FirebaseFirestore firestore,
    required FirebaseAuth auth,
  })  : _firestore = firestore,
        _auth = auth;

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  @override
  Future<InteractionState> loadForAssets(List<ApexAsset> assets) async {
    final userId = _auth.currentUser?.uid;
    if (userId == null || assets.isEmpty) {
      return const InteractionState.empty();
    }

    final likedIds = <String>{};
    final savedIds = <String>{};
    final assetIds = assets.map((asset) => asset.id).toList(growable: false);

    for (final chunk in _chunks(assetIds, 10)) {
      final likes = await _firestore
          .collection('likes')
          .where('userId', isEqualTo: userId)
          .where('assetId', whereIn: chunk)
          .get();
      likedIds.addAll(_assetIdsFrom(likes.docs));

      final saves = await _firestore
          .collection('saves')
          .where('userId', isEqualTo: userId)
          .where('assetId', whereIn: chunk)
          .get();
      savedIds.addAll(_assetIdsFrom(saves.docs));
    }

    return InteractionState(
      likedAssetIds: likedIds,
      savedAssetIds: savedIds,
    );
  }

  @override
  Future<void> setLiked(ApexAsset asset, {required bool liked}) async {
    final userId = _requireUserId();
    final reference = _firestore.collection('likes').doc(_docId(userId, asset.id));

    if (!liked) {
      await reference.delete();
      return;
    }

    await reference.set(<String, Object?>{
      'userId': userId,
      'assetId': asset.id,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<void> setSaved(ApexAsset asset, {required bool saved}) async {
    final userId = _requireUserId();
    final reference = _firestore.collection('saves').doc(_docId(userId, asset.id));

    if (!saved) {
      await reference.delete();
      return;
    }

    await reference.set(SavedAsset.fromAsset(asset, userId).toFirestore());
  }

  @override
  Future<List<SavedAsset>> loadSavedAssets({int limit = 50}) async {
    final userId = _auth.currentUser?.uid;
    if (userId == null) {
      return const [];
    }

    final snapshot = await _firestore
        .collection('saves')
        .where('userId', isEqualTo: userId)
        .orderBy('createdAt', descending: true)
        .limit(limit)
        .get();

    return snapshot.docs.map(SavedAsset.fromDocument).toList();
  }

  String _requireUserId() {
    final userId = _auth.currentUser?.uid;
    if (userId == null) {
      throw StateError('A signed-in user is required for likes and saves.');
    }
    return userId;
  }

  String _docId(String userId, String assetId) => '${userId}_$assetId';

  Iterable<List<String>> _chunks(List<String> values, int size) sync* {
    for (var index = 0; index < values.length; index += size) {
      final end = index + size > values.length ? values.length : index + size;
      yield values.sublist(index, end);
    }
  }

  Set<String> _assetIdsFrom(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> documents,
  ) {
    return documents
        .map((document) => document.data()['assetId'])
        .whereType<String>()
        .toSet();
  }
}

class EmptyInteractionRepository implements InteractionRepository {
  const EmptyInteractionRepository();

  @override
  Future<InteractionState> loadForAssets(List<ApexAsset> assets) async {
    return const InteractionState.empty();
  }

  @override
  Future<void> setLiked(ApexAsset asset, {required bool liked}) async {
    throw StateError('Firebase is not configured yet.');
  }

  @override
  Future<void> setSaved(ApexAsset asset, {required bool saved}) async {
    throw StateError('Firebase is not configured yet.');
  }

  @override
  Future<List<SavedAsset>> loadSavedAssets({int limit = 50}) async {
    return const [];
  }
}
