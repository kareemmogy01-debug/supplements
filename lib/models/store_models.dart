class AppUser {
  final String uid;
  final String username;
  final String email;
  final String phone;
  final String address;
  final String role; // 'admin', 'staff', 'customer'

  const AppUser({
    required this.uid,
    required this.username,
    required this.email,
    required this.phone,
    required this.address,
    required this.role,
  });

  bool get isAdmin => role.toLowerCase() == 'admin';
  bool get isStaff => role.toLowerCase() == 'staff';
  bool get canManageProducts => isAdmin || isStaff;

  String get badgeLabel => role.toUpperCase();

  factory AppUser.fromMap(String uid, Map<String, dynamic> map) {
    return AppUser(
      uid: uid,
      username: (map['username'] ?? '').toString(),
      email: (map['email'] ?? '').toString(),
      phone: (map['phone'] ?? '').toString(),
      address: (map['address'] ?? '').toString(),
      role: (map['role'] ?? 'customer').toString(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'username': username,
      'email': email,
      'phone': phone,
      'address': address,
      'role': role,
    };
  }
}

class SupplementProduct {
  final String id;
  final String name;
  final String brand;
  final String category;
  final String flavor;
  final double price;
  final int quantity;
  final String imageUrl;
  final String description;

  const SupplementProduct({
    required this.id,
    required this.name,
    required this.brand,
    required this.category,
    this.flavor = '',
    required this.price,
    required this.quantity,
    this.imageUrl = '',
    this.description = '',
  });

  factory SupplementProduct.fromMap(String id, Map<String, dynamic> map) {
    final rawPrice = map['price'];
    final parsedPrice = rawPrice is num
        ? rawPrice.toDouble()
        : double.tryParse(rawPrice?.toString() ?? '0') ?? 0.0;

    final rawQty = map['quantity'];
    final parsedQty = rawQty is int
        ? rawQty
        : int.tryParse(rawQty?.toString() ?? '0') ?? 0;

    return SupplementProduct(
      id: id,
      name: (map['name'] ?? '').toString(),
      brand: (map['brand'] ?? '').toString(),
      category: (map['category'] ?? 'Protein').toString(),
      flavor: (map['flavor'] ?? '').toString(),
      price: parsedPrice,
      quantity: parsedQty,
      imageUrl: (map['image_url'] ?? map['imageUrl'] ?? '').toString(),
      description: (map['description'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'brand': brand,
      'category': category,
      'flavor': flavor,
      'price': price,
      'quantity': quantity,
      'image_url': imageUrl,
      'description': description,
    };
  }
}

class CartItem {
  final SupplementProduct product;
  int count;

  CartItem({
    required this.product,
    this.count = 1,
  });

  double get subtotal => product.price * count;
}