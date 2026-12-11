const Object _unset = Object();

/// `suppliers` tablosunu temsil eden veri modeli.
class SupplierModel {
  const SupplierModel({this.id, required this.name, this.phone, this.email});

  final int? id;
  final String name;
  final String? phone;
  final String? email;

  factory SupplierModel.fromMap(Map<String, dynamic> map) {
    return SupplierModel(
      id: map['id'] as int?,
      name: map['name'] as String,
      phone: map['phone'] as String?,
      email: map['email'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      if (id != null) 'id': id,
      'name': name,
      'phone': phone,
      'email': email,
    };
  }

  SupplierModel copyWith({
    int? id,
    String? name,
    Object? phone = _unset,
    Object? email = _unset,
  }) {
    return SupplierModel(
      id: id ?? this.id,
      name: name ?? this.name,
      phone: identical(phone, _unset) ? this.phone : phone as String?,
      email: identical(email, _unset) ? this.email : email as String?,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is SupplierModel &&
        other.id == id &&
        other.name == name &&
        other.phone == phone &&
        other.email == email;
  }

  @override
  int get hashCode => Object.hash(id, name, phone, email);

  @override
  String toString() =>
      'SupplierModel(id: $id, name: $name, phone: $phone, email: $email)';
}
