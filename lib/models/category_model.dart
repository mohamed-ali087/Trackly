class CategoryModel {
  final int categoryId;
  final String? userId;
  final String name;
  final String categoryType; // 'expense', 'income', 'savings', 'debt'

  CategoryModel({
    required this.categoryId,
    this.userId,
    required this.name,
    required this.categoryType,
  });

  factory CategoryModel.fromMap(Map<String, dynamic> map) {
    return CategoryModel(
      categoryId: (map['category_id'] as num).toInt(),
      userId: map['user_id'] as String?,
      name: map['name'] as String,
      categoryType: map['category_type'] as String,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (userId != null) 'user_id': userId,
      'name': name,
      'category_type': categoryType,
    };
  }
}
