import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../models/store_models.dart';
import '../services/firebase_store_service.dart';
import 'login_screen.dart';

class HomeScreen extends StatefulWidget {
  final AppUser? currentUser;

  const HomeScreen({super.key, this.currentUser});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final FirebaseStoreService _service = FirebaseStoreService();
  final TextEditingController _searchCtrl = TextEditingController();
  late Stream<List<SupplementProduct>> _productsStream;

  AppUser? _user;
  String _selectedCategory = 'الكل';
  String _searchQuery = '';
  final Map<String, CartItem> _cart = {};

  static const Color _bg = Color(0xFFF5F7F8);
  static const Color _teal = Color(0xFF0F766E);
  static const Color _tealSoft = Color(0xFFE6F4F1);
  static const Color _darkText = Color(0xFF111827);
  static const Color _mutedText = Color(0xFF6B7280);

  static const List<String> _categories = [
    'الكل',
    'Protein',
    'Creatine',
    'Vitamins & Health',
    'Weight Gainers',
    'Offers',
  ];

  @override
  void initState() {
    super.initState();
    _productsStream = _service.streamProducts();
    _user = widget.currentUser;
    if (_user == null && _service.currentFirebaseUser != null) {
      _refreshUserFromAuth();
    }
  }

  void _reloadProducts() {
    setState(() => _productsStream = _service.streamProducts());
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _refreshUserFromAuth() async {
    final loaded = await _service.loadCurrentSignedInUser();
    if (mounted && loaded != null) {
      setState(() => _user = loaded);
    }
  }

  Future<AppUser?> _ensureLoggedIn({required String reason}) async {
    if (_user != null) return _user;
    final loggedInUser = await Navigator.push<AppUser>(
      context,
      MaterialPageRoute(
        builder: (_) => LoginScreen(reasonMessage: reason),
      ),
    );
    if (loggedInUser != null && mounted) {
      setState(() => _user = loggedInUser);
    }
    return loggedInUser;
  }

  void _showSnack(String msg, {bool error = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: error ? Colors.red.shade700 : _teal,
      ),
    );
  }

  void _addToCart(SupplementProduct product) {
    if (product.quantity <= 0) {
      _showSnack('المنتج غير متوفر حالياً في المخزون', error: true);
      return;
    }

    setState(() {
      final existing = _cart[product.id];
      if (existing != null) {
        if (existing.count < product.quantity) {
          existing.count += 1;
        } else {
          _showSnack(
            'وصلت للحد الأقصى المتوفر (${product.quantity})',
            error: true,
          );
          return;
        }
      } else {
        _cart[product.id] = CartItem(product: product, count: 1);
      }
    });

    _showSnack('تمت إضافة ${product.name} إلى السلة');
  }

  int get _cartCount =>
      _cart.values.fold<int>(0, (sum, item) => sum + item.count);

  double get _cartTotal =>
      _cart.values.fold<double>(0.0, (sum, item) => sum + item.subtotal);

  Future<void> _openCartSheet() async {
    final activeUser = await _ensureLoggedIn(
      reason: 'سجّل دخولك أو أنشئ حساباً لإتمام الطلب وحفظه في حسابك.',
    );
    if (activeUser == null || !mounted) return;

    final nameCtrl = TextEditingController(text: activeUser.username);
    final phoneCtrl = TextEditingController(text: activeUser.phone);
    final addressCtrl = TextEditingController(text: activeUser.address);
    String paymentMethod = 'Cash on Delivery';
    bool placing = false;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            final items = _cart.values.toList();
            return Padding(
              padding: EdgeInsets.fromLTRB(
                18,
                16,
                18,
                MediaQuery.of(ctx).viewInsets.bottom + 20,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'سلة المشتريات',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: _darkText,
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close, color: _mutedText),
                          onPressed: () => Navigator.pop(ctx),
                        ),
                      ],
                    ),
                    const Divider(),
                    if (items.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 28),
                        child: Center(
                          child: Text(
                            'السلة فارغة حالياً',
                            style: TextStyle(color: _mutedText),
                          ),
                        ),
                      )
                    else ...[
                      ...items.map(
                        (item) => ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(
                            item.product.name,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: _darkText,
                            ),
                          ),
                          subtitle: Text(
                            '\$${item.product.price.toStringAsFixed(2)} × ${item.count}',
                            style: const TextStyle(color: _mutedText),
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: const Icon(Icons.remove_circle_outline),
                                color: _teal,
                                onPressed: () {
                                  setState(() {
                                    if (item.count > 1) {
                                      item.count -= 1;
                                    } else {
                                      _cart.remove(item.product.id);
                                    }
                                  });
                                  setSheetState(() {});
                                },
                              ),
                              Text(
                                '${item.count}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: _darkText,
                                ),
                              ),
                              IconButton(
                                icon: const Icon(Icons.add_circle_outline),
                                color: _teal,
                                onPressed: () {
                                  if (item.count < item.product.quantity) {
                                    setState(() => item.count += 1);
                                    setSheetState(() {});
                                  }
                                },
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: nameCtrl,
                        decoration: _sheetInput('الاسم الكامل'),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: phoneCtrl,
                        keyboardType: TextInputType.phone,
                        decoration: _sheetInput('رقم الهاتف'),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: addressCtrl,
                        decoration: _sheetInput('عنوان التوصيل'),
                      ),
                      const SizedBox(height: 10),
                      DropdownButtonFormField<String>(
                        value: paymentMethod,
                        decoration: _sheetInput('طريقة الدفع'),
                        items: const [
                          DropdownMenuItem(
                            value: 'Cash on Delivery',
                            child: Text('الدفع عند الاستلام'),
                          ),
                          DropdownMenuItem(
                            value: 'Card / Transfer',
                            child: Text('تحويل / بطاقة'),
                          ),
                        ],
                        onChanged: (v) {
                          if (v != null) setSheetState(() => paymentMethod = v);
                        },
                      ),
                      const SizedBox(height: 14),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'الإجمالي:',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: _darkText,
                            ),
                          ),
                          Text(
                            '\$${_cartTotal.toStringAsFixed(2)}',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: _teal,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      ElevatedButton(
                        onPressed: placing
                            ? null
                            : () async {
                                setSheetState(() => placing = true);
                                try {
                                  await _service.placeOrder(
                                    user: activeUser,
                                    customerName: nameCtrl.text.trim().isEmpty
                                        ? activeUser.username
                                        : nameCtrl.text.trim(),
                                    phone: phoneCtrl.text.trim(),
                                    address: addressCtrl.text.trim(),
                                    paymentMethod: paymentMethod,
                                    totalAmount: _cartTotal,
                                    cartItems: items,
                                  );
                                  if (!mounted || !ctx.mounted) return;
                                  setState(() => _cart.clear());
                                  Navigator.pop(ctx);
                                  _showSnack('تم تسجيل طلبك بنجاح');
                                } catch (e) {
                                  if (!ctx.mounted) return;
                                  setSheetState(() => placing = false);
                                  _showSnack(
                                    'تعذر إتمام الطلب: $e',
                                    error: true,
                                  );
                                }
                              },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _teal,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: Text(
                          placing ? 'جاري تأكيد الطلب...' : 'تأكيد الطلب',
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  InputDecoration _sheetInput(String label) {
    return InputDecoration(
      labelText: label,
      filled: true,
      fillColor: _bg,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
      ),
    );
  }

  Future<void> _openAddProductDialog({SupplementProduct? existing}) async {
    final activeUser = await _ensureLoggedIn(
      reason: 'سجّل دخولك بحساب إدارة أو موظف لإضافة أو تعديل المنتجات.',
    );
    if (activeUser == null || !mounted) return;

    if (!activeUser.canManageProducts) {
      _showSnack('هذه الصلاحية متاحة فقط لـ Admin أو Staff', error: true);
      return;
    }

    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final brandCtrl = TextEditingController(text: existing?.brand ?? '');
    final flavorCtrl = TextEditingController(text: existing?.flavor ?? '');
    final priceCtrl = TextEditingController(
      text: existing != null ? existing.price.toString() : '',
    );
    final qtyCtrl = TextEditingController(
      text: existing != null ? existing.quantity.toString() : '10',
    );
    final imgCtrl = TextEditingController(text: existing?.imageUrl ?? '');
    final availableCategories = _categories.where((c) => c != 'الكل').toList();
    String selectedCat = availableCategories.contains(existing?.category)
        ? existing!.category
        : 'Protein';

    await showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setDlgState) {
            return AlertDialog(
              backgroundColor: Colors.white,
              title: Text(
                existing == null ? 'إضافة منتج جديد' : 'تعديل المنتج',
                style: const TextStyle(
                  color: _darkText,
                  fontWeight: FontWeight.bold,
                ),
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: nameCtrl,
                      decoration: _sheetInput('اسم المنتج'),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: brandCtrl,
                      decoration: _sheetInput('الماركة (Brand)'),
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String>(
                      value: selectedCat,
                      decoration: _sheetInput('الفئة'),
                      items: availableCategories
                          .map(
                            (c) => DropdownMenuItem(value: c, child: Text(c)),
                          )
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setDlgState(() => selectedCat = v);
                      },
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: flavorCtrl,
                      decoration: _sheetInput('النكهة (اختياري)'),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: priceCtrl,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: _sheetInput('السعر (\$)'),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: qtyCtrl,
                      keyboardType: TextInputType.number,
                      decoration: _sheetInput('الكمية المتوفرة'),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: imgCtrl,
                      decoration: _sheetInput(
                        'مسار صورة من assets/images/ أو رابط URL',
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text(
                    'إلغاء',
                    style: TextStyle(color: _mutedText),
                  ),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _teal,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () async {
                    final price = double.tryParse(priceCtrl.text.trim()) ?? 0;
                    final qty = int.tryParse(qtyCtrl.text.trim()) ?? 0;
                    if (nameCtrl.text.trim().isEmpty || price <= 0) {
                      _showSnack('أدخل اسم المنتج وسعراً صحيحاً', error: true);
                      return;
                    }

                    final product = SupplementProduct(
                      id: existing?.id ?? '',
                      name: nameCtrl.text.trim(),
                      brand: brandCtrl.text.trim().isEmpty
                          ? 'Almgadmi'
                          : brandCtrl.text.trim(),
                      category: selectedCat,
                      flavor: flavorCtrl.text.trim(),
                      price: price,
                      quantity: qty,
                      imageUrl: imgCtrl.text.trim(),
                    );

                    try {
                      if (existing == null) {
                        await _service.addProduct(product);
                      } else {
                        await _service.updateProduct(product);
                      }
                      if (!mounted || !ctx.mounted) return;
                      Navigator.pop(ctx);
                      _showSnack(
                        existing == null
                            ? 'تمت إضافة المنتج بنجاح'
                            : 'تم تحديث المنتج بنجاح',
                      );
                    } catch (e) {
                      _showSnack('خطأ في الحفظ: $e', error: true);
                    }
                  },
                  child: const Text('حفظ'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _openOrdersSheet() async {
    final activeUser = await _ensureLoggedIn(
      reason: 'سجّل دخولك لعرض الطلبات الخاصة بك أو متابعة طلبات المتجر.',
    );
    if (activeUser == null || !mounted) return;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return SizedBox(
          height: MediaQuery.of(ctx).size.height * 0.72,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  activeUser.canManageProducts ? 'جميع الطلبات' : 'طلباتي',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: _darkText,
                  ),
                ),
                const Divider(),
                Expanded(
                  child: StreamBuilder<QuerySnapshot>(
                    stream: _service.streamOrders(activeUser),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(
                          child: CircularProgressIndicator(color: _teal),
                        );
                      }
                      final docs = snapshot.data?.docs ?? [];
                      if (docs.isEmpty) {
                        return const Center(
                          child: Text(
                            'لا توجد طلبات حتى الآن',
                            style: TextStyle(color: _mutedText),
                          ),
                        );
                      }
                      return ListView.separated(
                        itemCount: docs.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
                        itemBuilder: (_, i) {
                          final rawData = docs[i].data();
                          final data = rawData is Map<String, dynamic>
                              ? rawData
                              : Map<String, dynamic>.from(rawData as Map);

                          final total = (data['total_amount'] ?? 0).toString();
                          final customer =
                              (data['customer_name'] ?? '').toString();
                          final address = (data['address'] ?? '').toString();
                          return Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: _bg,
                              borderRadius: BorderRadius.circular(12),
                              border:
                                  Border.all(color: const Color(0xFFE5E7EB)),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      customer.isEmpty ? 'طلب' : customer,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: _darkText,
                                      ),
                                    ),
                                    Text(
                                      '\$$total',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: _teal,
                                      ),
                                    ),
                                  ],
                                ),
                                if (address.isNotEmpty) ...[
                                  const SizedBox(height: 4),
                                  Text(
                                    address,
                                    style: const TextStyle(
                                      color: _mutedText,
                                      fontSize: 12.5,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _openUsersRoleSheet() async {
    final activeUser = await _ensureLoggedIn(
      reason: 'سجّل دخولك بحساب الأدمن لإدارة صلاحيات المستخدمين.',
    );
    if (activeUser == null || !mounted) return;

    if (!activeUser.isAdmin) {
      _showSnack('إدارة الصلاحيات متاحة للأدمن فقط', error: true);
      return;
    }

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return SizedBox(
          height: MediaQuery.of(ctx).size.height * 0.68,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'إدارة المستخدمين والصلاحيات',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: _darkText,
                  ),
                ),
                const Divider(),
                Expanded(
                  child: StreamBuilder<List<AppUser>>(
                    stream: _service.streamAllUsers(),
                    builder: (context, snapshot) {
                      final users = snapshot.data ?? [];
                      if (users.isEmpty) {
                        return const Center(child: Text('لا يوجد مستخدمون'));
                      }
                      return ListView.separated(
                        itemCount: users.length,
                        separatorBuilder: (_, __) => const Divider(height: 1),
                        itemBuilder: (_, idx) {
                          final u = users[idx];
                          final currentRole = ['admin', 'staff', 'customer']
                                  .contains(u.role.toLowerCase())
                              ? u.role.toLowerCase()
                              : 'customer';
                          return ListTile(
                            title: Text(
                              u.username.isEmpty ? u.email : u.username,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                color: _darkText,
                              ),
                            ),
                            subtitle: Text(
                              u.email,
                              style: const TextStyle(
                                color: _mutedText,
                                fontSize: 12,
                              ),
                            ),
                            trailing: DropdownButton<String>(
                              value: currentRole,
                              items: const [
                                DropdownMenuItem(
                                  value: 'admin',
                                  child: Text('Admin'),
                                ),
                                DropdownMenuItem(
                                  value: 'staff',
                                  child: Text('Staff'),
                                ),
                                DropdownMenuItem(
                                  value: 'customer',
                                  child: Text('Customer'),
                                ),
                              ],
                              onChanged: (newRole) async {
                                if (newRole != null) {
                                  await _service.updateUserRole(u.uid, newRole);
                                }
                              },
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = _user;
    final displayName = (user != null && user.username.trim().isNotEmpty)
        ? user.username.trim()
        : (user?.email.split('@').first ?? 'زائر');
    final roleBadge = user?.badgeLabel ?? 'GUEST';

    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: _darkText,
        elevation: 0.5,
        title: Row(
          children: [
            ClipOval(
              child: Image.asset(
                'assets/images/logo.jpg',
                width: 30,
                height: 30,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => const Icon(
                  Icons.fitness_center,
                  color: _teal,
                  size: 22,
                ),
              ),
            ),
            const SizedBox(width: 8),
            const Flexible(
              child: Text(
                'Almgadmi Supplements',
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16.5,
                  color: _darkText,
                ),
              ),
            ),
          ],
        ),
        actions: [
          Stack(
            alignment: Alignment.center,
            children: [
              IconButton(
                icon:
                    const Icon(Icons.shopping_cart_outlined, color: _darkText),
                onPressed: _openCartSheet,
              ),
              if (_cartCount > 0)
                Positioned(
                  right: 6,
                  top: 6,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                    decoration: BoxDecoration(
                      color: _teal,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '$_cartCount',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          IconButton(
            icon: const Icon(Icons.receipt_long_outlined, color: _darkText),
            tooltip: 'الطلبات',
            onPressed: _openOrdersSheet,
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.menu, color: _darkText),
            color: Colors.white,
            onSelected: (value) async {
              if (value == 'login') {
                await _ensureLoggedIn(
                  reason: 'سجّل دخولك للوصول إلى حسابك والطلبات.',
                );
              } else if (value == 'logout') {
                await _service.signOut();
                if (mounted) {
                  setState(() {
                    _user = null;
                    _cart.clear();
                  });
                  _showSnack('تم تسجيل الخروج');
                }
              } else if (value == 'add_product') {
                await _openAddProductDialog();
              } else if (value == 'users_role') {
                await _openUsersRoleSheet();
              }
            },
            itemBuilder: (_) => [
              if (user == null)
                const PopupMenuItem(
                  value: 'login',
                  child: Text('تسجيل الدخول / إنشاء حساب'),
                )
              else ...[
                if (user.canManageProducts)
                  const PopupMenuItem(
                    value: 'add_product',
                    child: Text('إضافة منتج'),
                  ),
                if (user.isAdmin)
                  const PopupMenuItem(
                    value: 'users_role',
                    child: Text('إدارة المستخدمين'),
                  ),
                const PopupMenuItem(
                  value: 'logout',
                  child: Text('تسجيل الخروج'),
                ),
              ],
            ],
          ),
        ],
      ),
      floatingActionButton: (user?.canManageProducts ?? false)
          ? FloatingActionButton.extended(
              backgroundColor: _teal,
              foregroundColor: Colors.white,
              onPressed: () => _openAddProductDialog(),
              icon: const Icon(Icons.add),
              label: const Text(
                'إضافة منتج',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            )
          : null,
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 8),
              child: _buildHeroBanner(
                displayName: displayName,
                roleBadge: roleBadge,
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 6, 14, 10),
              child: TextField(
                controller: _searchCtrl,
                onChanged: (val) => setState(() => _searchQuery = val.trim()),
                decoration: InputDecoration(
                  hintText: 'ابحث بالاسم، الماركة، أو النكهة...',
                  hintStyle: const TextStyle(color: _mutedText, fontSize: 13.5),
                  prefixIcon: const Icon(Icons.search, color: _mutedText),
                  suffixIcon: _searchQuery.isEmpty
                      ? null
                      : IconButton(
                          icon: const Icon(Icons.clear, color: _mutedText),
                          onPressed: () {
                            _searchCtrl.clear();
                            setState(() => _searchQuery = '');
                          },
                        ),
                  filled: true,
                  fillColor: Colors.white,
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: _teal, width: 1.5),
                  ),
                ),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: SizedBox(
              height: 42,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                itemCount: _categories.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (_, index) {
                  final cat = _categories[index];
                  final selected = _selectedCategory == cat;
                  return ChoiceChip(
                    label: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (selected) ...[
                          const Icon(Icons.check,
                              size: 15, color: Colors.white),
                          const SizedBox(width: 4),
                        ],
                        Text(
                          cat,
                          style: TextStyle(
                            color: selected ? Colors.white : _darkText,
                            fontWeight:
                                selected ? FontWeight.bold : FontWeight.w500,
                            fontSize: 12.5,
                          ),
                        ),
                      ],
                    ),
                    selected: selected,
                    selectedColor: _teal,
                    backgroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: BorderSide(
                        color: selected ? _teal : const Color(0xFFE5E7EB),
                      ),
                    ),
                    onSelected: (_) => setState(() => _selectedCategory = cat),
                  );
                },
              ),
            ),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 12)),
          StreamBuilder<List<SupplementProduct>>(
            stream: _productsStream,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: CircularProgressIndicator(color: _teal),
                  ),
                );
              }

              if (snapshot.hasError) {
                return SliverFillRemaining(
                  hasScrollBody: false,
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.cloud_off_outlined,
                          size: 42,
                          color: Colors.redAccent,
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'تعذّر تحميل المنتجات من Firebase. تأكد من اتصال الإنترنت وصلاحيات Firestore.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: _darkText,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 12),
                        OutlinedButton.icon(
                          onPressed: _reloadProducts,
                          icon: const Icon(Icons.refresh),
                          label: const Text('إعادة المحاولة'),
                        ),
                      ],
                    ),
                  ),
                );
              }

              final allProducts = snapshot.data ?? [];
              final filtered = allProducts.where((p) {
                final matchesCategory = _selectedCategory == 'الكل' ||
                    p.category == _selectedCategory;
                final q = _searchQuery.toLowerCase();
                final matchesSearch = q.isEmpty ||
                    p.name.toLowerCase().contains(q) ||
                    p.brand.toLowerCase().contains(q) ||
                    p.flavor.toLowerCase().contains(q) ||
                    p.category.toLowerCase().contains(q);
                return matchesCategory && matchesSearch;
              }).toList();

              if (filtered.isEmpty) {
                return SliverFillRemaining(
                  hasScrollBody: false,
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: _tealSoft,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: const Icon(
                            Icons.inventory_2_outlined,
                            size: 36,
                            color: _teal,
                          ),
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'لا توجد منتجات مطابقة حالياً في Firestore',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: _darkText,
                            fontSize: 15,
                          ),
                        ),
                        if (user?.canManageProducts ?? false) ...[
                          const SizedBox(height: 14),
                          ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _teal,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            onPressed: () => _openAddProductDialog(),
                            icon: const Icon(Icons.add),
                            label: const Text('إضافة منتج'),
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              }

              return SliverPadding(
                padding: const EdgeInsets.fromLTRB(14, 0, 14, 88),
                sliver: SliverGrid(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: 0.66,
                  ),
                  delegate: SliverChildBuilderDelegate(
                    (_, index) => _buildProductCard(
                      filtered[index],
                      canManage: user?.canManageProducts ?? false,
                    ),
                    childCount: filtered.length,
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildHeroBanner({
    required String displayName,
    required String roleBadge,
  }) {
    return Container(
      height: 132,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        color: const Color(0xFF0B3B37),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(
              'assets/images/qaq.png',
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(0xFF0F766E), Color(0xFF134E4A)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
              ),
            ),
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Colors.black.withValues(alpha: 0.45),
                    const Color(0xFF0F766E).withValues(alpha: 0.20),
                  ],
                  begin: Alignment.centerRight,
                  end: Alignment.centerLeft,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.22),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Text(
                      roleBadge.toUpperCase(),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.6,
                      ),
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'مرحباً، $displayName',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 19,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 3),
                      const Text(
                        'عزّز قوتك وأداءك الرياضي بأفضل المكملات الغذائية',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Color(0xFFE5E7EB),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProductImage(String rawPath) {
    final path = rawPath.trim();
    if (path.isEmpty) {
      return const Icon(Icons.fitness_center, size: 40, color: _teal);
    }
    if (path.startsWith('assets/')) {
      return Image.asset(
        path,
        fit: BoxFit.contain,
        errorBuilder: (_, __, ___) => const Icon(
          Icons.fitness_center,
          size: 40,
          color: _teal,
        ),
      );
    }
    return Image.network(
      path,
      fit: BoxFit.contain,
      errorBuilder: (_, __, ___) => const Icon(
        Icons.fitness_center,
        size: 40,
        color: _teal,
      ),
    );
  }

  Widget _buildProductCard(
    SupplementProduct product, {
    required bool canManage,
  }) {
    final inStock = product.quantity > 0;
    final stockLabel = inStock
        ? (canManage ? 'متوفر (${product.quantity})' : 'متوفر')
        : 'نفذت الكمية';

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE5E7EB)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            flex: 5,
            child: Stack(
              children: [
                Positioned.fill(
                  child: Container(
                    decoration: const BoxDecoration(
                      color: Color(0xFFF9FAFB),
                      borderRadius:
                          BorderRadius.vertical(top: Radius.circular(16)),
                    ),
                    padding: const EdgeInsets.all(10),
                    child: _buildProductImage(product.imageUrl),
                  ),
                ),
                Positioned(
                  top: 8,
                  right: 8,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: inStock ? _teal : Colors.red.shade600,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      stockLabel,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10.5,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                if (canManage)
                  Positioned(
                    top: 6,
                    left: 6,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        InkWell(
                          onTap: () => _openAddProductDialog(existing: product),
                          child: Container(
                            padding: const EdgeInsets.all(5),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.92),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.edit_outlined,
                              size: 15,
                              color: _darkText,
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        InkWell(
                          onTap: () async {
                            try {
                              await _service.deleteProduct(product.id);
                              _showSnack('تم حذف ${product.name}');
                            } catch (e) {
                              _showSnack('تعذر الحذف: $e', error: true);
                            }
                          },
                          child: Container(
                            padding: const EdgeInsets.all(5),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.92),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.delete_outline,
                              size: 15,
                              color: Colors.red.shade700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            flex: 5,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(10, 6, 10, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.category,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: _mutedText,
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    product.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: _darkText,
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    product.brand,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: _mutedText,
                      fontSize: 11.5,
                    ),
                  ),
                  const Spacer(),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '\$${product.price.toStringAsFixed(2)}',
                        style: const TextStyle(
                          color: _darkText,
                          fontSize: 14.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      SizedBox(
                        width: 34,
                        height: 34,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            padding: EdgeInsets.zero,
                            backgroundColor:
                                inStock ? _teal : Colors.grey.shade400,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          onPressed: inStock ? () => _addToCart(product) : null,
                          child: const Icon(
                            Icons.add_shopping_cart,
                            size: 17,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}