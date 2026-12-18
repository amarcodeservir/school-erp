import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:school_erp_parent_app/core/config/app_config.dart';
import 'package:school_erp_parent_app/shared/widgets/main_scaffold.dart';
import 'package:school_erp_parent_app/shared/widgets/error_state_widget.dart';
import 'package:school_erp_parent_app/shared/widgets/empty_state_widget.dart';
import 'gallery_controller.dart';

class GalleryDetailsScreen extends ConsumerWidget {
  final int albumId;
  const GalleryDetailsScreen({super.key, required this.albumId});

  String _getFullImageUrl(String? path) {
    return AppConfig.getImageUrl(path);
  }

  void _openFullscreenViewer(BuildContext context, List images, int initialIndex) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => _FullscreenGalleryViewer(
          images: images,
          initialIndex: initialIndex,
          imageUrlResolver: _getFullImageUrl,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final albumDetailsState = ref.watch(galleryAlbumDetailsProvider(albumId));

    return albumDetailsState.when(
      loading: () => const MainScaffold(
        title: 'Gallery Album',
        body: Center(
          child: CircularProgressIndicator(
            color: Color(0xFF0F766E),
          ),
        ),
      ),
      error: (err, stack) => MainScaffold(
        title: 'Gallery Album',
        body: ErrorStateWidget(
          error: err,
          onRetry: () => ref.refresh(galleryAlbumDetailsProvider(albumId).future),
        ),
      ),
      data: (data) {
        final album = Map<String, dynamic>.from(data['album'] ?? {});
        final String title = album['title'] ?? 'Gallery Album';
        final List images = album['images'] ?? [];

        return MainScaffold(
          title: title,
          body: images.isEmpty
              ? const EmptyStateWidget(
                  title: 'NO IMAGES',
                  message: 'This album does not have any images yet.',
                  icon: Icons.image_not_supported_outlined,
                )
              : GridView.builder(
                  padding: const EdgeInsets.all(12),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                    childAspectRatio: 1.0,
                  ),
                  itemCount: images.length,
                  itemBuilder: (context, index) {
                    final img = Map<String, dynamic>.from(images[index]);
                    final String? path = img['file_path'];
                    final String caption = img['caption'] ?? '';
                    final String imageUrl = _getFullImageUrl(path);

                    return GestureDetector(
                      onTap: () => _openFullscreenViewer(context, images, index),
                      child: Hero(
                        tag: 'gallery_img_$index',
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.grey.shade200),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withAlpha((0.02 * 255).round()),
                                blurRadius: 4,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              imageUrl.isNotEmpty
                                  ? Image.network(
                                      imageUrl,
                                      fit: BoxFit.cover,
                                      errorBuilder: (context, error, stackTrace) => Container(
                                        color: const Color(0xFFF1F5F9),
                                        child: const Icon(
                                          Icons.broken_image_outlined,
                                          size: 30,
                                          color: Color(0xFF94A3B8),
                                        ),
                                      ),
                                    )
                                  : Container(
                                      color: const Color(0xFFF1F5F9),
                                      child: const Icon(
                                        Icons.photo,
                                        size: 30,
                                        color: Color(0xFF94A3B8),
                                      ),
                                    ),
                              if (caption.isNotEmpty)
                                Positioned(
                                  bottom: 0,
                                  left: 0,
                                  right: 0,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        begin: Alignment.bottomCenter,
                                        end: Alignment.topCenter,
                                        colors: [
                                          Colors.black.withAlpha((0.7 * 255).round()),
                                          Colors.transparent,
                                        ],
                                      ),
                                    ),
                                    child: Text(
                                      caption,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w500,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
        );
      },
    );
  }
}

class _FullscreenGalleryViewer extends StatefulWidget {
  final List images;
  final int initialIndex;
  final String Function(String?) imageUrlResolver;

  const _FullscreenGalleryViewer({
    required this.images,
    required this.initialIndex,
    required this.imageUrlResolver,
  });

  @override
  State<_FullscreenGalleryViewer> createState() => _FullscreenGalleryViewerState();
}

class _FullscreenGalleryViewerState extends State<_FullscreenGalleryViewer> {
  late PageController _pageController;
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    _pageController = PageController(initialPage: widget.initialIndex);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        iconTheme: const IconThemeData(color: Colors.white),
        title: Text(
          '${_currentIndex + 1} / ${widget.images.length}',
          style: const TextStyle(color: Colors.white, fontSize: 16),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.close, color: Colors.white),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          PageView.builder(
            controller: _pageController,
            onPageChanged: (index) {
              setState(() {
                _currentIndex = index;
              });
            },
            itemCount: widget.images.length,
            itemBuilder: (context, index) {
              final img = Map<String, dynamic>.from(widget.images[index]);
              final String? path = img['file_path'];
              final String imageUrl = widget.imageUrlResolver(path);

              return InteractiveViewer(
                minScale: 0.5,
                maxScale: 3.0,
                child: Center(
                  child: Hero(
                    tag: 'gallery_img_$index',
                    child: imageUrl.isNotEmpty
                        ? Image.network(
                            imageUrl,
                            fit: BoxFit.contain,
                            errorBuilder: (context, error, stackTrace) => const Icon(
                              Icons.broken_image_outlined,
                              size: 60,
                              color: Colors.white30,
                            ),
                          )
                        : const Icon(
                            Icons.photo,
                            size: 60,
                            color: Colors.white30,
                          ),
                  ),
                ),
              );
            },
          ),
          // Caption display at bottom
          Positioned(
            bottom: 30,
            left: 20,
            right: 20,
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.black.withAlpha((0.6 * 255).round()),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                Map<String, dynamic>.from(widget.images[_currentIndex])['caption'] ?? '',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.w400,
                ),
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
