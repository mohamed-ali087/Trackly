/// System categories (created automatically) that must never be listed.
const Set<String> kHiddenCategoryNames = {'opening balance', 'added funds'};

/// A category is user-made when it belongs to a user (user_id is not null).
/// Built-in categories have user_id = null.
/// Takes `dynamic` so it doesn't depend on the CategoryModel import path.
bool isUserCategory(dynamic c) {
  final name = '${c.name ?? ''}'.trim().toLowerCase();
  return c.userId != null && !kHiddenCategoryNames.contains(name);
}
