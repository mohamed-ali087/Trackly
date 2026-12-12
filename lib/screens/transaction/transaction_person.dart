import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../services/database_service.dart';
import '../../utils/category_origin.dart';
import '../../utils/user_friendly_error.dart';
import 'transaction_merchant.dart';

class AddTransactionPersonScreen extends StatefulWidget {
  final String? initialAmount;

  const AddTransactionPersonScreen({super.key, this.initialAmount});

  @override
  State<AddTransactionPersonScreen> createState() =>
      _AddTransactionPersonScreenState();
}

class _AddTransactionPersonScreenState
    extends State<AddTransactionPersonScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _amountController;
  final _usernameController = TextEditingController();
  final _fullNameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _productController = TextEditingController();
  final _noteController = TextEditingController();

  bool _isTracklyUser = true;
  String? _selectedCategory;
  List<String> _customCategories = [];
  int _itemsCount = 1;
  bool _isSubmitting = false;

  static const Color _bgColor = Color(0xFFFCF7F9);
  static const Color _primaryPlum = Color(0xFF6B1D4C);
  static const Color _darkText = Color(0xFF331126);
  static const Color _mutedText = Color(0xFF7D6372);
  static const Color _goldAccent = Color(0xFFC6A24B);
  static const Color _borderSoft = Color(0xFFF3E6EF);

  final List<String> _categories = [
    'Food & Dining',
    'Shopping',
    'Bills & Utilities',
    'Transportation',
    'Entertainment',
    'Personal Transfer',
    'Other',
  ];

  String? _foundTracklyName;
  bool _isCheckingUser = false;

  @override
  void initState() {
    super.initState();
    _amountController = TextEditingController(text: widget.initialAmount ?? '');
    _loadCustomCategories();
    _usernameController.addListener(_onUsernameChanged);
  }

  @override
  void dispose() {
    _usernameController.removeListener(_onUsernameChanged);
    _amountController.dispose();
    _usernameController.dispose();
    _fullNameController.dispose();
    _phoneController.dispose();
    _productController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _onUsernameChanged() async {
    final query = _usernameController.text.trim();
    if (query.isEmpty) {
      if (mounted) setState(() => _foundTracklyName = null);
      return;
    }
    setState(() => _isCheckingUser = true);
    final user = await DatabaseService.lookupTracklyUser(query);
    if (!mounted) return;
    // Ignore stale results if the text changed while we were waiting.
    if (_usernameController.text.trim() != query) return;
    setState(() {
      _foundTracklyName = user != null ? (user['full_name'] as String?) : null;
      _isCheckingUser = false;
    });
  }

  void _incrementItems() {
    setState(() => _itemsCount++);
  }

  void _decrementItems() {
    if (_itemsCount > 1) {
      setState(() => _itemsCount--);
    }
  }

  void _switchToMerchant() {
    Navigator.pushReplacement(
      context,
      PageRouteBuilder(
        pageBuilder: (_, _, _) => AddTransactionMerchantScreen(
          initialAmount: _amountController.text.trim(),
        ),
        transitionDuration: Duration.zero,
        reverseTransitionDuration: Duration.zero,
      ),
    );
  }

  Future<void> _handleConfirm() async {
    if (!_formKey.currentState!.validate()) return;

    final amountText = _amountController.text.trim();
    final amount = double.tryParse(amountText);
    if (amount == null || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a valid positive amount')),
      );
      return;
    }

    // Tracking only: for Trackly users we record the verified full name when
    // available, otherwise the username. No money is sent to them.
    final personName = _isTracklyUser
        ? ((_foundTracklyName ?? '').trim().isNotEmpty
              ? _foundTracklyName!.trim()
              : _usernameController.text.trim().replaceFirst(
                  RegExp(r'^@+'),
                  '',
                ))
        : _fullNameController.text.trim();

    setState(() => _isSubmitting = true);

    try {
      await DatabaseService.addPersonTransaction(
        amount: amount,
        categoryName: _selectedCategory ?? 'Personal Transfer',
        personName: personName,
        isTracklyUser: _isTracklyUser,
        phone: _phoneController.text.trim().isNotEmpty
            ? _phoneController.text.trim()
            : null,
        productName: _productController.text.trim(),
        itemCount: _itemsCount,
        note: _noteController.text.trim().isEmpty
            ? null
            : _noteController.text.trim(),
      );

      if (!mounted) return;
      setState(() => _isSubmitting = false);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Person transaction saved successfully!')),
      );

      Navigator.pushReplacementNamed(context, '/dashboard');
    } catch (error) {
      if (!mounted) return;
      setState(() => _isSubmitting = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            userFriendlyErrorMessage(
              error,
              fallback: 'Could not save this transaction. Please try again.',
            ),
          ),
          backgroundColor: Colors.red.shade700,
        ),
      );
    }
  }

  Future<void> _loadCustomCategories() async {
    try {
      final cats = await DatabaseService.getCategories();
      if (!mounted) return;
      setState(() {
        // نشيل أي اسم مكرر أو موجود أصلًا في القايمة الثابتة،
        // لأن الـ Dropdown بيرفض لو نفس القيمة اتكررت.
        final taken = _categories.map((c) => c.toLowerCase()).toSet();
        _customCategories = cats
            .where(isUserCategory)
            .map((c) => c.name.trim())
            .where((n) => n.isNotEmpty && taken.add(n.toLowerCase()))
            .toList();
      });
    } catch (_) {
      // Built-in categories still work if custom ones fail to load.
    }
  }

  List<DropdownMenuItem<String>> _categoryItems() => [
    for (final c in _categories)
      DropdownMenuItem<String>(value: c, child: Text(c)),
    for (final c in _customCategories)
      DropdownMenuItem<String>(value: c, child: Text(c)),
  ];

  List<Widget> _selectedCategoryItems(BuildContext context) => [
    for (final c in [..._categories, ..._customCategories])
      Align(
        alignment: Alignment.centerLeft,
        child: Text(c, overflow: TextOverflow.ellipsis),
      ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bgColor,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: _darkText),
          onPressed: () {
            if (Navigator.canPop(context)) {
              Navigator.pop(context);
            }
          },
        ),
        title: const Text(
          'Add Transaction',
          style: TextStyle(
            color: _darkText,
            fontSize: 18,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.3,
          ),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: _borderSoft),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildAmountCard(),
                      const SizedBox(height: 14),
                      _buildTypeSwitcher(),
                      const SizedBox(height: 16),
                      _buildTracklyUserToggle(),
                      const SizedBox(height: 10),
                      if (_isTracklyUser) ...[
                        _fieldLabel('Username'),
                        const SizedBox(height: 6),
                        TextFormField(
                          controller: _usernameController,
                          textInputAction: TextInputAction.next,
                          style: const TextStyle(
                            color: _darkText,
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                          decoration: _inputDecoration(
                            hint: 'Enter username',
                            prefixIcon: const Icon(
                              Icons.alternate_email_rounded,
                              size: 19,
                              color: _mutedText,
                            ),
                          ),
                          validator: (v) {
                            if (_isTracklyUser &&
                                (v == null || v.trim().isEmpty)) {
                              return 'Please enter username';
                            }
                            return null;
                          },
                        ),
                        if (_foundTracklyName != null) ...[
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              const Icon(
                                Icons.check_circle_rounded,
                                size: 15,
                                color: Color(0xFF1F8A4C),
                              ),
                              const SizedBox(width: 5),
                              Text(
                                'Verified Name: $_foundTracklyName',
                                style: const TextStyle(
                                  color: Color(0xFF1F8A4C),
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ] else if (_isCheckingUser) ...[
                          const SizedBox(height: 6),
                          const Text(
                            'Searching Trackly user...',
                            style: TextStyle(
                              color: _mutedText,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                        const SizedBox(height: 6),
                        const Text(
                          'Tracking only — no money is sent to this user.',
                          style: TextStyle(
                            color: _mutedText,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 14),
                      ],
                      if (!_isTracklyUser) ...[
                        _fieldLabel('Full name'),
                        const SizedBox(height: 6),
                        TextFormField(
                          controller: _fullNameController,
                          textInputAction: TextInputAction.next,
                          style: const TextStyle(
                            color: _darkText,
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                          decoration: _inputDecoration(
                            hint: "Enter person's name",
                            prefixIcon: const Icon(
                              Icons.person_outline_rounded,
                              size: 20,
                              color: _mutedText,
                            ),
                          ),
                          validator: (v) {
                            if (!_isTracklyUser &&
                                (v == null || v.trim().isEmpty)) {
                              return "Please enter person's name";
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 14),
                        _fieldLabel('Phone number'),
                        const SizedBox(height: 6),
                        TextFormField(
                          controller: _phoneController,
                          keyboardType: TextInputType.phone,
                          textInputAction: TextInputAction.next,
                          style: const TextStyle(
                            color: _darkText,
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                          decoration: _inputDecoration(
                            hint: 'Enter phone number',
                            prefixIcon: const Icon(
                              Icons.phone_outlined,
                              size: 19,
                              color: _mutedText,
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                      ],
                      _fieldLabel('Category'),
                      const SizedBox(height: 6),
                      DropdownButtonFormField<String>(
                        initialValue: _selectedCategory,
                        icon: const Icon(
                          Icons.keyboard_arrow_down_rounded,
                          color: _mutedText,
                        ),
                        dropdownColor: Colors.white,
                        style: const TextStyle(
                          color: _darkText,
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                        decoration: _inputDecoration(
                          hint: 'Select category',
                          prefixIcon: const Icon(
                            Icons.category_outlined,
                            size: 19,
                            color: _mutedText,
                          ),
                        ),
                        items: _categoryItems(),
                        selectedItemBuilder: _selectedCategoryItems,
                        onChanged: (val) =>
                            setState(() => _selectedCategory = val),
                        validator: (val) {
                          if (val == null || val.isEmpty) {
                            return 'Please select a category';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 14),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            flex: 65,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                RichText(
                                  text: const TextSpan(
                                    children: [
                                      TextSpan(
                                        text: 'Product ',
                                        style: TextStyle(
                                          color: _darkText,
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      TextSpan(
                                        text: '(optional)',
                                        style: TextStyle(
                                          color: _mutedText,
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w400,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 6),
                                TextFormField(
                                  controller: _productController,
                                  textInputAction: TextInputAction.done,
                                  style: const TextStyle(
                                    color: _darkText,
                                    fontSize: 14,
                                  ),
                                  decoration: _inputDecoration(
                                    hint: 'Product name',
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            flex: 35,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _fieldLabel('Items'),
                                const SizedBox(height: 6),
                                Container(
                                  height: 48,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(color: _borderSoft),
                                  ),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          '$_itemsCount',
                                          textAlign: TextAlign.center,
                                          style: const TextStyle(
                                            color: _darkText,
                                            fontSize: 15,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                      Column(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          GestureDetector(
                                            onTap: _incrementItems,
                                            child: const Icon(
                                              Icons.arrow_drop_up_rounded,
                                              size: 20,
                                              color: _darkText,
                                            ),
                                          ),
                                          GestureDetector(
                                            onTap: _decrementItems,
                                            child: Icon(
                                              Icons.arrow_drop_down_rounded,
                                              size: 20,
                                              color: _itemsCount > 1
                                                  ? _darkText
                                                  : _mutedText.withValues(
                                                      alpha: 0.4,
                                                    ),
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
                        ],
                      ),
                      const SizedBox(height: 14),
                      RichText(
                        text: const TextSpan(
                          children: [
                            TextSpan(
                              text: 'Note ',
                              style: TextStyle(
                                color: _darkText,
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            TextSpan(
                              text: '(optional)',
                              style: TextStyle(
                                color: _mutedText,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w400,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: _noteController,
                        minLines: 2,
                        maxLines: 4,
                        maxLength: 200,
                        keyboardType: TextInputType.multiline,
                        textInputAction: TextInputAction.newline,
                        style: const TextStyle(
                          color: _darkText,
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                        decoration: _inputDecoration(
                          hint: 'Add a note (what was this for?)',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 18),
              child: SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton.icon(
                  onPressed: _isSubmitting ? null : _handleConfirm,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _primaryPlum,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: _isSubmitting
                      ? const SizedBox.shrink()
                      : const Icon(Icons.check_circle_rounded, size: 20),
                  label: _isSubmitting
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: Colors.white,
                          ),
                        )
                      : const Text(
                          'Confirm Transaction',
                          style: TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAmountCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _borderSoft),
        boxShadow: [
          BoxShadow(
            color: _primaryPlum.withValues(alpha: 0.04),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        children: [
          const Text(
            'AMOUNT',
            style: TextStyle(
              color: _mutedText,
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.8,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              IntrinsicWidth(
                child: TextFormField(
                  controller: _amountController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(
                      RegExp(r'^\d*\.?\d{0,2}'),
                    ),
                  ],
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: _darkText,
                    fontSize: 34,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.5,
                  ),
                  decoration: const InputDecoration(
                    hintText: '0.00',
                    hintStyle: TextStyle(
                      color: _darkText,
                      fontSize: 34,
                      fontWeight: FontWeight.w900,
                    ),
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: EdgeInsets.zero,
                  ),
                  validator: (v) {
                    final parsed = double.tryParse(v?.trim() ?? '');
                    if (parsed == null || parsed <= 0) {
                      return 'Enter valid amount';
                    }
                    return null;
                  },
                ),
              ),
              const SizedBox(width: 10),
              const Text(
                'EGP',
                style: TextStyle(
                  color: _primaryPlum,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: const [
              CircleAvatar(radius: 3.5, backgroundColor: _goldAccent),
              SizedBox(width: 6),
              Flexible(
                child: Text(
                  'Expense account • Personal Wallet',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: _mutedText,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTypeSwitcher() {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _borderSoft),
      ),
      child: Row(
        children: [
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 10),
              decoration: BoxDecoration(
                color: _primaryPlum,
                borderRadius: BorderRadius.circular(11),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: const [
                  Icon(Icons.person_rounded, color: Colors.white, size: 18),
                  SizedBox(width: 6),
                  Text(
                    'Person',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: GestureDetector(
              onTap: _switchToMerchant,
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 10),
                color: Colors.transparent,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: const [
                    Icon(Icons.storefront_outlined, color: _darkText, size: 18),
                    SizedBox(width: 6),
                    Text(
                      'Merchant',
                      style: TextStyle(
                        color: _darkText,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTracklyUserToggle() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        const Text(
          'Trackly user?',
          style: TextStyle(
            color: _darkText,
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
          ),
        ),
        Transform.scale(
          scale: 0.85,
          child: Switch(
            value: _isTracklyUser,
            activeThumbColor: Colors.white,
            activeTrackColor: _primaryPlum,
            inactiveThumbColor: Colors.white,
            inactiveTrackColor: _mutedText.withValues(alpha: 0.35),
            onChanged: (val) => setState(() => _isTracklyUser = val),
          ),
        ),
      ],
    );
  }

  Widget _fieldLabel(String text) {
    return Text(
      text,
      style: const TextStyle(
        color: _darkText,
        fontSize: 13,
        fontWeight: FontWeight.w700,
      ),
    );
  }

  InputDecoration _inputDecoration({required String hint, Widget? prefixIcon}) {
    return InputDecoration(
      counterText: '',
      hintText: hint,
      hintStyle: TextStyle(
        color: _mutedText.withValues(alpha: 0.7),
        fontSize: 13.5,
        fontWeight: FontWeight.w400,
      ),
      prefixIcon: prefixIcon,
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: _borderSoft),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: _primaryPlum, width: 1.3),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: Colors.red.shade400, width: 1.2),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: Colors.red.shade600, width: 1.4),
      ),
    );
  }
}
