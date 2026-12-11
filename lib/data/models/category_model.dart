const Object _unset = Object();

/// `categories` tablosunu temsil eden veri modeli.
class CategoryModel {
  const CategoryModel({this.id, required this.name, this.description});

  final int? id;
  final String name;
  final String? description;

  factory CategoryModel.fromMap(Map<String, dynamic> map) {
    return CategoryModel(
      id: map['id'] as int?,
      name: map['name'] as String,
      description: map['description'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      if (id != null) 'id': id,
      'name': name,
      'description': description,
    };
  }

  CategoryModel copyWith({
    int? id,
    String? name,
    Object? description = _unset,
  }) {
    return CategoryModel(
      id: id ?? this.id,
      name: name ?? this.name,
      description: identical(description, _unset)
          ? this.description
          : description as String?,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is CategoryModel &&
        other.id == id &&
        other.name == name &&
        other.description == description;
  }

  @override
  int get hashCode => Object.hash(id, name, description);

  @override
  String toString() =>
      'CategoryModel(id: $id, name: $name, description: $description)';
}
