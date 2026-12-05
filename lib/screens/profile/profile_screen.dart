import 'package:flutter/material.dart';

import '../../models/category_model.dart';
import '../../services/auth_service.dart';
import '../../services/database_service.dart';
import '../../utils/user_friendly_error.dart';

class ProfileScreen extends StatefulWidget {
  final bool embedInShell;

  const ProfileScreen({super.key, this.embedInShell = false});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  int _categoryPage = 0;

  String _name = 'Loading...';
  String _handle = '';
  String _email = '';
  String _primaryPhone = 'Not provided';
  String _secondaryPhone = 'Not provided';
  bool _isLoadingProfile = true;

  List<CategoryModel> _categories = [];
  bool _isLoadingCategories = true;

  @override
  void initState() {
    super.initState();
    _loadProfileData();
    _loadCategories();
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
            final number = p['phone_number'] as String? ?? '';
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
          _categories = cats;
          _isLoadingCategories = false;
        });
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

  void _showEditProfileDialog() {
    final nameController = TextEditingController(text: _name);
    final handleController = TextEditingController(text: _handle.replaceAll('@', ''));
    final phoneController = TextEditingController(text: _primaryPhone == 'Not provided' ? '' : _primaryPhone);

    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text(
          'Edit Profile & Info',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                decoration: const InputDecoration(labelText: 'Full Name'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: handleController,
                decoration: const InputDecoration(labelText: 'Username'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: phoneController,
                decoration: const InputDecoration(labelText: 'Primary Phone'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              final fullNameParts = nameController.text.trim().split(' ');
              final fName = fullNameParts.isNotEmpty ? fullNameParts.first : '';
              final lName = fullNameParts.length > 1
                  ? fullNameParts.sublist(1).join(' ')
                  : '';
              final handleClean = handleController.text.replaceAll('@', '').trim();
              final messenger = ScaffoldMessenger.of(context);
              final navigator = Navigator.of(context);

              try {
                await DatabaseService.updateProfile(
                  firstName: fName,
                  lastName: lName,
                  username: handleClean,
                  phone: phoneController.text.trim(),
                );
                if (!mounted) return;
                navigator.pop();
                _loadProfileData();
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
            ),
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  static const Color _bgColor = Color(0xFFFCF7F9);
  static const Color _primaryPlum = Color(0xFF4D0A33);
  static const Color _accentPlum = Color(0xFF6B1D4C);
  static const Color _darkText = Color(0xFF331126);
  static const Color _mutedText = Color(0xFF7D6372);
  static const Color _softRowBg = Color(0xFFFDF2F7);
  static const Color _softPillBg = Color(0xFFF6E4EE);

  IconData _iconForCategory(String name, String type) {
    final lower = name.toLowerCase();
    if (lower.contains('food') || lower.contains('dining') || lower.contains('snack')) {
      return Icons.restaurant_rounded;
    }
    if (lower.contains('transport') || lower.contains('auto') || lower.contains('fuel')) {
      return Icons.directions_bus_outlined;
    }
    if (lower.contains('health') || lower.contains('pharmacy') || lower.contains('medical')) {
      return Icons.medical_services_outlined;
    }
    if (lower.contains('fun') || lower.contains('cinema') || lower.contains('entertainment')) {
      return Icons.theater_comedy_outlined;
    }
    if (lower.contains('shopping') || lower.contains('retail') || lower.contains('store')) {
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

  List<List<CategoryModel>> _paginateCategories(List<CategoryModel> cats, int pageSize) {
    if (cats.isEmpty) return [[]];
    final List<List<CategoryModel>> pages = [];
    for (var i = 0; i < cats.length; i += pageSize) {
      pages.add(cats.sublist(i, i + pageSize > cats.length ? cats.length : i + pageSize));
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
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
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
                  value: selectedType,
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
                child: const Text('Cancel', style: TextStyle(color: _mutedText)),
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
                    _loadCategories();
                    if (!mounted) return;
                    messenger.showSnackBar(
                      SnackBar(content: Text('Category "$name" created successfully!')),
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
    final currentItems = paginatedPages[currentPageIndex];

    return Scaffold(
      backgroundColor: _bgColor,
      body: SafeArea(
        child: Stack(
          children: [
            SingleChildScrollView(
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
                      // Header: Profile + Brand Mark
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

                      // User Identity Card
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
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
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
                                          borderRadius: BorderRadius.circular(
                                            999,
                                          ),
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

                      // Contact Details Card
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

                      // Categories Card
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
                                        borderRadius: BorderRadius.circular(
                                          999,
                                        ),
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
                                    tapTargetSize:
                                        MaterialTapTargetSize.shrinkWrap,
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
                            else if (currentItems.isEmpty)
                              const Padding(
                                padding: EdgeInsets.symmetric(vertical: 20),
                                child: Text('No categories found.'),
                              )
                            else
                              GridView.builder(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                itemCount: currentItems.length,
                                gridDelegate:
                                    const SliverGridDelegateWithFixedCrossAxisCount(
                                      crossAxisCount: 3,
                                      mainAxisSpacing: 10,
                                      crossAxisSpacing: 10,
                                      childAspectRatio: 2.15,
                                    ),
                                itemBuilder: (context, index) {
                                  final cat = currentItems[index];
                                  final icon = _iconForCategory(cat.name, cat.categoryType);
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
                                        Container(
                                          width: 26,
                                          height: 26,
                                          decoration: BoxDecoration(
                                            color: _softPillBg,
                                            borderRadius: BorderRadius.circular(
                                              8,
                                            ),
                                          ),
                                          child: Icon(
                                            icon,
                                            size: 14,
                                            color: _accentPlum,
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        Expanded(
                                          child: Text(
                                            cat.name,
                                            maxLines: 1,
                                            softWrap: false,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w700,
                                              color: _darkText,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  );
                                },
                              ),

                            const SizedBox(height: 14),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Page ${currentPageIndex + 1} of ${paginatedPages.length}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: _mutedText,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                Row(
                                  children: List.generate(
                                    paginatedPages.length,
                                    (i) {
                                      final active = i == currentPageIndex;
                                      return GestureDetector(
                                        onTap: () =>
                                            setState(() => _categoryPage = i),
                                        child: AnimatedContainer(
                                          duration: const Duration(
                                            milliseconds: 180,
                                          ),
                                          margin: const EdgeInsets.only(
                                            left: 5,
                                          ),
                                          width: active ? 16 : 6,
                                          height: 6,
                                          decoration: BoxDecoration(
                                            color: active
                                                ? _accentPlum
                                                : _softPillBg,
                                            borderRadius: BorderRadius.circular(
                                              999,
                                            ),
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),

                      // Sign Out Button
                      Center(
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            final messenger = ScaffoldMessenger.of(context);
                            final navigator = Navigator.of(context);
                            try {
                              await AuthService.signOut();
                              if (!mounted) return;
                              navigator.pushNamedAndRemoveUntil(
                                '/login',
                                (route) => false,
                              );
                            } catch (error) {
                              if (!mounted) return;
                              messenger.showSnackBar(
                                SnackBar(
                                  content: Text(
                                    userFriendlyErrorMessage(
                                      error,
                                      fallback: 'Could not sign out. Please try again.',
                                    ),
                                  ),
                                  backgroundColor: Colors.red.shade700,
                                ),
                              );
                            }
                          },
                          icon: const Icon(Icons.logout_rounded, size: 18),
                          label: const Text(
                            'Sign Out',
                            style: TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: const Color(0xFFC62828),
                            backgroundColor: Colors.white,
                            side: const BorderSide(color: Color(0xFFF3DCE7)),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 34,
                              vertical: 14,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(999),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Center(
                        child: TextButton(
                          onPressed: () async {
                            final messenger = ScaffoldMessenger.of(context);
                            final navigator = Navigator.of(context);
                            final confirmed =
                                await showDialog<bool>(
                                  context: context,
                                  builder: (dialogContext) => AlertDialog(
                                    title: const Text('Delete account'),
                                    content: const Text(
                                      'This permanently deletes your Trackly account and data.',
                                    ),
                                    actions: [
                                      TextButton(
                                        onPressed: () =>
                                            Navigator.pop(dialogContext, false),
                                        child: const Text('Cancel'),
                                      ),
                                      TextButton(
                                        onPressed: () =>
                                            Navigator.pop(dialogContext, true),
                                        style: TextButton.styleFrom(
                                          foregroundColor: const Color(
                                            0xFFC62828,
                                          ),
                                        ),
                                        child: const Text('Delete'),
                                      ),
                                    ],
                                  ),
                                ) ??
                                false;
                            if (!confirmed || !mounted) return;
                            try {
                              await AuthService.deleteAccount();
                              if (!mounted) return;
                              navigator.pushNamedAndRemoveUntil(
                                '/login',
                                (route) => false,
                              );
                            } catch (error) {
                              if (!mounted) return;
                              messenger.showSnackBar(
                                SnackBar(
                                  content: Text(
                                    userFriendlyErrorMessage(
                                      error,
                                      fallback: 'Could not delete your account. Please try again.',
                                    ),
                                  ),
                                  backgroundColor: Colors.red.shade700,
                                ),
                              );
                            }
                          },
                          child: const Text(
                            'Delete account',
                            style: TextStyle(
                              color: Color(0xFFC62828),
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // Bottom Bar (Statistics, Home, Profile — Profile active)
            if (!widget.embedInShell)
              Positioned(
                left: 28,
                right: 28,
                bottom: 20,
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 320),
                    child: Container(
                      height: 64,
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(999),
                        boxShadow: [
                          BoxShadow(
                            color: _accentPlum.withValues(alpha: 0.10),
                            blurRadius: 24,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _ProfileNavIcon(
                            icon: Icons.bar_chart_rounded,
                            isSelected: false,
                            onTap: () {
                              Navigator.pushReplacementNamed(
                                context,
                                '/statistics',
                              );
                            },
                          ),
                          _ProfileNavIcon(
                            icon: Icons.home_outlined,
                            isSelected: false,
                            onTap: () {
                              Navigator.pushReplacementNamed(
                                context,
                                '/dashboard',
                              );
                            },
                          ),
                          _ProfileNavIcon(
                            icon: Icons.person_outline_rounded,
                            isSelected: true,
                            onTap: () {},
                          ),
                        ],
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

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFFDF2F7),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: const Color(0xFFF6E4EE),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 18, color: const Color(0xFF6B1D4C)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF7D6372),
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF331126),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          trailing,
        ],
      ),
    );
  }
}

class _ProfileNavIcon extends StatelessWidget {
  const _ProfileNavIcon({
    required this.icon,
    required this.isSelected,
    required this.onTap,
  });

  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFFF9E6F0) : Colors.transparent,
          shape: BoxShape.circle,
        ),
        child: Icon(
          icon,
          size: 23,
          color: isSelected ? const Color(0xFF6B1D4C) : const Color(0xFF7D6372),
        ),
      ),
    );
  }
}
