import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../models/category_model.dart';
import '../../services/firestore_service.dart';

class CategoriesScreen extends StatelessWidget {
  const CategoriesScreen({super.key});

  void _showAddCategoryDialog(BuildContext context) {
    final nameCtrl = TextEditingController();
    int selectedColor = 0xFF6C5CE7;
    final palette = [
      0xFF6C5CE7,
      0xFF0984E3,
      0xFF00B894,
      0xFFE84393,
      0xFFFD79A8,
      0xFF00CEC9,
      0xFFE17055,
    ];

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('New Custom Category'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(
                  labelText: 'Category Name',
                  hintText: 'e.g., Fitness, Finance, Travel',
                ),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 10,
                children: palette.map((hex) {
                  return GestureDetector(
                    onTap: () => setDialogState(() => selectedColor = hex),
                    child: CircleAvatar(
                      radius: 16,
                      backgroundColor: Color(hex),
                      child: selectedColor == hex
                          ? const Icon(Icons.check,
                              color: Colors.white, size: 16)
                          : null,
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                final name = nameCtrl.text.trim();
                if (name.isEmpty) return;
                await context.read<FirestoreService>().addCategory(
                      CategoryModel(
                        id: '',
                        name: name,
                        colorValue: selectedColor,
                        iconCodePoint: Icons.label_rounded.codePoint,
                        isDefault: false,
                      ),
                    );
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('Create'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final firestore = context.read<FirestoreService>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Categories',
            style: TextStyle(fontWeight: FontWeight.w800)),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.primaryPurple,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text('New Category'),
        onPressed: () => _showAddCategoryDialog(context),
      ),
      body: StreamBuilder<List<CategoryModel>>(
        stream: firestore.streamCategories(),
        builder: (context, snapshot) {
          final categories =
              snapshot.data ?? CategoryModel.defaultCategories();
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: categories.length,
            itemBuilder: (context, index) {
              final cat = categories[index];
              return Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: cat.color.withValues(alpha: 0.16),
                    child: Icon(cat.icon, color: cat.color),
                  ),
                  title: Text(cat.name,
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text(cat.isDefault ? 'Default' : 'Custom'),
                  trailing: cat.isDefault
                      ? null
                      : IconButton(
                          icon: const Icon(Icons.delete_outline_rounded,
                              color: Colors.red),
                          onPressed: () => firestore.deleteCategory(cat.id),
                        ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
