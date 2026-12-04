import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../app/di/injection_container.dart' as di;
import '../../../app/localization/app_strings.dart';
import '../../../core/network/storage_urls.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/state_views.dart';
import '../../../features/catalog/domain/entities/category.dart';
import '../cubit/admin_cubit.dart';

class AdminCategoriesView extends StatelessWidget {
  const AdminCategoriesView({super.key, required this.categories});

  final List<CategoryEntity> categories;

  Future<void> _editor(BuildContext context, {CategoryEntity? category}) async {
    final s = AppStrings.read(context);
    final ar = TextEditingController(text: category?.nameAr ?? '');
    final en = TextEditingController(text: category?.nameEn ?? '');
    final image = TextEditingController(text: category?.imagePath ?? '');
    final sort = TextEditingController(text: '${category?.sortOrder ?? 0}');
    final formKey = GlobalKey<FormState>();
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(category == null ? s.t('create') : s.t('edit')),
        content: Form(
          key: formKey,
          child: SizedBox(
            width: 360,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AppTextField(
                  label: '${s.t('name')} (AR)',
                  controller: ar,
                  validator: (value) => Validators.required(
                    value,
                    message: s.t('validationError'),
                  ),
                ),
                const SizedBox(height: 10),
                AppTextField(
                  label: '${s.t('name')} (EN)',
                  controller: en,
                  validator: (value) => Validators.required(
                    value,
                    message: s.t('validationError'),
                  ),
                ),
                const SizedBox(height: 10),
                AppTextField(label: s.t('imagePath'), controller: image),
                const SizedBox(height: 8),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      final picked = await ImagePicker().pickImage(
                        source: ImageSource.gallery,
                        maxWidth: 1600,
                        imageQuality: 85,
                      );
                      if (picked == null) return;
                      final bytes = await picked.readAsBytes();
                      final path = await di.sl<AdminCubit>().uploadImage(
                        bytes: bytes,
                        fileName: picked.name,
                        folder: 'categories',
                      );
                      if (path == null) {
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text(s.t('imageUploadFailed'))),
                          );
                        }
                        return;
                      }
                      image.text = path;
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(s.t('imageUploaded'))),
                        );
                      }
                    },
                    icon: const Icon(
                      Icons.add_photo_alternate_outlined,
                      size: 18,
                    ),
                    label: Text(s.t('chooseImage')),
                  ),
                ),
                const SizedBox(height: 10),
                AppTextField(
                  label: s.t('sort'),
                  controller: sort,
                  keyboardType: TextInputType.number,
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(s.t('cancel')),
          ),
          TextButton(
            onPressed: () {
              if (formKey.currentState?.validate() ?? false) {
                Navigator.pop(context, true);
              }
            },
            child: Text(s.t('save')),
          ),
        ],
      ),
    );
    if (saved == true) {
      final ok = await di.sl<AdminCubit>().saveCategory(
        CategoryEntity(
          id: category?.id ?? '',
          nameAr: ar.text.trim(),
          nameEn: en.text.trim(),
          imageUrl: StorageUrls.publicUrl(image.text.trim()) ?? '',
          imagePath: image.text.trim(),
          sortOrder: int.tryParse(sort.text) ?? 0,
        ),
      );
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(s.t(ok ? 'success' : 'errorGeneric')),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
    ar.dispose();
    en.dispose();
    image.dispose();
    sort.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return Scaffold(
      floatingActionButton: FloatingActionButton(
        onPressed: () => _editor(context),
        child: const Icon(Icons.add_rounded),
      ),
      body: categories.isEmpty
          ? EmptyView(
              title: s.t('noCategories'),
              subtitle: s.t('adminSubtitle'),
              actionLabel: s.t('create'),
              onAction: () => _editor(context),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(20),
              itemCount: categories.length,
              itemBuilder: (context, index) {
                final category = categories[index];
                return Card(
                  child: ListTile(
                    title: Text(category.name(s.isArabic)),
                    subtitle: Text(category.name(!s.isArabic)),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          onPressed: () => _editor(context, category: category),
                          icon: const Icon(Icons.edit_outlined, size: 18),
                          tooltip: s.t('edit'),
                        ),
                        IconButton(
                          onPressed: () async {
                            final confirm = await showDialog<bool>(
                              context: context,
                              builder: (context) => AlertDialog(
                                title: Text(s.t('delete')),
                                content: Text('${category.name(s.isArabic)}؟'),
                                actions: [
                                  TextButton(
                                    onPressed: () =>
                                        Navigator.pop(context, false),
                                    child: Text(s.t('cancel')),
                                  ),
                                  TextButton(
                                    onPressed: () =>
                                        Navigator.pop(context, true),
                                    child: Text(s.t('delete')),
                                  ),
                                ],
                              ),
                            );
                            if (confirm == true) {
                              await di.sl<AdminCubit>().deleteCategory(
                                category.id,
                              );
                            }
                          },
                          icon: const Icon(Icons.delete_outline, size: 18),
                          tooltip: s.t('delete'),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}
