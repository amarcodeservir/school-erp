// lib/features/classwork/presentation/classwork_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_html/flutter_html.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:school_erp_parent_app/shared/widgets/main_scaffold.dart';
import 'package:school_erp_parent_app/shared/widgets/error_state_widget.dart';
import 'package:school_erp_parent_app/shared/widgets/empty_state_widget.dart';
import 'package:school_erp_parent_app/shared/widgets/app_skeletons.dart';
import '../data/models/classwork_entry.dart';
import 'classwork_providers.dart';

class ClassworkScreen extends ConsumerStatefulWidget {
  const ClassworkScreen({super.key});

  @override
  ConsumerState<ClassworkScreen> createState() => _ClassworkScreenState();
}

class _ClassworkScreenState extends ConsumerState<ClassworkScreen> {
  final ScrollController _scroll = ScrollController();
  final List<ClassworkEntry> _entries = [];
  final Map<int, String> _knownSubjects = {}; // id -> name (for the filter)

  int _page = 1;
  int _lastPage = 1;
  bool _loading = true;
  bool _loadingMore = false;
  Object? _error;

  DateTime? _date;
  int? _subjectId;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    _refresh();
  }

  @override
  void dispose() {
    _scroll.removeListener(_onScroll);
    _scroll.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scroll.position.pixels >= _scroll.position.maxScrollExtent - 300) {
      _loadMore();
    }
  }

  Future<void> _refresh() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    await _fetch(page: 1, replace: true);
  }

  Future<void> _loadMore() async {
    if (_loadingMore || _loading || _page >= _lastPage) return;
    setState(() => _loadingMore = true);
    await _fetch(page: _page + 1, replace: false);
  }

  Future<void> _fetch({required int page, required bool replace}) async {
    try {
      final studentId = ref.read(classworkActiveStudentIdProvider);
      final result = await ref.read(classworkRepositoryProvider).getClasswork(
            studentId: studentId,
            page: page,
            date: _date == null ? null : DateFormat('yyyy-MM-dd').format(_date!),
            subjectId: _subjectId,
          );

      if (!mounted) return;
      setState(() {
        if (replace) {
          _entries
            ..clear()
            ..addAll(result.entries);
        } else {
          _entries.addAll(result.entries);
        }
        for (final e in result.entries) {
          if (e.subjectId != null && e.subject != null) {
            _knownSubjects[e.subjectId!] = e.subject!;
          }
        }
        _page = result.currentPage;
        _lastPage = result.lastPage;
        _loading = false;
        _loadingMore = false;
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadingMore = false;
        if (replace) _error = e;
      });
    }
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) {
      setState(() => _date = picked);
      _refresh();
    }
  }

  @override
  Widget build(BuildContext context) {
    return MainScaffold(
      title: 'Classwork & Logbook',
      body: Column(
        children: [
          _filterBar(),
          Expanded(child: _list()),
        ],
      ),
    );
  }

  Widget _filterBar() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Row(
        children: [
          Expanded(
            child: OutlinedButton.icon(
              onPressed: _pickDate,
              icon: const Icon(Icons.date_range_rounded, size: 18),
              label: Text(
                _date == null ? 'Any date' : DateFormat('dd MMM yyyy').format(_date!),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: DropdownButtonFormField<int?>(
              key: ValueKey(_subjectId),
              initialValue: _subjectId,
              isExpanded: true,
              decoration: const InputDecoration(
                isDense: true,
                contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                border: OutlineInputBorder(),
              ),
              hint: const Text('All Subjects'),
              items: [
                const DropdownMenuItem<int?>(value: null, child: Text('All Subjects')),
                ..._knownSubjects.entries.map(
                  (e) => DropdownMenuItem<int?>(value: e.key, child: Text(e.value, overflow: TextOverflow.ellipsis)),
                ),
              ],
              onChanged: (v) {
                setState(() => _subjectId = v);
                _refresh();
              },
            ),
          ),
          if (_date != null || _subjectId != null) ...[
            const SizedBox(width: 6),
            IconButton(
              tooltip: 'Clear filters',
              icon: const Icon(Icons.filter_alt_off_outlined),
              onPressed: () {
                setState(() {
                  _date = null;
                  _subjectId = null;
                });
                _refresh();
              },
            ),
          ],
        ],
      ),
    );
  }

  Widget _list() {
    if (_loading) {
      return const AppListSkeleton();
    }
    if (_error != null) {
      return ErrorStateWidget(error: _error, onRetry: _refresh);
    }
    if (_entries.isEmpty) {
      return const EmptyStateWidget(
        title: 'NO CLASSWORK',
        message: 'Classwork and logbook entries for your class will appear here.',
        icon: Icons.menu_book_outlined,
      );
    }

    return RefreshIndicator(
      onRefresh: _refresh,
      child: ListView.separated(
        controller: _scroll,
        padding: const EdgeInsets.all(16),
        itemCount: _entries.length + (_page < _lastPage ? 1 : 0),
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (context, i) {
          if (i >= _entries.length) {
            return const Padding(
              padding: EdgeInsets.all(16),
              child: Center(child: CircularProgressIndicator()),
            );
          }
          return _ClassworkCard(entry: _entries[i]);
        },
      ),
    );
  }
}

class _ClassworkCard extends StatelessWidget {
  final ClassworkEntry entry;
  const _ClassworkCard({required this.entry});

  String get _dateLabel {
    if (entry.date == null) return '';
    try {
      return DateFormat('EEE, dd MMM yyyy').format(DateTime.parse(entry.date!));
    } catch (_) {
      return entry.date!;
    }
  }

  Color _getSubjectColor(String? subject) {
    if (subject == null || subject.isEmpty) return const Color(0xFF64748B);
    final colors = [
      const Color(0xFF2563EB), // Blue
      const Color(0xFF16A34A), // Green
      const Color(0xFFD97706), // Amber
      const Color(0xFF9333EA), // Purple
      const Color(0xFFE11D48), // Rose
      const Color(0xFF0891B2), // Cyan
      const Color(0xFF4F46E5), // Indigo
      const Color(0xFFBE185D), // Pink
      const Color(0xFF0D9488), // Teal
    ];
    final hash = subject.codeUnits.fold(0, (prev, curr) => prev + curr);
    return colors[hash % colors.length];
  }

  @override
  Widget build(BuildContext context) {
    final Color subjectColor = _getSubjectColor(entry.subject);

    return Container(
      decoration: BoxDecoration(
        color: subjectColor.withAlpha((0.02 * 255).round()), // Very faint tint
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: subjectColor.withAlpha((0.15 * 255).round()), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: subjectColor.withAlpha((0.05 * 255).round()),
            blurRadius: 10,
            offset: const Offset(0, 4),
          )
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Thick colorful left border
            Container(
              width: 5,
              color: subjectColor,
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        _TypeChip(type: entry.type),
                        if (entry.subject != null) ...[
                          const SizedBox(width: 8),
                          _SubjectChip(subject: entry.subject!, color: subjectColor),
                        ],
                        const Spacer(),
                        if (_dateLabel.isNotEmpty)
                          Text(
                            _dateLabel,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: subjectColor.withAlpha((0.7 * 255).round()),
                            ),
                          ),
                      ],
                    ),
                    if ((entry.topic ?? '').isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Text(
                        entry.topic!,
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF1E293B)),
                      ),
                    ],
                    if (entry.teacher != null) ...[
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Icon(Icons.person_outline, size: 14, color: subjectColor.withAlpha((0.6 * 255).round())),
                          const SizedBox(width: 4),
                          Text('Taught by ${entry.teacher}',
                              style: const TextStyle(fontSize: 12, color: Color(0xFF64748B))),
                        ],
                      ),
                    ],
                    if ((entry.content ?? '').trim().isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Html(
                        data: entry.content!,
                        style: {
                          'body': Style(
                            margin: Margins.zero,
                            padding: HtmlPaddings.zero,
                            color: const Color(0xFF334155),
                            fontSize: FontSize(13.5),
                            lineHeight: const LineHeight(1.5),
                          ),
                        },
                      ),
                    ],
                    if (entry.attachments.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Divider(height: 1, color: subjectColor.withAlpha((0.15 * 255).round())),
                      const SizedBox(height: 12),
                      ...List.generate(entry.attachments.length, (i) {
                        final url = entry.attachments[i];
                        return Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: OutlinedButton.icon(
                            onPressed: () => context.push('/dashboard/content-viewer', extra: {
                              'title': entry.topic ?? 'Attachment',
                              'content': url,
                              'type': 'file',
                            }),
                            icon: Icon(Icons.attach_file, size: 18, color: subjectColor),
                            label: Text(
                              'View Attachment ${i + 1}',
                              style: TextStyle(color: subjectColor, fontWeight: FontWeight.bold),
                            ),
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(double.infinity, 44),
                              side: BorderSide(color: subjectColor.withAlpha((0.3 * 255).round())),
                              backgroundColor: subjectColor.withAlpha((0.05 * 255).round()),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            ),
                          ),
                        );
                      }),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TypeChip extends StatelessWidget {
  final String type;
  const _TypeChip({required this.type});

  @override
  Widget build(BuildContext context) {
    final t = type.toLowerCase();
    final isNotes = t == 'notes';
    final bg = isNotes ? const Color(0xFFFEF3C7) : const Color(0xFFE0E7FF);
    final fg = isNotes ? const Color(0xFFB45309) : const Color(0xFF4338CA);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(6)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(isNotes ? Icons.lightbulb_outline_rounded : Icons.menu_book_outlined, size: 14, color: fg),
          const SizedBox(width: 4),
          Text(
            type.isEmpty ? 'Classwork' : '${type[0].toUpperCase()}${type.substring(1)}',
            style: TextStyle(color: fg, fontWeight: FontWeight.w700, fontSize: 11),
          ),
        ],
      ),
    );
  }
}

class _SubjectChip extends StatelessWidget {
  final String subject;
  final Color color;
  const _SubjectChip({required this.subject, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withAlpha((0.1 * 255).round()),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withAlpha((0.2 * 255).round())),
      ),
      child: Text(
        subject,
        style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w700),
      ),
    );
  }
}
