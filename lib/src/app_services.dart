import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:apex_core/src/data/admin_asset_repository.dart';
import 'package:apex_core/src/data/asset_repository.dart';
import 'package:apex_core/src/data/interaction_repository.dart';
import 'package:apex_core/src/firebase/firebase_bootstrap.dart';
import 'package:apex_core/src/services/analytics_service.dart';
import 'package:apex_core/src/services/auth_service.dart';

class AppServices {
  const AppServices({
    required this.firebaseReady,
    required this.setupMessage,
    required this.auth,
    required this.assets,
    required this.interactions,
    required this.adminAssets,
    required this.analytics,
  });

  final bool firebaseReady;
  final String? setupMessage;
  final AuthService auth;
  final AssetRepository assets;
  final InteractionRepository interactions;
  final AdminAssetRepository adminAssets;
  final ApexAnalytics analytics;

  static Future<AppServices> bootstrap() async {
    final result = await FirebaseBootstrap.initialize();
    if (!result.ready) {
      return unconfigured(result.message);
    }

    final firestore = FirebaseFirestore.instance;
    final auth = AuthService.firebase(
      FirebaseAuth.instance,
      GoogleSignIn(scopes: const ['email', 'profile']),
    );
    final analytics = ApexAnalytics(FirebaseAnalytics.instance);

    return AppServices(
      firebaseReady: true,
      setupMessage: null,
      auth: auth,
      assets: FirestoreAssetRepository(firestore),
      interactions: FirestoreInteractionRepository(
        firestore: firestore,
        auth: FirebaseAuth.instance,
      ),
      adminAssets: FirestoreAdminAssetRepository(
        firestore: firestore,
        auth: FirebaseAuth.instance,
      ),
      analytics: analytics,
    );
  }

  static AppServices unconfigured(String? message) {
    return AppServices(
      firebaseReady: false,
      setupMessage: message,
      auth: const AuthService.disabled(),
      assets: const EmptyAssetRepository(),
      interactions: const EmptyInteractionRepository(),
      adminAssets: const DisabledAdminAssetRepository(),
      analytics: const ApexAnalytics.disabled(),
    );
  }

  @visibleForTesting
  factory AppServices.test({
    AssetRepository assets = const EmptyAssetRepository(),
    InteractionRepository interactions = const EmptyInteractionRepository(),
    AdminAssetRepository adminAssets = const DisabledAdminAssetRepository(),
  }) {
    return AppServices(
      firebaseReady: false,
      setupMessage: 'Firebase is disabled for this test.',
      auth: const AuthService.disabled(),
      assets: assets,
      interactions: interactions,
      adminAssets: adminAssets,
      analytics: const ApexAnalytics.disabled(),
    );
  }
}
