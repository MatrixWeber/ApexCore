import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:apex_core/src/models/apex_asset.dart';

class AdminAssetDraft {
  const AdminAssetDraft({
    required this.title,
    required this.description,
    required this.type,
    required this.previewImageUrl,
    required this.previewVideoUrl,
    required this.categories,
    required this.isFeatured,
    required this.isActive,
    required this.price,
    required this.isPaid,
    required this.packageUrl,
  });

  final String title;
  final String description;
  final AssetType type;
  final String previewImageUrl;
  final String previewVideoUrl;
  final List<String> categories;
  final bool isFeatured;
  final bool isActive;
  final double price;
  final bool isPaid;
  final String packageUrl;

  List<String> validate() {
    final errors = <String>[];

    if (title.trim().isEmpty) {
      errors.add('Title is required.');
    }
    if (title.trim().length > 120) {
      errors.add('Title must be 120 characters or less.');
    }
    if (description.trim().length > 2000) {
      errors.add('Description must be 2000 characters or less.');
    }
    if (!_isHttpsUrl(previewImageUrl)) {
      errors.add('Preview image URL must be a valid HTTPS URL.');
    }
    if (type == AssetType.motion && !_isHttpsUrl(previewVideoUrl)) {
      errors.add('Motion assets need a valid HTTPS preview video URL.');
    }
    if (previewVideoUrl.trim().isNotEmpty && !_isHttpsUrl(previewVideoUrl)) {
      errors.add('Preview video URL must use HTTPS.');
    }
    if (packageUrl.trim().isNotEmpty && !_isHttpsUrl(packageUrl)) {
      errors.add('Package URL must use HTTPS.');
    }
    if (categories.length > 20) {
      errors.add('Use 20 categories or fewer.');
    }
    if (price < 0) {
      errors.add('Price cannot be negative.');
    }

    return errors;
  }

  Map<String, Object?> toFirestore() {
    return <String, Object?>{
      'title': title.trim(),
      'description': description.trim(),
      'type': type.firestoreValue,
      'previewImageUrl': previewImageUrl.trim(),
      'previewVideoUrl': previewVideoUrl.trim(),
      'categories': categories,
      'createdAt': FieldValue.serverTimestamp(),
      'likesCount': 0,
      'isFeatured': isFeatured,
      'isActive': isActive,
      'price': price,
      'currency': 'EUR',
      'isPaid': isPaid,
      'packageUrl': packageUrl.trim(),
    };
  }

  bool _isHttpsUrl(String value) {
    final uri = Uri.tryParse(value.trim());
    return uri != null && uri.scheme == 'https' && uri.hasAuthority;
  }
}

List<String> parseCategories(String value) {
  final seen = <String>{};
  final categories = <String>[];

  for (final raw in value.split(',')) {
    final category = raw.trim();
    if (category.isEmpty || seen.contains(category.toLowerCase())) {
      continue;
    }
    seen.add(category.toLowerCase());
    categories.add(category);
  }

  return categories;
}
