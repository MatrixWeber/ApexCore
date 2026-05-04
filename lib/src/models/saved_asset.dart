import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:apex_core/src/models/apex_asset.dart';

class SavedAsset {
  const SavedAsset({
    required this.userId,
    required this.assetId,
    required this.title,
    required this.description,
    required this.type,
    required this.previewImageUrl,
    required this.previewVideoUrl,
    required this.categories,
    required this.createdAt,
    required this.isPaid,
    required this.price,
    required this.currency,
  });

  final String userId;
  final String assetId;
  final String title;
  final String description;
  final AssetType type;
  final String previewImageUrl;
  final String? previewVideoUrl;
  final List<String> categories;
  final DateTime? createdAt;
  final bool isPaid;
  final double price;
  final String currency;

  factory SavedAsset.fromAsset(ApexAsset asset, String userId) {
    return SavedAsset(
      userId: userId,
      assetId: asset.id,
      title: asset.title,
      description: asset.description,
      type: asset.type,
      previewImageUrl: asset.previewImageUrl,
      previewVideoUrl: asset.previewVideoUrl,
      categories: asset.categories,
      createdAt: null,
      isPaid: asset.isPaid,
      price: asset.price,
      currency: asset.currency,
    );
  }

  factory SavedAsset.fromDocument(
    DocumentSnapshot<Map<String, dynamic>> document,
  ) {
    final data = document.data() ?? const <String, dynamic>{};
    return SavedAsset(
      userId: _readString(data['userId']),
      assetId: _readString(data['assetId']),
      title: _readString(data['title']),
      description: _readString(data['description']),
      type: AssetType.fromFirestore(data['type']),
      previewImageUrl: _readString(data['previewImageUrl']),
      previewVideoUrl: _readNullableString(data['previewVideoUrl']),
      categories: _readStringList(data['categories']),
      createdAt: _readDate(data['createdAt']),
      isPaid: data['isPaid'] == true,
      price: _readDouble(data['price']),
      currency: _readString(data['currency'], fallback: 'EUR'),
    );
  }

  Map<String, Object?> toFirestore() {
    return <String, Object?>{
      'userId': userId,
      'assetId': assetId,
      'title': title,
      'description': description,
      'type': type.firestoreValue,
      'previewImageUrl': previewImageUrl,
      'previewVideoUrl': previewVideoUrl ?? '',
      'categories': categories,
      'createdAt': FieldValue.serverTimestamp(),
      'isPaid': isPaid,
      'price': price,
      'currency': currency,
    };
  }

  ApexAsset toAsset() {
    return ApexAsset(
      id: assetId,
      title: title,
      description: description,
      type: type,
      previewImageUrl: previewImageUrl,
      previewVideoUrl: previewVideoUrl,
      categories: categories,
      createdAt: createdAt,
      likesCount: 0,
      isFeatured: false,
      isActive: true,
      price: price,
      currency: currency,
      isPaid: isPaid,
      packageUrl: '',
    );
  }

  static String _readString(Object? value, {String fallback = ''}) {
    if (value is String) {
      return value;
    }
    return fallback;
  }

  static String? _readNullableString(Object? value) {
    if (value is String && value.isNotEmpty) {
      return value;
    }
    return null;
  }

  static List<String> _readStringList(Object? value) {
    if (value is Iterable) {
      return value.whereType<String>().toList(growable: false);
    }
    return const [];
  }

  static DateTime? _readDate(Object? value) {
    if (value is Timestamp) {
      return value.toDate();
    }
    if (value is DateTime) {
      return value;
    }
    return null;
  }

  static double _readDouble(Object? value) {
    if (value is num) {
      return value.toDouble();
    }
    return 0;
  }
}
