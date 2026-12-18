import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:go_router/go_router.dart';
import 'package:school_erp_parent_app/core/config/app_config.dart';
import 'package:school_erp_parent_app/shared/widgets/main_scaffold.dart';
import 'package:school_erp_parent_app/shared/widgets/error_state_widget.dart';
import 'package:school_erp_parent_app/shared/widgets/empty_state_widget.dart';
import 'package:school_erp_parent_app/shared/widgets/app_skeletons.dart';
import 'gallery_controller.dart';

class GalleryListScreen extends ConsumerWidget {
  const GalleryListScreen({super.key});

  String _getFullImageUrl(String? path) {
    return AppConfig.getImageUrl(path);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final albumsState = ref.watch(galleryAlbumsProvider);

    return MainScaffold(
      title: 'Image Gallery',
      body: albumsState.when(
        loading: () => const AppGridSkeleton(crossAxisCount: 2, itemCount: 6),
        error: (err, stack) => ErrorStateWidget(
          error: err,
          onRetry: () => ref.refresh(galleryAlbumsProvider.future),
        ),
        data: (data) {
          final List albums = data['albums'] ?? [];

          if (albums.isEmpty) {
            return const EmptyStateWidget(
              title: 'NO ALBUMS',
              message: 'No school gallery albums published yet.',
              icon: Icons.photo_library_outlined,
            );
          }

          return RefreshIndicator(
            onRefresh: () => ref.refresh(galleryAlbumsProvider.future),
            child: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: albums.length,
              separatorBuilder: (context, index) => const SizedBox(height: 20),
              itemBuilder: (context, index) {
                final album = Map<String, dynamic>.from(albums[index]);
                final int albumId = album['id'] ?? 0;
                final String title = album['title'] ?? 'N/A';
                final String description = album['description'] ?? '';
                final String? cover = album['cover_image'];
                final int imgCount = album['images_count'] ?? 0;

                final String dateStr = album['created_at'] != null
                    ? DateFormat('MMM dd, yyyy').format(DateTime.parse(album['created_at']))
                    : 'N/A';

                final String coverUrl = _getFullImageUrl(cover);

                return GestureDetector(
                  onTap: () {
                    context.push('/dashboard/gallery/$albumId');
                  },
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.grey.shade200, width: 1.5),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withAlpha((0.02 * 255).round()),
                          blurRadius: 8,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Cover Image Section
                        Stack(
                          children: [
                            AspectRatio(
                              aspectRatio: 16 / 9,
                              child: coverUrl.isNotEmpty
                                  ? Image.network(
                                      coverUrl,
                                      fit: BoxFit.cover,
                                      errorBuilder: (context, error, stackTrace) => Container(
                                        color: const Color(0xFFF1F5F9),
                                        child: const Icon(
                                          Icons.broken_image_outlined,
                                          size: 40,
                                          color: Color(0xFF94A3B8),
                                        ),
                                      ),
                                    )
                                  : Container(
                                      color: const Color(0xFFF1F5F9),
                                      child: const Icon(
                                        Icons.photo_library_outlined,
                                        size: 40,
                                        color: Color(0xFF94A3B8),
                                      ),
                                    ),
                            ),
                            // Image count badge
                            Positioned(
                              top: 12,
                              right: 12,
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                decoration: BoxDecoration(
                                  color: Colors.black.withAlpha((0.6 * 255).round()),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(Icons.camera_alt_outlined, size: 14, color: Colors.white),
                                    const SizedBox(width: 4),
                                    Text(
                                      '$imgCount',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                        // Album details
                        Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                title,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF1E293B),
                                ),
                              ),
                              if (description.isNotEmpty) ...[
                                const SizedBox(height: 6),
                                Text(
                                  description,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: Color(0xFF64748B),
                                    height: 1.3,
                                  ),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                              const SizedBox(height: 16),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Row(
                                    children: [
                                      const Icon(Icons.calendar_today_outlined, size: 14, color: Color(0xFF94A3B8)),
                                      const SizedBox(width: 6),
                                      Text(
                                        dateStr,
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: Color(0xFF64748B),
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const Row(
                                    children: [
                                      Text(
                                        'View Gallery',
                                        style: TextStyle(
                                          color: Color(0xFF3B82F6),
                                          fontSize: 12,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      SizedBox(width: 4),
                                      Icon(Icons.arrow_forward, size: 14, color: Color(0xFF3B82F6)),
                                    ],
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
