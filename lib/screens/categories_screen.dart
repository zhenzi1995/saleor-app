import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/locale_provider.dart';
import '../providers/providers.dart';
import '../widgets/common_widgets.dart';
import 'products_screen.dart';

class CategoriesScreen extends ConsumerWidget {
  const CategoriesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = ref.watch(stringsProvider);
    final categoriesAsync = ref.watch(categoriesProvider);

    return categoriesAsync.when(
      loading: () => LoadingView(message: strings.loadingCategories),
      error: (error, stackTrace) => ErrorView(
        message: error.toString(),
        onRetry: () => ref.invalidate(categoriesProvider),
      ),
      data: (categories) {
        if (categories.isEmpty) {
          return EmptyView(
            message: strings.noCategories,
            icon: Icons.category_outlined,
          );
        }

        return DecoratedBox(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF151528), Color(0xFF070711)],
            ),
          ),
          child: RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(categoriesProvider);
              await ref.read(categoriesProvider.future);
            },
            child: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: categories.length,
              separatorBuilder: (context, index) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final category = categories[index];
                return DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    color: const Color(0xFF161622),
                    border: Border.all(color: const Color(0xFF2D2D3D)),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x553A2BFF),
                        blurRadius: 18,
                        offset: Offset(0, 9),
                      ),
                    ],
                  ),
                  child: Material(
                    color: Colors.transparent,
                    borderRadius: BorderRadius.circular(20),
                    clipBehavior: Clip.antiAlias,
                    child: ListTile(
                      minVerticalPadding: 14,
                      leading: SizedBox.square(
                        dimension: 60,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(14),
                          child: category.imageUrl != null
                              ? Image.network(
                                  category.imageUrl!,
                                  fit: BoxFit.cover,
                                )
                              : const ColoredBox(
                                  color: Color(0xFF101019),
                                  child: Center(
                                    child: PremiumIcon(
                                      icon: Icons.category_outlined,
                                      size: 42,
                                      iconSize: 22,
                                    ),
                                  ),
                                ),
                        ),
                      ),
                      title: Text(
                        category.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w900,
                          fontSize: 17,
                        ),
                      ),
                      subtitle: Text(
                        strings.categoryProductCount(category.productCount),
                        style: const TextStyle(
                          color: Color(0xFF00F5FF),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      trailing: const Icon(
                        Icons.chevron_right,
                        color: Color(0xFFFFE95C),
                      ),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => Scaffold(
                            appBar: AppBar(title: Text(category.name)),
                            body: ProductsScreen(
                              categoryId: category.id,
                              categoryName: category.name,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        );
      },
    );
  }
}
