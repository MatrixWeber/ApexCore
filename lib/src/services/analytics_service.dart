import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:apex_core/src/models/apex_asset.dart';

class ApexAnalytics {
  const ApexAnalytics(this._analytics);

  const ApexAnalytics.disabled() : _analytics = null;

  final FirebaseAnalytics? _analytics;

  Future<void> assetView(ApexAsset asset) {
    return _logAssetEvent('asset_view', asset);
  }

  Future<void> openDetail(ApexAsset asset) {
    return _logAssetEvent('open_detail', asset);
  }

  Future<void> like(ApexAsset asset) {
    return _logAssetEvent('like', asset);
  }

  Future<void> save(ApexAsset asset) {
    return _logAssetEvent('save', asset);
  }

  Future<void> _logAssetEvent(String name, ApexAsset asset) async {
    final analytics = _analytics;
    if (analytics == null) {
      return;
    }

    await analytics.logEvent(
      name: name,
      parameters: <String, Object>{
        'asset_id': asset.id,
        'asset_type': asset.type.firestoreValue,
        'is_paid': asset.isPaid ? 1 : 0,
      },
    );
  }
}
