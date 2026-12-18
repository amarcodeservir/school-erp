import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:school_erp_parent_app/core/config/app_config.dart';
import 'package:school_erp_parent_app/shared/widgets/main_scaffold.dart';
import 'package:school_erp_parent_app/shared/widgets/error_state_widget.dart';
import 'package:school_erp_parent_app/shared/widgets/app_skeletons.dart';
import 'package:school_erp_parent_app/core/error/error_handler.dart';
import 'package:school_erp_parent_app/features/dashboard/presentation/dashboard_controller.dart';
import 'library_controller.dart';

class LibraryScreen extends ConsumerStatefulWidget {
  const LibraryScreen({super.key});

  @override
  ConsumerState<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends ConsumerState<LibraryScreen> {
  final TextEditingController _searchController = TextEditingController();
  bool _isSubmitting = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String _getFullImageUrl(String? path) {
    return AppConfig.getImageUrl(path);
  }

  Future<void> _handleBookRequest(int bookId) async {
    final selectedChild = ref.read(dashboardControllerProvider).value?.selectedChild;
    if (selectedChild == null) return;

    setState(() {
      _isSubmitting = true;
    });

    try {
      final repository = ref.read(libraryRepositoryProvider);
      final response = await repository.requestBook(
        studentId: selectedChild['id'],
        bookId: bookId,
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(response['message'] ?? 'Book request submitted successfully.'),
          backgroundColor: Colors.green,
        ),
      );
      // Invalidate data to refresh listings
      ref.read(libraryControllerProvider.notifier).refresh();
    } catch (e) {
      if (!mounted) return;
      final appError = ErrorHandler.handle(e);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(appError.message),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final controllerState = ref.watch(libraryControllerProvider);

    return MainScaffold(
      title: 'School Library',
      body: controllerState.when(
        loading: () => const AppListSkeleton(),
        error: (err, stack) => ErrorStateWidget(
          error: err,
          onRetry: () => ref.read(libraryControllerProvider.notifier).refresh(),
        ),
        data: (stateValue) {
          final dataState = stateValue.data;

          return dataState.when(
            loading: () => const AppListSkeleton(),
            error: (err, stack) => ErrorStateWidget(
              error: err,
              onRetry: () => ref.read(libraryControllerProvider.notifier).refresh(),
            ),
            data: (data) {
              final List currentlyIssued = data['currently_issued'] ??
                  data['issued_books'] ??
                  data['issued'] ??
                  data['active_issues'] ??
                  data['borrowed_books'] ??
                  [];

              final List issueHistory = data['issue_history'] ??
                  data['history'] ??
                  data['borrow_history'] ??
                  data['previous_issues'] ??
                  [];

              final List categories = data['categories'] ??
                  data['category_list'] ??
                  data['book_categories'] ??
                  [];

              final List catalogBooks = data['catalog_books'] ??
                  data['books'] ??
                  data['catalog'] ??
                  data['book_list'] ??
                  [];

              final List featuredBooks = data['featured_books'] ??
                  data['featured'] ??
                  data['recent_books'] ??
                  catalogBooks;

              final int totalBorrowed = data['total_borrowed'] ??
                  data['total_books'] ??
                  data['borrowed_count'] ??
                  (issueHistory.length + currentlyIssued.length);

              final int currentCount = data['current_count'] ??
                  data['issued_count'] ??
                  data['active_count'] ??
                  currentlyIssued.length;

              final int overdueCount = data['overdue_count'] ??
                  data['overdue'] ??
                  data['overdue_books_count'] ??
                  0;

              final selectedCategoryId = stateValue.categoryId;
              final bool isSearchingOrFiltering = stateValue.searchQuery.isNotEmpty || selectedCategoryId != null;
              final List displayedBooks = isSearchingOrFiltering ? catalogBooks : featuredBooks;

              return RefreshIndicator(
                onRefresh: () => ref.read(libraryControllerProvider.notifier).refresh(),
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // 1. Header Banner Card with Stats
                      _buildHeaderBanner(
                        totalBorrowed: totalBorrowed,
                        currentCount: currentCount,
                        overdueCount: overdueCount,
                      ),

                      // 2. Search & Category Filters
                      _buildSearchAndFilters(categories, selectedCategoryId),

                      // 3. Your Issued Books Section (if any)
                      if (currentlyIssued.isNotEmpty) ...[
                        _buildSectionHeader('Your Issued Books', Icons.menu_book_outlined),
                        _buildIssuedBooksList(currentlyIssued),
                      ],

                      // 4. Books Shelf (Discover / Catalog)
                      _buildSectionHeader(
                        isSearchingOrFiltering ? 'Search Results' : 'Recently Added Books',
                        Icons.explore_outlined,
                      ),
                      _buildBooksCatalog(displayedBooks),

                      // 5. Borrowing History (if any)
                      if (issueHistory.isNotEmpty) ...[
                        _buildSectionHeader('Borrowing History', Icons.history),
                        _buildBorrowingHistory(issueHistory),
                      ],

                      const SizedBox(height: 30),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildHeaderBanner({
    required int totalBorrowed,
    required int currentCount,
    required int overdueCount,
  }) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Theme.of(context).primaryColor,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Theme.of(context).primaryColor.withAlpha((0.2 * 255).round()),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.library_books, color: Colors.white, size: 28),
              SizedBox(width: 10),
              Text(
                'School Library',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Discover books, track your reading, and explore the library catalog.',
            style: TextStyle(
              color: Colors.white.withAlpha((0.85 * 255).round()),
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildStatItem('ISSUED', '$currentCount', const Color(0xFF3B82F6)),
              _buildStatItem('OVERDUE', '$overdueCount', const Color(0xFFEF4444)),
              _buildStatItem('TOTAL BORROWED', '$totalBorrowed', const Color(0xFF10B981)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem(String label, String value, Color badgeColor) {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 4),
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white.withAlpha((0.12 * 255).round()),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: Colors.white.withAlpha((0.15 * 255).round()),
            width: 1,
          ),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 4),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: badgeColor,
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                label,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 8,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchAndFilters(List categories, int? selectedCategoryId) {
    return Column(
      children: [
        // Search Input
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _searchController,
                  onSubmitted: (value) {
                    ref.read(libraryControllerProvider.notifier).updateSearch(value.trim());
                  },
                  decoration: InputDecoration(
                    hintText: 'Search title, author or ISBN...',
                    prefixIcon: const Icon(Icons.search, color: Color(0xFF64748B)),
                    suffixIcon: _searchController.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear, color: Color(0xFF64748B)),
                            onPressed: () {
                              _searchController.clear();
                              ref.read(libraryControllerProvider.notifier).updateSearch('');
                            },
                          )
                        : null,
                    filled: true,
                    fillColor: Colors.white,
                    contentPadding: const EdgeInsets.symmetric(vertical: 12),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: Colors.grey.shade200, width: 1.5),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: Colors.grey.shade200, width: 1.5),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: Theme.of(context).primaryColor, width: 1.5),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              ElevatedButton(
                onPressed: () {
                  ref.read(libraryControllerProvider.notifier).updateSearch(_searchController.text.trim());
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF1E293B),
                  padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text('Search', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Horizontal scrolling category chips
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              FilterChip(
                label: const Text('All Categories'),
                selected: selectedCategoryId == null,
                onSelected: (selected) {
                  if (selected) {
                    ref.read(libraryControllerProvider.notifier).updateCategory(null);
                  }
                },
                selectedColor: Theme.of(context).primaryColor.withAlpha((0.1 * 255).round()),
                checkmarkColor: Theme.of(context).primaryColor,
                labelStyle: TextStyle(
                  color: selectedCategoryId == null ? Theme.of(context).primaryColor : const Color(0xFF64748B),
                  fontWeight: selectedCategoryId == null ? FontWeight.bold : FontWeight.normal,
                ),
                backgroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                  side: BorderSide(
                    color: selectedCategoryId == null ? Theme.of(context).primaryColor : Colors.grey.shade200,
                  ),
                ),
              ),
              ...categories.map((catData) {
                final category = Map<String, dynamic>.from(catData);
                final int id = category['id'] ?? 0;
                final String name = category['name'] ?? '';
                final int booksCount = category['books_count'] ?? 0;
                final bool isSelected = selectedCategoryId == id;

                return Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: FilterChip(
                    label: Text('$name ($booksCount)'),
                    selected: isSelected,
                    onSelected: (selected) {
                      ref.read(libraryControllerProvider.notifier).updateCategory(selected ? id : null);
                    },
                    selectedColor: Theme.of(context).primaryColor.withAlpha((0.1 * 255).round()),
                    checkmarkColor: Theme.of(context).primaryColor,
                    labelStyle: TextStyle(
                      color: isSelected ? Theme.of(context).primaryColor : const Color(0xFF64748B),
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                    ),
                    backgroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                      side: BorderSide(
                        color: isSelected ? Theme.of(context).primaryColor : Colors.grey.shade200,
                      ),
                    ),
                  ),
                );
              }),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSectionHeader(String title, IconData icon) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 12),
      child: Row(
        children: [
          Icon(icon, size: 20, color: Theme.of(context).primaryColor),
          const SizedBox(width: 8),
          Text(
            title,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Color(0xFF1E293B),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildIssuedBooksList(List issued) {
    return SizedBox(
      height: 120,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: issued.length,
        itemBuilder: (context, index) {
          final issue = Map<String, dynamic>.from(issued[index]);
          final book = issue['book'] is Map ? Map<String, dynamic>.from(issue['book']) : issue;
          final String title = book['title'] ?? issue['title'] ?? 'Unknown Book';
          final String author = book['author'] ?? issue['author'] ?? 'Unknown Author';
          final String coverUrlRaw = book['cover_url'] ?? book['cover_image'] ?? issue['cover_url'] ?? issue['cover_image'] ?? '';
          final String coverUrl = coverUrlRaw.isNotEmpty ? _getFullImageUrl(coverUrlRaw) : '';
          
          final String issueDateStr = issue['issue_date'] != null
              ? DateFormat('dd MMM').format(DateTime.parse(issue['issue_date']))
              : 'N/A';
          final String dueDateStr = issue['due_date'] != null
              ? DateFormat('dd MMM, yyyy').format(DateTime.parse(issue['due_date']))
              : 'N/A';

          final DateTime? dueDate = issue['due_date'] != null ? DateTime.tryParse(issue['due_date']) : null;
          final bool isOverdue = dueDate != null && dueDate.isBefore(DateTime.now());
          final int daysDiff = dueDate != null ? dueDate.difference(DateTime.now()).inDays.abs() : 0;

          return Container(
            width: 280,
            margin: const EdgeInsets.only(right: 12),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.grey.shade100, width: 1.5),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withAlpha((0.02 * 255).round()),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              children: [
                // Book cover or placeholder
                Container(
                  width: 55,
                  height: 80,
                  decoration: BoxDecoration(
                    color: Theme.of(context).primaryColor.withAlpha((0.1 * 255).round()),
                    borderRadius: BorderRadius.circular(8),
                    image: coverUrl.isNotEmpty
                        ? DecorationImage(
                            image: NetworkImage(coverUrl),
                            fit: BoxFit.cover,
                          )
                        : null,
                  ),
                  child: coverUrl.isEmpty
                      ? Center(
                          child: Text(
                            title.isNotEmpty ? title[0] : 'B',
                            style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              color: Theme.of(context).primaryColor,
                            ),
                          ),
                        )
                      : null,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1E293B),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        'by $author',
                        style: const TextStyle(
                          fontSize: 11,
                          color: Color(0xFF64748B),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Issued: $issueDateStr',
                        style: const TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Due: $dueDateStr',
                            style: const TextStyle(fontSize: 11, color: Color(0xFF64748B), fontWeight: FontWeight.w500),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: isOverdue ? const Color(0xFFFEE2E2) : const Color(0xFFFEF3C7),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              isOverdue ? '$daysDiff d overdue' : '$daysDiff d left',
                              style: TextStyle(
                                color: isOverdue ? const Color(0xFFEF4444) : const Color(0xFFD97706),
                                fontSize: 9,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildBooksCatalog(List books) {
    if (books.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(32),
        child: Center(
          child: Text(
            'No books found in this category.',
            style: TextStyle(color: Color(0xFF64748B)),
          ),
        ),
      );
    }

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 0.68,
      ),
      itemCount: books.length,
      itemBuilder: (context, index) {
        final book = Map<String, dynamic>.from(books[index]);
        final int id = book['id'] ?? 0;
        final String title = book['title'] ?? 'N/A';
        final String author = book['author'] ?? 'N/A';
        final String? coverRaw = book['cover_url'] ?? book['cover_image'];
        final int available = book['available_quantity'] ?? 0;
        final int quantity = book['quantity'] ?? 0;
        final String? ebookFile = book['ebook_file'];
        final bool isEbook = ebookFile != null && ebookFile.isNotEmpty;

        final String coverUrl = _getFullImageUrl(coverRaw);

        return Card(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: Colors.grey.shade100, width: 1.5),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Cover picture with gradient banner/icon
              Expanded(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    coverUrl.isNotEmpty
                        ? Image.network(
                            coverUrl,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) => _buildPlaceholderCover(title),
                          )
                        : _buildPlaceholderCover(title),
                    if (isEbook)
                      Positioned(
                        top: 8,
                        left: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                          decoration: BoxDecoration(
                            color: const Color(0xFF3B82F6),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: const Row(
                            children: [
                              Icon(Icons.computer, size: 10, color: Colors.white),
                              SizedBox(width: 4),
                              Text('E-BOOK', style: TextStyle(color: Colors.white, fontSize: 8, fontWeight: FontWeight.bold)),
                            ],
                          ),
                        ),
                      ),
                    Positioned(
                      bottom: 8,
                      right: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                        decoration: BoxDecoration(
                          color: available > 0 ? const Color(0xFFD1FAE5) : const Color(0xFFFEE2E2),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          '$available/$quantity available',
                          style: TextStyle(
                            color: available > 0 ? const Color(0xFF065F46) : const Color(0xFF991B1B),
                            fontSize: 8,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Title and details
              Padding(
                padding: const EdgeInsets.all(8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1E293B),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      author,
                      style: const TextStyle(
                        fontSize: 10,
                        color: Color(0xFF64748B),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 8),

                    // Actions Button
                    SizedBox(
                      width: double.infinity,
                      height: 32,
                      child: _isSubmitting
                          ? Center(child: SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Theme.of(context).primaryColor)))
                          : isEbook
                              ? OutlinedButton.icon(
                                  onPressed: () {
                                    // Open E-Book via content viewer or browser
                                    final ebookUrl = _getFullImageUrl(ebookFile);
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) => Scaffold(
                                          appBar: AppBar(
                                            title: Text(title),
                                            backgroundColor: Colors.white,
                                            foregroundColor: Colors.black87,
                                            elevation: 0,
                                          ),
                                          body: Center(
                                            child: Text('Viewing PDF/e-Book at $ebookUrl (Feature Coming Soon)'),
                                          ),
                                        ),
                                      ),
                                    );
                                  },
                                  icon: const Icon(Icons.menu_book, size: 12),
                                  label: const Text('Read Online', style: TextStyle(fontSize: 10)),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: const Color(0xFF3B82F6),
                                    side: const BorderSide(color: Color(0xFF3B82F6)),
                                    padding: EdgeInsets.zero,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                  ),
                                )
                              : ElevatedButton(
                                  onPressed: available > 0 ? () => _handleBookRequest(id) : null,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Theme.of(context).primaryColor,
                                    disabledBackgroundColor: Colors.grey.shade100,
                                    padding: EdgeInsets.zero,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                  ),
                                  child: Text(
                                    available > 0 ? 'Request Book' : 'Out of Stock',
                                    style: TextStyle(
                                      color: available > 0 ? Colors.white : Colors.grey.shade400,
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildPlaceholderCover(String title) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Theme.of(context).primaryColor.withAlpha((0.15 * 255).round()),
            Theme.of(context).primaryColor.withAlpha((0.05 * 255).round()),
          ],
        ),
      ),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.menu_book,
              size: 32,
              color: Theme.of(context).primaryColor.withAlpha((0.4 * 255).round()),
            ),
            const SizedBox(height: 8),
            Text(
              title.isNotEmpty ? title[0] : 'B',
              style: TextStyle(
                fontSize: 48,
                fontWeight: FontWeight.w900,
                color: Theme.of(context).primaryColor.withAlpha((0.3 * 255).round()),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBorrowingHistory(List history) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade100, width: 1.5),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          Container(
            color: const Color(0xFFF8FAFC),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  flex: 3,
                  child: Text('Book', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11, color: Color(0xFF64748B))),
                ),
                Expanded(
                  flex: 2,
                  child: Text('Issued', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11, color: Color(0xFF64748B))),
                ),
                Expanded(
                  flex: 2,
                  child: Text('Returned', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11, color: Color(0xFF64748B))),
                ),
                Expanded(
                  flex: 1,
                  child: Text(
                    'Fine',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11, color: Color(0xFF64748B)),
                    textAlign: TextAlign.right,
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: Color(0xFFE2E8F0)),
          ...history.map((issueData) {
            final issue = Map<String, dynamic>.from(issueData);
            final book = issue['book'] is Map ? Map<String, dynamic>.from(issue['book']) : issue;
            final String title = book['title'] ?? issue['title'] ?? 'N/A';
            final String author = book['author'] ?? issue['author'] ?? 'N/A';

            final String issueDateStr = issue['issue_date'] != null
                ? DateFormat('dd MMM, yyyy').format(DateTime.parse(issue['issue_date']))
                : 'N/A';
            final String returnDateStr = issue['return_date'] != null
                ? DateFormat('dd MMM, yyyy').format(DateTime.parse(issue['return_date']))
                : 'N/A';

            final fine = issue['fine_amount'] != null ? '${issue['fine_amount']}' : '—';

            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    flex: 3,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Color(0xFF1E293B)),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          author,
                          style: const TextStyle(fontSize: 10, color: Color(0xFF64748B)),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    flex: 2,
                    child: Text(
                      issueDateStr,
                      style: const TextStyle(fontSize: 11, color: Color(0xFF334155)),
                    ),
                  ),
                  Expanded(
                    flex: 2,
                    child: Row(
                      children: [
                        const Icon(Icons.check_circle_outline, size: 12, color: Colors.green),
                        const SizedBox(width: 4),
                        Text(
                          returnDateStr,
                          style: const TextStyle(fontSize: 11, color: Color(0xFF334155)),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    flex: 1,
                    child: Text(
                      fine,
                      style: const TextStyle(fontSize: 11, color: Color(0xFFEF4444), fontWeight: FontWeight.bold),
                      textAlign: TextAlign.end,
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}
