class DefaultCategorySeed {
  final String name;
  final String type;
  final int iconCode;
  final int colorValue;

  const DefaultCategorySeed({
    required this.name,
    required this.type,
    required this.iconCode,
    required this.colorValue,
  });
}

class DefaultCategories {
  DefaultCategories._();

  static const List<DefaultCategorySeed> all = [
    // Expense defaults (all 9 required categories)
    DefaultCategorySeed(
      name: 'Food',
      type: 'expense',
      iconCode: 1,
      colorValue: 0xFFE67E22,
    ),
    DefaultCategorySeed(
      name: 'Travel',
      type: 'expense',
      iconCode: 2,
      colorValue: 0xFF3498DB,
    ),
    DefaultCategorySeed(
      name: 'Petrol/Fuel',
      type: 'expense',
      iconCode: 3,
      colorValue: 0xFFE74C3C,
    ),
    DefaultCategorySeed(
      name: 'Shopping',
      type: 'expense',
      iconCode: 4,
      colorValue: 0xFF9B59B6,
    ),
    DefaultCategorySeed(
      name: 'Education',
      type: 'expense',
      iconCode: 5,
      colorValue: 0xFF2980B9,
    ),
    DefaultCategorySeed(
      name: 'Entertainment',
      type: 'expense',
      iconCode: 6,
      colorValue: 0xFFEC4899,
    ),
    DefaultCategorySeed(
      name: 'Bills',
      type: 'expense',
      iconCode: 7,
      colorValue: 0xFF16A085,
    ),
    DefaultCategorySeed(
      name: 'Health',
      type: 'expense',
      iconCode: 8,
      colorValue: 0xFF10B981,
    ),
    DefaultCategorySeed(
      name: 'Other',
      type: 'expense',
      iconCode: 9,
      colorValue: 0xFF64748B,
    ),

    // Income defaults
    DefaultCategorySeed(
      name: 'Salary',
      type: 'income',
      iconCode: 10,
      colorValue: 0xFF0E9F6E,
    ),
    DefaultCategorySeed(
      name: 'Freelance',
      type: 'income',
      iconCode: 11,
      colorValue: 0xFF0284C7,
    ),
    DefaultCategorySeed(
      name: 'Investment',
      type: 'income',
      iconCode: 12,
      colorValue: 0xFF7C3AED,
    ),
    DefaultCategorySeed(
      name: 'Gift',
      type: 'income',
      iconCode: 13,
      colorValue: 0xFFD97706,
    ),
    DefaultCategorySeed(
      name: 'Other Income',
      type: 'income',
      iconCode: 14,
      colorValue: 0xFF0D9488,
    ),
  ];

  static const List<int> colorPalette = [
    0xFF0E9F6E,
    0xFF2563EB,
    0xFFE67E22,
    0xFFE74C3C,
    0xFF9B59B6,
    0xFFEC4899,
    0xFF16A085,
    0xFFD97706,
    0xFF0891B2,
    0xFF4F46E5,
    0xFF64748B,
    0xFF059669,
  ];
}
