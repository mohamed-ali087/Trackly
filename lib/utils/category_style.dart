import 'package:flutter/material.dart';

/// Icon + colours used to display a transaction category.
class CategoryStyle {
  const CategoryStyle(this.icon, this.bg, this.fg);

  final IconData icon;
  final Color bg;
  final Color fg;
}

class _Rule {
  const _Rule(this.keywords, this.style);

  final List<String> keywords;
  final CategoryStyle style;
}

const _rules = <_Rule>[
  _Rule(
    ['cafe', 'coffee', 'كافيه', 'قهوة'],
    CategoryStyle(
      Icons.local_cafe_rounded,
      Color(0xFFF6EBDD),
      Color(0xFF8A5A2B),
    ),
  ),
  _Rule(
    ['grocer', 'supermarket', 'market', 'سوبر', 'بقالة'],
    CategoryStyle(
      Icons.shopping_cart_rounded,
      Color(0xFFE6F3E3),
      Color(0xFF3F8A3A),
    ),
  ),
  _Rule(
    [
      'food',
      'restaurant',
      'dining',
      'meal',
      'lunch',
      'dinner',
      'breakfast',
      'snack',
      'أكل',
      'مطعم',
      'طعام',
    ],
    CategoryStyle(
      Icons.restaurant_rounded,
      Color(0xFFFDEBDD),
      Color(0xFFD9691A),
    ),
  ),
  _Rule(
    ['fuel', 'gas', 'petrol', 'بنزين'],
    CategoryStyle(
      Icons.local_gas_station_rounded,
      Color(0xFFF0EAE4),
      Color(0xFF7A5C45),
    ),
  ),
  _Rule(
    ['transport', 'uber', 'taxi', 'bus', 'metro', 'car', 'ride', 'مواصلات'],
    CategoryStyle(
      Icons.directions_car_rounded,
      Color(0xFFE5EEFB),
      Color(0xFF2F6BC4),
    ),
  ),
  _Rule(
    ['travel', 'flight', 'trip', 'hotel', 'سفر'],
    CategoryStyle(
      Icons.flight_takeoff_rounded,
      Color(0xFFE3F3F6),
      Color(0xFF1E8A9C),
    ),
  ),
  _Rule(
    ['cloth', 'fashion', 'retail', 'apparel', 'shoes', 'ملابس'],
    CategoryStyle(
      Icons.checkroom_rounded,
      Color(0xFFF9E6F0),
      Color(0xFFB02C78),
    ),
  ),
  _Rule(
    ['electronic', 'tech', 'gadget', 'laptop', 'إلكترونيات'],
    CategoryStyle(Icons.devices_rounded, Color(0xFFE8E9F8), Color(0xFF4A52B5)),
  ),
  _Rule(
    ['phone', 'mobile', 'recharge', 'topup', 'موبايل', 'رصيد'],
    CategoryStyle(
      Icons.phone_android_rounded,
      Color(0xFFE8E9F8),
      Color(0xFF4A52B5),
    ),
  ),
  _Rule([
    'internet',
    'wifi',
    'wi-fi',
    'انترنت',
    'إنترنت',
  ], CategoryStyle(Icons.wifi_rounded, Color(0xFFE5EEFB), Color(0xFF2F6BC4))),
  _Rule([
    'electric',
    'water',
    'utilit',
    'كهرباء',
    'مياه',
  ], CategoryStyle(Icons.bolt_rounded, Color(0xFFFCF3DC), Color(0xFFC59B27))),
  _Rule(
    ['bill', 'invoice', 'فاتورة', 'فواتير'],
    CategoryStyle(
      Icons.receipt_long_rounded,
      Color(0xFFFCF3DC),
      Color(0xFFC59B27),
    ),
  ),
  _Rule([
    'rent',
    'house',
    'home',
    'apartment',
    'إيجار',
    'ايجار',
  ], CategoryStyle(Icons.home_rounded, Color(0xFFEDE4F2), Color(0xFF6B1D4C))),
  _Rule(
    ['pharmacy', 'medic', 'drug', 'صيدلية', 'دواء'],
    CategoryStyle(
      Icons.medication_rounded,
      Color(0xFFE3F5EF),
      Color(0xFF1B8A6B),
    ),
  ),
  _Rule(
    ['health', 'doctor', 'hospital', 'clinic', 'dent', 'صحة', 'دكتور'],
    CategoryStyle(
      Icons.local_hospital_rounded,
      Color(0xFFFDECEA),
      Color(0xFFD32F2F),
    ),
  ),
  _Rule(
    ['gym', 'fitness', 'sport', 'جيم'],
    CategoryStyle(
      Icons.fitness_center_rounded,
      Color(0xFFE6F3E3),
      Color(0xFF3F8A3A),
    ),
  ),
  _Rule([
    'beauty',
    'salon',
    'barber',
    'spa',
    'care',
    'حلاق',
  ], CategoryStyle(Icons.spa_rounded, Color(0xFFF9E6F0), Color(0xFFB02C78))),
  _Rule(
    ['game', 'gaming', 'playstation', 'steam', 'العاب', 'ألعاب'],
    CategoryStyle(
      Icons.sports_esports_rounded,
      Color(0xFFEDE4F2),
      Color(0xFF6B1D4C),
    ),
  ),
  _Rule([
    'movie',
    'cinema',
    'entertain',
    'fun',
    'netflix',
    'سينما',
    'ترفيه',
  ], CategoryStyle(Icons.movie_rounded, Color(0xFFEDE4F2), Color(0xFF6B1D4C))),
  _Rule(
    ['subscription', 'spotify', 'اشتراك'],
    CategoryStyle(
      Icons.subscriptions_rounded,
      Color(0xFFEDE4F2),
      Color(0xFF6B1D4C),
    ),
  ),
  _Rule(
    ['book', 'stationery', 'كتب'],
    CategoryStyle(
      Icons.menu_book_rounded,
      Color(0xFFE5EEFB),
      Color(0xFF2F6BC4),
    ),
  ),
  _Rule([
    'education',
    'school',
    'course',
    'tuition',
    'university',
    'تعليم',
    'كورس',
  ], CategoryStyle(Icons.school_rounded, Color(0xFFE5EEFB), Color(0xFF2F6BC4))),
  _Rule(
    ['gift', 'donation', 'charity', 'هدية', 'صدقة'],
    CategoryStyle(
      Icons.card_giftcard_rounded,
      Color(0xFFFDE8EF),
      Color(0xFFD6336C),
    ),
  ),
  _Rule([
    'pet',
    'vet',
  ], CategoryStyle(Icons.pets_rounded, Color(0xFFF6EBDD), Color(0xFF8A5A2B))),
  _Rule(
    ['saving', 'stash', 'vault', 'توفير', 'ادخار'],
    CategoryStyle(Icons.savings_rounded, Color(0xFFFCF3DC), Color(0xFFC59B27)),
  ),
  _Rule(
    ['debt', 'loan', 'lend', 'borrow', 'دين', 'سلف'],
    CategoryStyle(
      Icons.handshake_rounded,
      Color(0xFFFDECEA),
      Color(0xFFD32F2F),
    ),
  ),
  _Rule([
    'salary',
    'wage',
    'paycheck',
    'income',
    'bonus',
    'freelance',
    'allowance',
    'مرتب',
    'راتب',
    'مصروف',
  ], CategoryStyle(Icons.work_rounded, Color(0xFFE7F6EE), Color(0xFF1E8E54))),
  _Rule(
    ['shop', 'store', 'mall', 'تسوق'],
    CategoryStyle(
      Icons.shopping_bag_rounded,
      Color(0xFFF9E6F0),
      Color(0xFF6B1D4C),
    ),
  ),
  _Rule([
    'transfer',
    'person',
    'friend',
    'family',
    'تحويل',
  ], CategoryStyle(Icons.person_rounded, Color(0xFFF3E6EF), Color(0xFF6B1D4C))),
];

const _defaultExpense = CategoryStyle(
  Icons.receipt_rounded,
  Color(0xFFF9E6F0),
  Color(0xFF6B1D4C),
);
const _defaultIncome = CategoryStyle(
  Icons.south_west_rounded,
  Color(0xFFE7F6EE),
  Color(0xFF1E8E54),
);

/// Picks the icon / colours for a transaction from its category (and
/// optionally the merchant name). Falls back to a neutral style.
CategoryStyle categoryStyleFor(
  String? category, {
  String? merchant,
  bool isIncome = false,
}) {
  final text = '${category ?? ''} ${merchant ?? ''}'.toLowerCase();
  for (final rule in _rules) {
    for (final k in rule.keywords) {
      if (text.contains(k)) return rule.style;
    }
  }
  return isIncome ? _defaultIncome : _defaultExpense;
}

/// "food_and_drink" / "FOOD" -> "Food And Drink". Non-Latin text is untouched.
String prettyCategory(String raw) {
  final cleaned = raw.trim().replaceAll(RegExp(r'[_\-]+'), ' ');
  if (cleaned.isEmpty) return cleaned;
  return cleaned
      .split(RegExp(r'\s+'))
      .map(
        (w) => w.isEmpty
            ? w
            : '${w[0].toUpperCase()}${w.substring(1).toLowerCase()}',
      )
      .join(' ');
}
