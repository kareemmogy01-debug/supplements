import 'package:flutter/material.dart';
import '../models/store_models.dart';
import '../services/firebase_store_service.dart';
import 'login_screen.dart';

class CartScreen extends StatefulWidget {
  final AppUser? currentUser;
  final Map<String, CartItem> cartItems;
  final VoidCallback onCartChanged;

  const CartScreen({
    super.key,
    required this.currentUser,
    required this.cartItems,
    required this.onCartChanged,
  });

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  final FirebaseStoreService _service = FirebaseStoreService();
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameCtrl;
  late final TextEditingController _phoneCtrl;
  late final TextEditingController _addressCtrl;

  AppUser? _user;
  String _paymentMethod = 'Cash on Delivery';
  bool _isSubmitting = false;

  static const Color _bg = Color(0xFFF5F7F8);
  static const Color _teal = Color(0xFF0F766E);
  static const Color _tealSoft = Color(0xFFE6F4F1);
  static const Color _darkText = Color(0xFF111827);
  static const Color _mutedText = Color(0xFF6B7280);

  @override
  void initState() {
    super.initState();
    _user = widget.currentUser;
    _nameCtrl = TextEditingController(text: _user?.username ?? '');
    _phoneCtrl = TextEditingController(text: _user?.phone ?? '');
    _addressCtrl = TextEditingController(text: _user?.address ?? '');
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _addressCtrl.dispose();
    super.dispose();
  }

  List<CartItem> get _items => widget.cartItems.values.toList();

  double get _totalAmount =>
      _items.fold<double>(0.0, (sum, item) => sum + item.subtotal);

  void _showSnack(String msg, {bool error = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: error ? Colors.red.shade700 : _teal,
      ),
    );
  }

  void _incrementItem(CartItem item) {
    if (item.count < item.product.quantity) {
      setState(() => item.count += 1);
      widget.onCartChanged();
    } else {
      _showSnack('الحد الأقصى المتوفر هو ${item.product.quantity}', error: true);
    }
  }

  void _decrementItem(CartItem item) {
    setState(() {
      if (item.count > 1) {
        item.count -= 1;
      } else {
        widget.cartItems.remove(item.product.id);
      }
    });
    widget.onCartChanged();
  }

  void _removeItem(String productId) {
    setState(() => widget.cartItems.remove(productId));
    widget.onCartChanged();
  }

  Future<AppUser?> _ensureLoggedIn() async {
    if (_user != null) return _user;

    final loggedInUser = await Navigator.push<AppUser>(
      context,
      MaterialPageRoute(
        builder: (_) => const LoginScreen(
          reasonMessage: 'سجّل دخولك أو أنشئ حساباً لإتمام الطلب وحفظه.',
        ),
      ),
    );

    if (loggedInUser != null && mounted) {
      setState(() {
        _user = loggedInUser;
        if (_nameCtrl.text.trim().isEmpty) {
          _nameCtrl.text = loggedInUser.username;
        }
        if (_phoneCtrl.text.trim().isEmpty) {
          _phoneCtrl.text = loggedInUser.phone;
        }
        if (_addressCtrl.text.trim().isEmpty) {
          _addressCtrl.text = loggedInUser.address;
        }
      });
    }
    return loggedInUser;
  }

  Future<void> _checkout() async {
    if (_items.isEmpty) {
      _showSnack('السلة فارغة', error: true);
      return;
    }

    final activeUser = await _ensureLoggedIn();
    if (activeUser == null || !mounted) return;

    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSubmitting = true);
    try {
      await _service.placeOrder(
        user: activeUser,
        customerName: _nameCtrl.text.trim(),
        phone: _phoneCtrl.text.trim(),
        address: _addressCtrl.text.trim(),
        paymentMethod: _paymentMethod,
        totalAmount: _totalAmount,
        cartItems: _items,
      );

      if (!mounted) return;
      setState(() => widget.cartItems.clear());
      widget.onCartChanged();
      _showSnack('تم إرسال طلبك بنجاح');
      Navigator.pop(context, activeUser);
    } catch (e) {
      if (mounted) {
        setState(() => _isSubmitting = false);
        _showSnack('تعذر إتمام الطلب: $e', error: true);
      }
    }
  }

  InputDecoration _inputDeco(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(color: _mutedText, fontSize: 13),
      prefixIcon: Icon(icon, color: _teal),
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: _teal, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Colors.redAccent),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Colors.redAccent, width: 1.5),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final items = _items;

    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: _darkText,
        elevation: 0.5,
        title: const Text(
          'سلة المشتريات',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
        ),
        actions: [
          if (items.isNotEmpty)
            TextButton(
              onPressed: () {
                setState(() => widget.cartItems.clear());
                widget.onCartChanged();
              },
              child: const Text(
                'تفريغ',
                style: TextStyle(color: Colors.red, fontWeight: FontWeight.w600),
              ),
            ),
        ],
      ),
      body: items.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: const BoxDecoration(
                        color: _tealSoft,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.shopping_cart_outlined,
                        size: 44,
                        color: _teal,
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'سلة المشتريات فارغة',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: _darkText,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'أضف المكملات الغذائية من الصفحة الرئيسية للبدء بالطلب.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: _mutedText, fontSize: 13),
                    ),
                  ],
                ),
              ),
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.all(14),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ...items.map(
                      (item) => Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: const Color(0xFFE5E7EB)),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 58,
                              height: 58,
                              decoration: BoxDecoration(
                                color: _bg,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: item.product.imageUrl.isNotEmpty
                                  ? ClipRRect(
                                      borderRadius: BorderRadius.circular(10),
                                      child: Image.network(
                                        item.product.imageUrl,
                                        fit: BoxFit.contain,
                                        errorBuilder: (_, __, ___) =>
                                            const Icon(
                                          Icons.fitness_center,
                                          color: _teal,
                                        ),
                                      ),
                                    )
                                  : const Icon(
                                      Icons.fitness_center,
                                      color: _teal,
                                    ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.product.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14.5,
                                      color: _darkText,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${item.product.brand} • \$${item.product.price.toStringAsFixed(2)}',
                                    style: const TextStyle(
                                      color: _mutedText,
                                      fontSize: 12,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    'المجموع: \$${item.subtotal.toStringAsFixed(2)}',
                                    style: const TextStyle(
                                      color: _teal,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  icon: const Icon(Icons.remove_circle_outline),
                                  color: _teal,
                                  onPressed: () => _decrementItem(item),
                                ),
                                Text(
                                  '${item.count}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 15,
                                    color: _darkText,
                                  ),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.add_circle_outline),
                                  color: _teal,
                                  onPressed: () => _incrementItem(item),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.delete_outline),
                                  color: Colors.red.shade600,
                                  onPressed: () => _removeItem(item.product.id),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0xFFE5E7EB)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Text(
                            'بيانات التوصيل والدفع',
                            style: TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.bold,
                              color: _darkText,
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _nameCtrl,
                            style: const TextStyle(color: _darkText),
                            decoration:
                                _inputDeco('الاسم الكامل', Icons.person_outline),
                            validator: (v) => v == null || v.trim().isEmpty
                                ? 'أدخل الاسم'
                                : null,
                          ),
                          const SizedBox(height: 10),
                          TextFormField(
                            controller: _phoneCtrl,
                            keyboardType: TextInputType.phone,
                            style: const TextStyle(color: _darkText),
                            decoration:
                                _inputDeco('رقم الهاتف', Icons.phone_outlined),
                            validator: (v) => v == null || v.trim().isEmpty
                                ? 'أدخل رقم الهاتف'
                                : null,
                          ),
                          const SizedBox(height: 10),
                          TextFormField(
                            controller: _addressCtrl,
                            style: const TextStyle(color: _darkText),
                            decoration: _inputDeco(
                                'عنوان التوصيل', Icons.location_on_outlined),
                            validator: (v) => v == null || v.trim().isEmpty
                                ? 'أدخل العنوان'
                                : null,
                          ),
                          const SizedBox(height: 10),
                          DropdownButtonFormField<String>(
                            initialValue: _paymentMethod,
                            decoration:
                                _inputDeco('طريقة الدفع', Icons.payment_outlined),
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
                            onChanged: (val) {
                              if (val != null) {
                                setState(() => _paymentMethod = val);
                              }
                            },
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0xFFE5E7EB)),
                      ),
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'الإجمالي الكلي',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: _darkText,
                                ),
                              ),
                              Text(
                                '\$${_totalAmount.toStringAsFixed(2)}',
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: _teal,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton(
                              onPressed: _isSubmitting ? null : _checkout,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: _teal,
                                foregroundColor: Colors.white,
                                padding:
                                    const EdgeInsets.symmetric(vertical: 14),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: Text(
                                _isSubmitting
                                    ? 'جاري إتمام الطلب...'
                                    : (_user == null
                                        ? 'تسجيل الدخول وإتمام الطلب'
                                        : 'تأكيد وإتمام الطلب'),
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}