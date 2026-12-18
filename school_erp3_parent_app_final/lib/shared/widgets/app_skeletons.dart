import 'package:flutter/material.dart';

/// Shared skeleton (shimmer) placeholders used in the `loading:` branch of
/// `AsyncValue.when(...)` across the app. These replace the old
/// `Center(child: CircularProgressIndicator())` so screens fade content in
/// rather than snapping from a blank spinner — the app feels far more fluent.
///
/// Implemented with a small self-contained shimmer (no external package), so it
/// stays compatible across Flutter SDK versions. Each skeleton lays out grey
/// "bones" in the shape of the real content and sweeps a highlight across them.

// ── Bone primitives ─────────────────────────────────────────────────────────

const Color _boneColor = Color(0xFFE2E5E9);
const Color _boneHighlight = Color(0xFFF4F6F8);

/// A single grey placeholder shape (line, block, circle).
class _Bone extends StatelessWidget {
  final double? width;
  final double height;
  final BorderRadius borderRadius;

  const _Bone({
    this.width,
    this.height = 14,
    this.borderRadius = const BorderRadius.all(Radius.circular(6)),
  });

  const _Bone.circle({required double size})
      : width = size,
        height = size,
        borderRadius = const BorderRadius.all(Radius.circular(999));

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(color: _boneColor, borderRadius: borderRadius),
    );
  }
}

/// Sweeps a moving highlight across its (opaque) bone children.
class _Shimmer extends StatefulWidget {
  final Widget child;
  const _Shimmer({required this.child});

  @override
  State<_Shimmer> createState() => _ShimmerState();
}

class _ShimmerState extends State<_Shimmer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      child: widget.child,
      builder: (context, child) {
        return ShaderMask(
          blendMode: BlendMode.srcATop,
          shaderCallback: (bounds) {
            final slide = (_controller.value * 2 - 1) * bounds.width;
            return LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: const [_boneColor, _boneHighlight, _boneColor],
              stops: const [0.35, 0.5, 0.65],
              transform: _SlideGradient(slide),
            ).createShader(bounds);
          },
          child: child,
        );
      },
    );
  }
}

class _SlideGradient extends GradientTransform {
  final double dx;
  const _SlideGradient(this.dx);

  @override
  Matrix4? transform(Rect bounds, {TextDirection? textDirection}) {
    return Matrix4.translationValues(dx, 0, 0);
  }
}

// ── Public skeletons ─────────────────────────────────────────────────────────

/// A list of card placeholders — the default loading state for any
/// card/list screen (notices, homework, exams, fees, PTM, etc.).
class AppListSkeleton extends StatelessWidget {
  final int itemCount;
  final bool hasLeading;
  final EdgeInsetsGeometry padding;

  const AppListSkeleton({
    super.key,
    this.itemCount = 6,
    this.hasLeading = true,
    this.padding = const EdgeInsets.fromLTRB(16, 16, 16, 16),
  });

  @override
  Widget build(BuildContext context) {
    return _Shimmer(
      child: ListView.separated(
        padding: padding,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: itemCount,
        separatorBuilder: (_, __) => const SizedBox(height: 20),
        itemBuilder: (context, index) => Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (hasLeading) ...[
              const _Bone.circle(size: 44),
              const SizedBox(width: 14),
            ],
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _Bone(height: 15, width: double.infinity),
                  SizedBox(height: 10),
                  _Bone(height: 12, width: 160),
                  SizedBox(height: 8),
                  _Bone(height: 12, width: double.infinity),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A detail-page placeholder — a heading, a meta line, and several paragraph
/// lines. Use for notice/homework detail, profile, and similar single-record
/// screens.
class AppDetailSkeleton extends StatelessWidget {
  final EdgeInsetsGeometry padding;
  const AppDetailSkeleton({super.key, this.padding = const EdgeInsets.all(16)});

  @override
  Widget build(BuildContext context) {
    return _Shimmer(
      child: ListView(
        padding: padding,
        physics: const NeverScrollableScrollPhysics(),
        children: const [
          _Bone(height: 24, width: 240),
          SizedBox(height: 12),
          _Bone(height: 13, width: 140),
          SizedBox(height: 24),
          _Bone(height: 13, width: double.infinity),
          SizedBox(height: 10),
          _Bone(height: 13, width: double.infinity),
          SizedBox(height: 10),
          _Bone(height: 13, width: 280),
          SizedBox(height: 10),
          _Bone(height: 13, width: double.infinity),
          SizedBox(height: 10),
          _Bone(height: 13, width: 200),
        ],
      ),
    );
  }
}

/// Full dashboard placeholder — gradient-style hero header (profile row) plus
/// the categorized quick-actions grid. Matches the parent dashboard layout so
/// the home screen fades in instead of snapping from a blank spinner.
class AppDashboardSkeleton extends StatelessWidget {
  const AppDashboardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return _Shimmer(
      child: SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Hero header (profile row), rounded to meet the white sheet below.
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(20, 70, 20, 28),
              decoration: const BoxDecoration(
                color: _boneColor,
                borderRadius: BorderRadius.vertical(bottom: Radius.circular(32)),
              ),
              child: Row(
                children: const [
                  _Bone.circle(size: 44),
                  SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _Bone(height: 14, width: 140),
                        SizedBox(height: 8),
                        _Bone(height: 11, width: 90),
                      ],
                    ),
                  ),
                  SizedBox(width: 12),
                  _Bone.circle(size: 24),
                  SizedBox(width: 14),
                  _Bone.circle(size: 24),
                ],
              ),
            ),
            const SizedBox(height: 24),
            // Two categorized sections of quick-action tiles.
            for (var section = 0; section < 2; section++) ...[
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 20),
                child: _Bone(height: 14, width: 130),
              ),
              const SizedBox(height: 16),
              GridView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 4,
                  mainAxisSpacing: 18,
                  crossAxisSpacing: 18,
                  childAspectRatio: 0.8,
                ),
                itemCount: 8,
                itemBuilder: (context, index) => const Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _Bone(width: 56, height: 56, borderRadius: BorderRadius.all(Radius.circular(18))),
                    SizedBox(height: 8),
                    _Bone(width: 48, height: 9),
                  ],
                ),
              ),
              const SizedBox(height: 24),
            ],
          ],
        ),
      ),
    );
  }
}

/// A grid placeholder — for dashboard quick-actions and similar tile grids.
class AppGridSkeleton extends StatelessWidget {
  final int itemCount;
  final int crossAxisCount;
  const AppGridSkeleton({super.key, this.itemCount = 8, this.crossAxisCount = 4});

  @override
  Widget build(BuildContext context) {
    return _Shimmer(
      child: GridView.builder(
        padding: const EdgeInsets.all(16),
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: crossAxisCount,
          mainAxisSpacing: 16,
          crossAxisSpacing: 16,
          childAspectRatio: 0.85,
        ),
        itemCount: itemCount,
        itemBuilder: (context, index) => const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _Bone(width: 56, height: 56, borderRadius: BorderRadius.all(Radius.circular(16))),
            SizedBox(height: 10),
            _Bone(width: 50, height: 10),
          ],
        ),
      ),
    );
  }
}
