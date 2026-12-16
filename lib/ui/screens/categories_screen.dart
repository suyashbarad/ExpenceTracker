import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_constants.dart';
import '../../core/constants/default_categories.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/app_state_provider.dart';
import '../widgets/category_icon_badge.dart';

class CategoriesScreen extends StatelessWidget {
  const CategoriesScreen({super.key});

  Future<void> _showAddCategoryDialog(BuildContext context) async {
    final nameController = TextEditingController();
    String selectedType = 'expense';
    int selectedIcon = 15;
    int selectedColor = DefaultCategories.colorPalette.first;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Add Custom Category'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'expense', label: Text('Expense')),
                    ButtonSegment(value: 'income', label: Text('Income')),
                  ],
                  selected: {selectedType},
                  onSelectionChanged: (s) =>
                      setDialogState(() => selectedType = s.first),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: nameController,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Category name',
                    hintText: 'e.g., Subscriptions, Rent',
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  'Icon',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: AppIcons.registry.entries.map((entry) {
                    final isSelected = entry.key == selectedIcon;
                    return InkWell(
                      onTap: () =>
                          setDialogState(() => selectedIcon = entry.key),
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: isSelected
                              ? Color(selectedColor).withValues(alpha: 0.2)
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: isSelected
                                ? Color(selectedColor)
                                : Colors.grey.withValues(alpha: 0.3),
                          ),
                        ),
                        child: Icon(
                          entry.value,
                          size: 20,
                          color: isSelected ? Color(selectedColor) : null,
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 14),
                const Text(
                  'Color',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: DefaultCategories.colorPalette.map((colorVal) {
                    final isSelected = colorVal == selectedColor;
                    return InkWell(
                      onTap: () =>
                          setDialogState(() => selectedColor = colorVal),
                      customBorder: const CircleBorder(),
                      child: Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: Color(colorVal),
                          shape: BoxShape.circle,
                          border: isSelected
                              ? Border.all(color: Colors.white, width: 2.5)
                              : null,
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                final name = nameController.text.trim();
                if (name.isEmpty) return;
                try {
                  await context.read<AppStateProvider>().addCustomCategory(
                        name: name,
                        type: selectedType,
                        iconCode: selectedIcon,
                        colorValue: selectedColor,
                      );
                  if (ctx.mounted) Navigator.of(ctx).pop();
                } catch (e) {
                  if (ctx.mounted) {
                    ScaffoldMessenger.of(ctx).showSnackBar(
                      SnackBar(content: Text(e.toString())),
                    );
                  }
                }
              },
              child: const Text('Add'),
            ),
          ],
        ),
      ),
    );
    nameController.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppStateProvider>();
    return Scaffold(
      appBar: AppBar(title: const Text('Categories')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddCategoryDialog(context),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Custom Category'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
        children: [
          Text(
            'Expense Categories',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 8),
          Card(
            child: ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: state.expenseCategories.length,
              separatorBuilder: (context, index) => const Divider(indent: 64),
              itemBuilder: (context, index) {
                final cat = state.expenseCategories[index];
                return ListTile(
                  leading: CategoryIconBadge(
                    iconCode: cat.iconCode,
                    colorValue: cat.colorValue,
                    size: 38,
                  ),
                  title: Text(cat.name),
                  trailing: cat.isDefault
                      ? const Text(
                          'Default',
                          style: TextStyle(fontSize: 12, color: Colors.grey),
                        )
                      : IconButton(
                          icon: const Icon(
                            Icons.delete_outline_rounded,
                            color: AppColors.expense,
                          ),
                          onPressed: () {
                            if (cat.id != null) {
                              state.deleteCustomCategory(cat.id!);
                            }
                          },
                        ),
                );
              },
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Income Categories',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 8),
          Card(
            child: ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: state.incomeCategories.length,
              separatorBuilder: (context, index) => const Divider(indent: 64),
              itemBuilder: (context, index) {
                final cat = state.incomeCategories[index];
                return ListTile(
                  leading: CategoryIconBadge(
                    iconCode: cat.iconCode,
                    colorValue: cat.colorValue,
                    size: 38,
                  ),
                  title: Text(cat.name),
                  trailing: cat.isDefault
                      ? const Text(
                          'Default',
                          style: TextStyle(fontSize: 12, color: Colors.grey),
                        )
                      : IconButton(
                          icon: const Icon(
                            Icons.delete_outline_rounded,
                            color: AppColors.expense,
                          ),
                          onPressed: () {
                            if (cat.id != null) {
                              state.deleteCustomCategory(cat.id!);
                            }
                          },
                        ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
