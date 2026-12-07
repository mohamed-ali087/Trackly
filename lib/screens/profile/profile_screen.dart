import 'package:flutter/material.dart';

import '../../models/category_model.dart';
import '../../services/auth_service.dart';
import '../../services/database_service.dart';
import '../../utils/category_origin.dart';
import '../../utils/user_friendly_error.dart';

class ProfileScreen extends StatefulWidget {
  final bool embedInShell;

  const ProfileScreen({super.key, this.embedInShell = false});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final PageController _categoryPageController = PageController();
  int _categoryPage = 0;

  String _name = 'Loading...';
  String _handle = '';
  String _email = '';
  String _primaryPhone = 'Not provided';
  String _secondaryPhone = 'Not provided';
  bool _isLoadingProfile = true;

  List<CategoryModel> _categories = [];
  bool _isLoadingCategories = true;
  bool _isLoggingOut = false;

  static const Color _bgColor = Color(0xFFFCF7F9);
  static const Color _primaryPlum = Color(0xFF4D0A33);
  static const Color _accentPlum = Color(0xFF6B1D4C);
  static const Color _darkText = Color(0xFF331126);
  static const Color _mutedText = Color(0xFF7D6372);
  static const Color _softRowBg = Color(0xFFFDF2F7);
  static const Color _softPillBg = Color(0xFFF6E4EE);

  @override
  void initState() {
    super.initState();
    _loadProfileData();
    _loadCategories();
  }

  @override
  void dispose() {
    _categoryPageController.dispose();
    super.dispose();
  }

  Future<void> _loadProfileData() async {
    setState(() => _isLoadingProfile = true);
    try {
      final profile = await AuthService.fetchCurrentUserProfile();
      final phones = await DatabaseService.getUserPhones();

      if (profile != null && mounted) {
        String pPhone = profile.phoneNumber ?? 'Not provided';
        String sPhone = 'Not provided';

        if (phones.isNotEmpty) {
          for (final p in phones) {
            final isPrimary = p['is_primary'] as bool? ?? false;
            final number = (p['phone_number'] as String? ?? '').trim();
            if (isPrimary && number.isNotEmpty) {
              pPhone = number;
            } else if (!isPrimary && number.isNotEmpty) {
              sPhone = number;
            }
          }
        }

        setState(() {
          _name = '${profile.firstName} ${profile.secondName}'.trim();
          _handle = '@${profile.username}';
          _email = profile.email;
          _primaryPhone = pPhone;
          _secondaryPhone = sPhone;
          _isLoadingProfile = false;
        });
      } else if (mounted) {
        setState(() => _isLoadingProfile = false);
      }
    } catch (error) {
      if (!mounted) return;
      setState(() => _isLoadingProfile = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            userFriendlyErrorMessage(
              error,
              fallback: 'Could not load your profile. Please try again.',
            ),
          ),
        ),
      );
    }
  }

  Future<void> _loadCategories() async {
    setState(() => _isLoadingCategories = true);
    try {
      final cats = await DatabaseService.getCategories();
      if (mounted) {
        setState(() {
          _categories = cats.where(isUserCategory).toList();
          _isLoadingCategories = false;
          _categoryPage = 0;
        });
        if (_categoryPageController.hasClients) {
          _categoryPageController.jumpToPage(0);
        }
      }
    } catch (error) {
      if (!mounted) return;
      setState(() => _isLoadingCategories = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            userFriendlyErrorMessage(
              error,
              fallback: 'Could not load categories. Please try again.',
            ),
          ),
        ),
      );
    }
  }

  Future<void> _handleLogout() async {
    if (_isLoggingOut) return;
    setState(() => _isLoggingOut = true);
    try {
      await AuthService.signOut();
      if (!mounted) return;
      Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
    } catch (error) {
      if (!mounted) return;
      setState(() => _isLoggingOut = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            userFriendlyErrorMessage(
              error,
              fallback: 'Could not log out. Please try again.',
            ),
          ),
          backgroundColor: Colors.red.shade700,
        ),
      );
    }
  }

  void _showEditProfileDialog() {
    final nameController = TextEditingController(
      text: _name == 'Loading...' ? '' : _name,
    );
    final primaryPhoneController = TextEditingController(
      text: _primaryPhone == 'Not provided' ? '' : _primaryPhone,
    );
    final secondaryPhoneController = TextEditingController(
      text: _secondaryPhone == 'Not provided' ? '' : _secondaryPhone,
    );

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Edit Name & Phone Numbers',
          style: TextStyle(
            color: _darkText,
            fontWeight: FontWeight.w800,
            fontSize: 18,
          ),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                decoration: InputDecoration(
                  labelText: 'Full Name',
                  filled: true,
                  fillColor: _softRowBg,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: primaryPhoneController,
                keyboardType: TextInputType.phone,
                decoration: InputDecoration(
                  labelText: 'Primary Phone',
                  filled: true,
                  fillColor: _softRowBg,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: secondaryPhoneController,
                keyboardType: TextInputType.phone,
                decoration: InputDecoration(
                  labelText: 'Secondary Phone',
                  filled: true,
                  fillColor: _softRowBg,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel', style: TextStyle(color: _mutedText)),
          ),
          ElevatedButton(
            onPressed: () async {
              final parts = nameController.text
                  .trim()
                  .split(RegExp(r'\s+'))
                  .where((p) => p.isNotEmpty)
                  .toList();
              final fName = parts.isNotEmpty ? parts.first : '';
              final lName = parts.length > 1 ? parts.sublist(1).join(' ') : '';

              final messenger = ScaffoldMessenger.of(context);
              final navigator = Navigator.of(ctx);

              try {
                await DatabaseService.updateProfile(
                  firstName: fName,
                  lastName: lName,
                  primaryPhone: primaryPhoneController.text.trim(),
                  secondaryPhone: secondaryPhoneController.text.trim(),
                );
                if (!mounted) return;
                navigator.pop();
                await _loadProfileData();
                messenger.showSnackBar(
                  const SnackBar(
                    content: Text('Profile info updated successfully!'),
                  ),
                );
              } catch (error) {
                if (!mounted) return;
                messenger.showSnackBar(
                  SnackBar(
                    content: Text(
                      userFriendlyErrorMessage(
                        error,
                        fallback:
                            'Could not update your profile. Please try again.',
                      ),
                    ),
                    backgroundColor: Colors.red.shade700,
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: _accentPlum,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  IconData _iconForCategory(String name) {
    final lower = name.toLowerCase();
    if (lower.contains('food') ||
        lower.contains('dining') ||
        lower.contains('snack')) {
      return Icons.restaurant_rounded;
    }
    if (lower.contains('transport') ||
        lower.contains('auto') ||
        lower.contains('fuel')) {
      return Icons.directions_bus_outlined;
    }
    if (lower.contains('health') ||
        lower.contains('pharmacy') ||
        lower.contains('medical')) {
      return Icons.medical_services_outlined;
    }
    if (lower.contains('fun') ||
        lower.contains('cinema') ||
        lower.contains('entertainment')) {
      return Icons.theater_comedy_outlined;
    }
    if (lower.contains('shopping') ||
        lower.contains('retail') ||
        lower.contains('store')) {
      return Icons.shopping_bag_outlined;
    }
    if (lower.contains('bill') || lower.contains('utilities')) {
      return Icons.receipt_long_outlined;
    }
    if (lower.contains('savings')) {
      return Icons.savings_outlined;
    }
    if (lower.contains('debt')) {
      return Icons.handshake_outlined;
    }
    return Icons.category_outlined;
  }

  List<List<CategoryModel>> _paginateCategories(
    List<CategoryModel> cats,
    int pageSize,
  ) {
    if (cats.isEmpty) return [[]];
    final List<List<CategoryModel>> pages = [];
    for (var i = 0; i < cats.length; i += pageSize) {
      pages.add(
        cats.sublist(
          i,
          i + pageSize > cats.length ? cats.length : i + pageSize,
        ),
      );
    }
    return pages;
  }

  void _showAddCategoryDialog() {
    final controller = TextEditingController();
    String selectedType = 'expense';

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            backgroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            title: const Text(
              'New Category',
              style: TextStyle(color: _darkText, fontWeight: FontWeight.w800),
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: controller,
                  autofocus: true,
                  decoration: InputDecoration(
                    hintText: 'e.g. Gym, Subscriptions',
                    filled: true,
                    fillColor: _softRowBg,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: selectedType,
                  decoration: InputDecoration(
                    labelText: 'Category Type',
                    filled: true,
                    fillColor: _softRowBg,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'expense', child: Text('Expense')),
                    DropdownMenuItem(value: 'income', child: Text('Income')),
                    DropdownMenuItem(value: 'savings', child: Text('Savings')),
                    DropdownMenuItem(value: 'debt', child: Text('Debt')),
                  ],
                  onChanged: (val) {
                    if (val != null) setDialogState(() => selectedType = val);
                  },
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text(
                  'Cancel',
                  style: TextStyle(color: _mutedText),
                ),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: _primaryPlum,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                onPressed: () async {
                  final name = controller.text.trim();
                  if (name.isEmpty) return;
                  final messenger = ScaffoldMessenger.of(context);
                  Navigator.pop(ctx);
                  try {
                    await DatabaseService.addCategory(
                      name: name,
                      categoryType: selectedType,
                    );
                    await _loadCategories();
                    if (!mounted) return;
                    messenger.showSnackBar(
                      SnackBar(
                        content: Text('Category "$name" created successfully!'),
                      ),
                    );
                  } catch (error) {
                    if (!mounted) return;
                    messenger.showSnackBar(
                      SnackBar(
                        content: Text(
                          userFriendlyErrorMessage(
                            error,
                            fallback: 'Could not add this category. Please try again.',
                          ),
                        ),
                        backgroundColor: Colors.red.shade700,
                      ),
                    );
                  }
                },
                child: const Text('Add'),
              ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final paginatedPages = _paginateCategories(_categories, 6);
    final currentPageIndex = _categoryPage.clamp(0, paginatedPages.length - 1);

    return Scaffold(
      backgroundColor: _bgColor,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            18,
            14,
            18,
            widget.embedInShell ? 28 : 112,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Profile',
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w800,
                          color: _darkText,
                          letterSpacing: -0.6,
                        ),
                      ),
                      SizedBox(
                        width: 38,
                        height: 38,
                        child: Image.asset(
                          'assets/icons/Trackly Trans.png',
                          fit: BoxFit.contain,
                          errorBuilder: (_, _, _) => const Icon(
                            Icons.trending_up_rounded,
                            color: _accentPlum,
                            size: 28,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: [
                        BoxShadow(
                          color: _accentPlum.withValues(alpha: 0.04),
                          blurRadius: 20,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Stack(
                          children: [
                            Container(
                              width: 68,
                              height: 68,
                              padding: const EdgeInsets.all(2.5),
                              decoration: const BoxDecoration(
                                shape: BoxShape.circle,
                                color: _softPillBg,
                              ),
                              child: ClipOval(
                                child: Image.asset(
                                  'assets/images/default_avatar.png',
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, _, _) => Container(
                                    color: _softRowBg,
                                    child: const Icon(
                                      Icons.person_rounded,
                                      size: 36,
                                      color: _accentPlum,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            Positioned(
                              right: 0,
                              bottom: 0,
                              child: GestureDetector(
                                onTap: _showEditProfileDialog,
                                child: Container(
                                  width: 24,
                                  height: 24,
                                  decoration: BoxDecoration(
                                    color: _accentPlum,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: Colors.white,
                                      width: 2,
                                    ),
                                  ),
                                  child: const Icon(
                                    Icons.edit_rounded,
                                    size: 12,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Wrap(
                                crossAxisAlignment: WrapCrossAlignment.center,
                                spacing: 8,
                                runSpacing: 4,
                                children: [
                                  Text(
                                    _isLoadingProfile ? 'Loading...' : _name,
                                    style: const TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w800,
                                      color: _darkText,
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: _softPillBg,
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: const [
                                        CircleAvatar(
                                          radius: 3,
                                          backgroundColor: _accentPlum,
                                        ),
                                        SizedBox(width: 5),
                                        Text(
                                          'Active User',
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w700,
                                            color: _accentPlum,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                _handle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  color: _mutedText,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: [
                        BoxShadow(
                          color: _accentPlum.withValues(alpha: 0.04),
                          blurRadius: 20,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Contact Details',
                              style: TextStyle(
                                fontSize: 16.5,
                                fontWeight: FontWeight.w800,
                                color: _darkText,
                              ),
                            ),
                            GestureDetector(
                              onTap: _showEditProfileDialog,
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    'Edit',
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                      color: _accentPlum,
                                    ),
                                  ),
                                  Icon(
                                    Icons.chevron_right_rounded,
                                    size: 18,
                                    color: _accentPlum,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        _ContactTile(
                          icon: Icons.phone_outlined,
                          label: 'PRIMARY PHONE',
                          value: _primaryPhone,
                          trailing: const Icon(
                            Icons.verified_outlined,
                            size: 20,
                            color: _accentPlum,
                          ),
                        ),
                        const SizedBox(height: 10),
                        _ContactTile(
                          icon: Icons.smartphone_outlined,
                          label: 'SECONDARY PHONE',
                          value: _secondaryPhone,
                          trailing: const Text(
                            'Backup',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w500,
                              color: _mutedText,
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        _ContactTile(
                          icon: Icons.mail_outline_rounded,
                          label: 'EMAIL ADDRESS',
                          value: _email,
                          trailing: const Icon(
                            Icons.check_circle_outline_rounded,
                            size: 20,
                            color: _accentPlum,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: [
                        BoxShadow(
                          color: _accentPlum.withValues(alpha: 0.04),
                          blurRadius: 20,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                const Text(
                                  'Categories',
                                  style: TextStyle(
                                    fontSize: 16.5,
                                    fontWeight: FontWeight.w800,
                                    color: _darkText,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: _softPillBg,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    '${_categories.length} total',
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                      color: _accentPlum,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            ElevatedButton.icon(
                              onPressed: _showAddCategoryDialog,
                              icon: const Icon(Icons.add_rounded, size: 16),
                              label: const Text(
                                'New',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: _primaryPlum,
                                foregroundColor: Colors.white,
                                elevation: 0,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                                minimumSize: Size.zero,
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        if (_isLoadingCategories)
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 20),
                            child: Center(child: CircularProgressIndicator()),
                          )
                        else if (_categories.isEmpty)
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 20),
                            child: Text(
                              'No custom categories yet. Tap "New" to add one.',
                              style: TextStyle(color: _mutedText),
                            ),
                          )
                        else ...[
                          SizedBox(
                            height: 104,
                            child: PageView.builder(
                              controller: _categoryPageController,
                              physics: const BouncingScrollPhysics(),
                              itemCount: paginatedPages.length,
                              onPageChanged: (index) {
                                setState(() => _categoryPage = index);
                              },
                              itemBuilder: (context, pageIdx) {
                                final pageItems = paginatedPages[pageIdx];
                                return GridView.builder(
                                  shrinkWrap: true,
                                  physics: const NeverScrollableScrollPhysics(),
                                  itemCount: pageItems.length,
                                  gridDelegate:
                                      const SliverGridDelegateWithFixedCrossAxisCount(
                                        crossAxisCount: 3,
                                        mainAxisSpacing: 10,
                                        crossAxisSpacing: 10,
                                        childAspectRatio: 2.25,
                                      ),
                                  itemBuilder: (context, index) {
                                    final cat = pageItems[index];
                                    return Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 6,
                                      ),
                                      decoration: BoxDecoration(
                                        color: _softRowBg,
                                        borderRadius: BorderRadius.circular(14),
                                      ),
                                      child: Row(
                                        children: [
                                          Icon(
                                            _iconForCategory(cat.name),
                                            size: 16,
                                            color: _accentPlum,
                                          ),
                                          const SizedBox(width: 6),
                                          Expanded(
                                            child: Text(
                                              cat.name,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w600,
                                                color: _darkText,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    );
                                  },
                                );
                              },
                            ),
                          ),
                          if (paginatedPages.length > 1) ...[
                            const SizedBox(height: 10),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: List.generate(
                                paginatedPages.length,
                                (i) => AnimatedContainer(
                                  duration: const Duration(milliseconds: 200),
                                  width: i == currentPageIndex ? 18 : 7,
                                  height: 7,
                                  margin: const EdgeInsets.symmetric(
                                    horizontal: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: i == currentPageIndex
                                        ? _accentPlum
                                        : _softPillBg,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: OutlinedButton.icon(
                      onPressed: _isLoggingOut ? null : _handleLogout,
                      icon: _isLoggingOut
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: _accentPlum,
                              ),
                            )
                          : const Icon(Icons.logout_rounded, size: 19),
                      label: const Text(
                        'Log Out',
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      style: OutlinedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: _accentPlum,
                        side: BorderSide(
                          color: _accentPlum.withValues(alpha: 0.25),
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ContactTile extends StatelessWidget {
  const _ContactTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.trailing,
  });

  final IconData icon;
  final String label;
  final String value;
  final Widget trailing;

  static const Color _darkText = Color(0xFF331126);
  static const Color _mutedText = Color(0xFF7D6372);
  static const Color _softRowBg = Color(0xFFFDF2F7);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: _softRowBg,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(icon, size: 20, color: _mutedText),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: _mutedText,
                    letterSpacing: 0.4,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: _darkText,
                  ),
                ),
              ],
            ),
          ),
          trailing,
        ],
      ),
    );
  }
}
