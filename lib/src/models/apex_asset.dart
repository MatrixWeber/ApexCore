import 'package:cloud_firestore/cloud_firestore.dart';

enum AssetType {
  image,
  motion;

  String get firestoreValue {
    return switch (this) {
      AssetType.image => 'image',
      AssetType.motion => 'motion',
    };
  }

  static AssetType fromFirestore(Object? value) {
    return switch (value) {
      'motion' => AssetType.motion,
      _ => AssetType.image,
    };
  }
}

class ApexAsset {
  const ApexAsset({
    required this.id,
    required this.title,
    required this.description,
    required this.type,
    required this.previewImageUrl,
    required this.previewVideoUrl,
    required this.categories,
    required this.createdAt,
    required this.likesCount,
    required this.isFeatured,
    required this.isActive,
    required this.price,
    required this.currency,
    required this.isPaid,
    required this.packageUrl,
  });

  final String id;
  final String title;
  final String description;
  final AssetType type;
  final String previewImageUrl;
  final String? previewVideoUrl;
  final List<String> categories;
  final DateTime? createdAt;
  final int likesCount;
  final bool isFeatured;
  final bool isActive;
  final double price;
  final String currency;
  final bool isPaid;
  final String packageUrl;

  bool get hasVideoPreview {
    final url = previewVideoUrl;
    return type == AssetType.motion && url != null && url.isNotEmpty;
  }

  factory ApexAsset.fromDocument(
    DocumentSnapshot<Map<String, dynamic>> document,
  ) {
    return ApexAsset.fromMap(document.id, document.data() ?? const {});
  }

  factory ApexAsset.fromMap(String id, Map<String, dynamic> data) {
    return ApexAsset(
      id: id,
      title: _readString(data['title']),
      description: _readString(data['description']),
      type: AssetType.fromFirestore(data['type']),
      previewImageUrl: _readString(data['previewImageUrl']),
      previewVideoUrl: _readNullableString(data['previewVideoUrl']),
      categories: _readStringList(data['categories']),
      createdAt: _readDate(data['createdAt']),
      likesCount: _readInt(data['likesCount']),
      isFeatured: data['isFeatured'] == true,
      isActive: data['isActive'] != false,
      price: _readDouble(data['price']),
      currency: _readString(data['currency'], fallback: 'EUR'),
      isPaid: data['isPaid'] == true,
      packageUrl: _readString(data['packageUrl']),
    );
  }

  ApexAsset copyWith({
    String? id,
    String? title,
    String? description,
    AssetType? type,
    String? previewImageUrl,
    String? previewVideoUrl,
    List<String>? categories,
    DateTime? createdAt,
    int? likesCount,
    bool? isFeatured,
    bool? isActive,
    double? price,
    String? currency,
    bool? isPaid,
    String? packageUrl,
  }) {
    return ApexAsset(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      type: type ?? this.type,
      previewImageUrl: previewImageUrl ?? this.previewImageUrl,
      previewVideoUrl: previewVideoUrl ?? this.previewVideoUrl,
      categories: categories ?? this.categories,
      createdAt: createdAt ?? this.createdAt,
      likesCount: likesCount ?? this.likesCount,
      isFeatured: isFeatured ?? this.isFeatured,
      isActive: isActive ?? this.isActive,
      price: price ?? this.price,
      currency: currency ?? this.currency,
      isPaid: isPaid ?? this.isPaid,
      packageUrl: packageUrl ?? this.packageUrl,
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

  static int _readInt(Object? value) {
    if (value is int) {
      return value;
    }
    if (value is num) {
      return value.round();
    }
    return 0;
  }

  static double _readDouble(Object? value) {
    if (value is num) {
      return value.toDouble();
    }
    return 0;
  }
}
