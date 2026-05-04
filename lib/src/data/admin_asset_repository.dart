import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:apex_core/src/models/admin_asset_draft.dart';

abstract interface class AdminAssetRepository {
  Future<bool> isCurrentUserAdmin();

  Future<String> createAsset(AdminAssetDraft draft);
}

class FirestoreAdminAssetRepository implements AdminAssetRepository {
  const FirestoreAdminAssetRepository({
    required FirebaseFirestore firestore,
    required FirebaseAuth auth,
  })  : _firestore = firestore,
        _auth = auth;

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  @override
  Future<bool> isCurrentUserAdmin() async {
    final userId = _auth.currentUser?.uid;
    if (userId == null) {
      return false;
    }

    final admin = await _firestore
        .collection('config')
        .doc('admins')
        .collection('uids')
        .doc(userId)
        .get();
    return admin.exists;
  }

  @override
  Future<String> createAsset(AdminAssetDraft draft) async {
    final errors = draft.validate();
    if (errors.isNotEmpty) {
      throw ArgumentError(errors.join('\n'));
    }

    if (!await isCurrentUserAdmin()) {
      throw StateError('Only admin users can create assets.');
    }

    final document = await _firestore.collection('assets').add(draft.toFirestore());
    return document.id;
  }
}

class DisabledAdminAssetRepository implements AdminAssetRepository {
  const DisabledAdminAssetRepository();

  @override
  Future<bool> isCurrentUserAdmin() async => false;

  @override
  Future<String> createAsset(AdminAssetDraft draft) async {
    throw StateError('Firebase is not configured yet.');
  }
}
