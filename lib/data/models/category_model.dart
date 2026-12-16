class CategoryModel {
  final int? id;
  final String name;
  final String type; // 'expense' | 'income'
  final int iconCode;
  final int colorValue;
  final bool isDefault;
  final String createdAt;

  const CategoryModel({
    this.id,
    required this.name,
    required this.type,
    required this.iconCode,
    required this.colorValue,
    this.isDefault = false,
    required this.createdAt,
  });

  factory CategoryModel.fromMap(Map<String, dynamic> map) {
    return CategoryModel(
      id: map['id'] as int?,
      name: map['name'] as String,
      type: map['type'] as String,
      iconCode: map['icon_code'] as int,
      colorValue: map['color_value'] as int,
      isDefault: (map['is_default'] as int? ?? 0) == 1,
      createdAt: map['created_at'] as String? ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'name': name,
      'type': type,
      'icon_code': iconCode,
      'color_value': colorValue,
      'is_default': isDefault ? 1 : 0,
      'created_at': createdAt,
    };
  }

  CategoryModel copyWith({
    int? id,
    String? name,
    String? type,
    int? iconCode,
    int? colorValue,
    bool? isDefault,
    String? createdAt,
  }) {
    return CategoryModel(
      id: id ?? this.id,
      name: name ?? this.name,
      type: type ?? this.type,
      iconCode: iconCode ?? this.iconCode,
      colorValue: colorValue ?? this.colorValue,
      isDefault: isDefault ?? this.isDefault,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
