import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:school_erp_parent_app/features/dashboard/presentation/dashboard_controller.dart';
import '../data/gallery_repository.dart';

final galleryRepositoryProvider = Provider<GalleryRepository>((ref) {
  return GalleryRepository();
});

final galleryAlbumsProvider = FutureProvider.autoDispose<Map<String, dynamic>>((ref) async {
  final selectedChild = ref.watch(dashboardControllerProvider).value?.selectedChild;
  if (selectedChild == null) throw 'No student selected.';

  final repository = ref.watch(galleryRepositoryProvider);
  return repository.getAlbums(studentId: selectedChild['id']);
});

final galleryAlbumDetailsProvider = FutureProvider.autoDispose.family<Map<String, dynamic>, int>((ref, albumId) async {
  final selectedChild = ref.watch(dashboardControllerProvider).value?.selectedChild;
  if (selectedChild == null) throw 'No student selected.';

  final repository = ref.watch(galleryRepositoryProvider);
  return repository.getAlbumDetails(studentId: selectedChild['id'], albumId: albumId);
});
