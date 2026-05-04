import 'package:flutter_test/flutter_test.dart';
import 'package:apex_core/src/models/apex_asset.dart';

void main() {
  test('parses Firestore asset metadata safely', () {
    final asset = ApexAsset.fromMap('asset-1', {
      'title': 'Aurora Loop',
      'description': 'Short motion preview',
      'type': 'motion',
      'previewImageUrl': 'https://example.com/preview.webp',
      'previewVideoUrl': 'https://example.com/preview.mp4',
      'categories': ['motion', 'abstract'],
      'likesCount': 7,
      'isFeatured': true,
      'isActive': true,
      'price': 12.5,
      'currency': 'EUR',
      'isPaid': true,
      'packageUrl': 'https://example.com/package.zip',
    });

    expect(asset.id, 'asset-1');
    expect(asset.type, AssetType.motion);
    expect(asset.hasVideoPreview, isTrue);
    expect(asset.categories, ['motion', 'abstract']);
    expect(asset.price, 12.5);
  });
}
