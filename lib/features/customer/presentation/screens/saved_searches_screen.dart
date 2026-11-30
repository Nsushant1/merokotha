import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:hamrokotha/core/constants/app_colors.dart';
import 'package:hamrokotha/core/constants/app_sizes.dart';
import 'package:hamrokotha/core/router/app_routes.dart';
import 'package:hamrokotha/features/auth/providers/auth_provider.dart';
import 'package:hamrokotha/features/customer/data/saved_searches_repository.dart';
import 'package:hamrokotha/features/customer/providers/customers_providers.dart';
import 'package:hamrokotha/shared/models/saved_search_model.dart';
import 'package:hamrokotha/shared/widgets/mk_widgets.dart';

/// Saved filter combinations with matching + new-listing counts.
class SavedSearchesScreen extends ConsumerWidget {
  const SavedSearchesScreen({super.key});

  Future<void> _open(
    BuildContext context,
    WidgetRef ref,
    SavedSearchModel s,
  ) async {
    // Apply the saved filter to the live search, then open results
    // immediately — the seen-marker write must not block navigation.
    ref.read(searchFilterProvider.notifier).apply(searchFilterFromSaved(s));
    if (context.mounted) context.push(AppRoutes.search);
    final user = ref.read(authStateProvider).asData?.value;
    if (user != null) {
      unawaited(
        ref.read(savedSearchesRepositoryProvider).markSeen(user.uid, s.id),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final savedAsync = ref.watch(mySavedSearchesProvider);

    // Pushed from Profile: no tab bar (no tab owns this page), the
    // AppBar back button handles exit.
    return Scaffold(
      backgroundColor: AppColors.backgroundSecondary,
      appBar: const MkAppBar(title: 'Saved searches'),
      body: savedAsync.when(
        loading: () => const MkLoading(),
        error: (e, _) => MkErrorWidget(
          message: e.toString(),
          onRetry: () => ref.invalidate(mySavedSearchesProvider),
        ),
        data: (searches) {
          if (searches.isEmpty) {
            return MkEmptyState(
              title: 'No saved searches',
              subtitle:
                  'Save a filter combination from Search to get here, with new-listing counts.',
              icon: Icons.bookmark_outline_rounded,
              actionLabel: 'Go to search',
              onAction: () => context.push(AppRoutes.search),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(AppSizes.pagePadding),
            itemCount: searches.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (_, i) => _SavedSearchTile(
              search: searches[i],
              onOpen: () => _open(context, ref, searches[i]),
              onDelete: () async {
                final user = ref.read(authStateProvider).asData?.value;
                if (user == null) return;
                await ref
                    .read(savedSearchesRepositoryProvider)
                    .deleteSearch(user.uid, searches[i].id);
              },
            ),
          );
        },
      ),
    );
  }
}

class _SavedSearchTile extends ConsumerWidget {
  final SavedSearchModel search;
  final VoidCallback onOpen;
  final VoidCallback onDelete;
  const _SavedSearchTile({
    required this.search,
    required this.onOpen,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final countsAsync = ref.watch(
      savedSearchCountsProvider(savedSearchCountsKey(search)),
    );
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppSizes.radiusLg),
        border: Border.all(color: AppColors.border),
        boxShadow: AppSizes.shadowCard,
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onOpen,
          child: Padding(
            padding: const EdgeInsets.all(AppSizes.cardPadding),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: AppColors.primaryLight,
                    borderRadius: BorderRadius.circular(AppSizes.radiusMd),
                  ),
                  child: const Icon(
                    Icons.bookmark_rounded,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        search.name,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.grey900,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        search.summary,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.grey600,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      countsAsync.when(
                        loading: () => const Text(
                          'Counting matches…',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.grey600,
                          ),
                        ),
                        error: (_, _) => InkWell(
                          onTap: () => ref.invalidate(
                            savedSearchCountsProvider(
                              savedSearchCountsKey(search),
                            ),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.refresh_rounded,
                                size: 14,
                                color: AppColors.error,
                              ),
                              SizedBox(width: 4),
                              Text(
                                'Could not count matches. Tap to retry.',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: AppColors.error,
                                ),
                              ),
                            ],
                          ),
                        ),
                        data: (counts) => Text(
                          '${counts.$1} match${counts.$1 == 1 ? '' : 'es'}'
                          '${counts.$2 > 0 ? ' · ${counts.$2} new' : ''}',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: counts.$2 > 0
                                ? AppColors.accent
                                : AppColors.grey600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(
                    Icons.delete_outline_rounded,
                    color: AppColors.error,
                    semanticLabel: 'Delete saved search',
                  ),
                  tooltip: 'Delete saved search',
                  onPressed: () async {
                    final confirm = await showDialog<bool>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: const Text('Delete saved search?'),
                        content: Text('“${search.name}” will be removed.'),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(ctx, false),
                            child: const Text('Cancel'),
                          ),
                          TextButton(
                            onPressed: () => Navigator.pop(ctx, true),
                            child: const Text(
                              'Delete',
                              style: TextStyle(color: AppColors.error),
                            ),
                          ),
                        ],
                      ),
                    );
                    if (confirm == true) onDelete();
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
