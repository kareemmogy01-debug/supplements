import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/store_models.dart';

class FirebaseStoreService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;
   
      CollectionReference get _usersCol =>_db.collection('users');
      CollectionReference get _productsCol =>_db.collection('products');
      CollectionReference get _ordersCol =>_db.collection('orders');


  User? get currentFirebaseUser => _auth.currentUser;

  Future<AppUser?> loadCurrentSignedInUser() async {
    final user = _auth.currentUser;
    if (user == null) return null;
    return await getCurrentAppUser(user.uid);
  }

  Future<AppUser> registerUser({
    required String username,
    required String email,
    required String password,
    required String phone,
    required String address,
  }) async {
    final cred = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final uid = cred.user!.uid;

    final existingUsers = await _usersCol.limit(1).get();
    final assignedRole = existingUsers.docs.isEmpty ? 'admin' : 'customer';

    final userData = {
      'username': username.trim(),
      'email': email.trim(),
      'phone': phone.trim(),
      'address': address.trim(),
      'role': assignedRole,
      'created_at': FieldValue.serverTimestamp(),
    };

    await _usersCol.doc(uid).set(userData);
    return AppUser.fromMap(uid, userData);
  }

  Future<AppUser> signInUser({
    required String email,
    required String password,
  }) async {
    final cred = await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    return await getCurrentAppUser(cred.user!.uid);
  }

  Future<AppUser> getCurrentAppUser(String uid) async {
    final doc = await _usersCol.doc(uid).get();
    if (!doc.exists || doc.data() == null) {
      final email = _auth.currentUser?.email ?? '';
      final fallbackName =
          email.contains('@') ? email.split('@').first : 'User';
      final fallback = {
        'username': fallbackName,
        'email': email,
        'phone': '',
        'address': '',
        'role': 'customer',
      };
      await _usersCol.doc(uid).set(fallback);
      return AppUser.fromMap(uid, fallback);
    }
   final rawData = doc.data();
final userMap = rawData is Map<String, dynamic>
    ? rawData
    : (rawData is Map ? Map<String, dynamic>.from(rawData) : <String, dynamic>{});
return AppUser.fromMap(uid, userMap);
  }

  Future<void> signOut() async {
    await _auth.signOut();
  }

  Stream<List<SupplementProduct>> streamProducts() {
    return _productsCol.snapshots().map((snapshot) {
      return snapshot.docs
        .map((doc) {
  final raw = doc.data();
  final map = raw is Map<String, dynamic>
      ? raw
      : (raw is Map ? Map<String, dynamic>.from(raw) : <String, dynamic>{});
  return SupplementProduct.fromMap(doc.id, map);
}).toList();
    });
  }

  Future<void> addProduct(SupplementProduct product) async {
    final data = product.toMap();
    data['created_at'] = FieldValue.serverTimestamp();
    await _productsCol.add(data);
  }

  Future<void> updateProduct(SupplementProduct product) async {
    await _productsCol.doc(product.id).update(product.toMap());
  }

  Future<void> deleteProduct(String productId) async {
    await _productsCol.doc(productId).delete();
  }

  Stream<List<AppUser>> streamAllUsers() {
    return _usersCol.snapshots().map((snap) {
   return snap.docs.map((d) {
  final raw = d.data();
  final map = raw is Map<String, dynamic>
      ? raw
      : (raw is Map ? Map<String, dynamic>.from(raw) : <String, dynamic>{});
  return AppUser.fromMap(d.id, map);
}).toList();
    });
  }

  Future<void> updateUserRole(String targetUid, String newRole) async {
    await _usersCol.doc(targetUid).update({'role': newRole});
  }

  Future<void> placeOrder({
    required AppUser user,
    required String customerName,
    required String phone,
    required String address,
    required String paymentMethod,
    required double totalAmount,
    required List<CartItem> cartItems,
  }) async {
    await _db.runTransaction((transaction) async {
      for (final item in cartItems) {
        final prodRef = _productsCol.doc(item.product.id);
        final prodSnap = await transaction.get(prodRef);
        if (prodSnap.exists) {
          final rawDoc = prodSnap.data();
          final docMap = rawDoc is Map<String, dynamic>
              ? rawDoc
              : (rawDoc is Map
                  ? Map<String, dynamic>.from(rawDoc)
                  : <String, dynamic>{});
          final rawQty = docMap['quantity'];
          final currentQty = rawQty is num
              ? rawQty.toInt()
              : int.tryParse(rawQty?.toString() ?? '0') ?? 0;
          final nextQty = (currentQty - item.count).clamp(0, 999999);
          transaction.update(prodRef, {'quantity': nextQty});
        }
      }

      final newOrderRef = _ordersCol.doc();
      transaction.set(newOrderRef, {
        'customer_id': user.uid,
        'customer_name': customerName,
        'phone': phone,
        'address': address,
        'payment_method': paymentMethod,
        'total_amount': totalAmount,
        'status': 'Pending',
        'items': cartItems
            .map((e) => {
                  'product_id': e.product.id,
                  'name': e.product.name,
                  'price': e.product.price,
                  'count': e.count,
                })
            .toList(),
        'created_at': FieldValue.serverTimestamp(),
      });
    });
  }

  Stream<QuerySnapshot> streamOrders(AppUser user) {
    if (user.canManageProducts) {
      return _ordersCol.orderBy('created_at', descending: true).snapshots();
    }
    return _ordersCol.where('customer_id', isEqualTo: user.uid).snapshots();
  }
}