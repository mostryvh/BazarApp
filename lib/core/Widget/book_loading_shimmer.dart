import 'package:flutter/material.dart';

class BookLoadingShimmer extends StatefulWidget {
  final double height;
  final bool grid;
  final bool offer;

  const BookLoadingShimmer({
    super.key,
    required this.height,
    this.grid = false,
    this.offer = false,
  });

  @override
  State<BookLoadingShimmer> createState() => _BookLoadingShimmerState();
}

class _BookLoadingShimmerState extends State<BookLoadingShimmer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Widget _block({
    required Color color,
    double? height,
    double? width,
    double radius = 8,
  }) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }

  Widget _gridCard(Color base) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: base,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          _block(color: base, width: 48, height: 48, radius: 8),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _block(color: base, height: 12, width: 130),
                const SizedBox(height: 8),
                _block(color: base, height: 9, width: 86),
                const SizedBox(height: 8),
                _block(color: base, height: 9, width: 58),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _bookCard(Color base, double height) {
    return SizedBox(
      width: 120,
      height: height,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: _block(color: base, width: 120, radius: 8)),
          const SizedBox(height: 8),
          _block(color: base, height: 12, width: 104),
          const SizedBox(height: 7),
          _block(color: base, height: 10, width: 72),
        ],
      ),
    );
  }

  Widget _offerCard(Color base, double width) {
    return Container(
      width: width,
      height: widget.height,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: base,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _block(color: base, height: 16, width: 130),
                const SizedBox(height: 12),
                _block(color: base, height: 11, width: 82),
                const SizedBox(height: 14),
                _block(color: base, height: 32, width: 112, radius: 18),
              ],
            ),
          ),
          const SizedBox(width: 12),
          _block(color: base, width: 76, height: 108, radius: 10),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final darkMode = Theme.of(context).brightness == Brightness.dark;
    final base = darkMode
        ? colors.surfaceContainerHighest
        : const Color(0xFFEDEAF3);
    final highlight = darkMode
        ? const Color(0xFF45404F)
        : const Color(0xFFFCFBFE);

    return ShaderMask(
      blendMode: BlendMode.srcATop,
      shaderCallback: (bounds) {
        final shift = -1.5 + (_controller.value * 3);
        return LinearGradient(
          begin: Alignment(shift, 0),
          end: Alignment(shift + 1, 0),
          colors: [base, highlight, base],
          stops: const [0.25, 0.5, 0.75],
        ).createShader(bounds);
      },
      child: widget.grid
          ? LayoutBuilder(
              builder: (context, constraints) {
                final columns = constraints.maxWidth >= 1050
                    ? 4
                    : constraints.maxWidth >= 700
                    ? 3
                    : constraints.maxWidth >= 480
                    ? 2
                    : 1;
                return GridView.builder(
                  padding: const EdgeInsets.only(bottom: 24),
                  itemCount: 8,
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: columns,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    mainAxisExtent: 96,
                  ),
                  itemBuilder: (context, index) => _gridCard(base),
                );
              },
            )
          : SizedBox(
              height: widget.height,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  if (widget.offer) {
                    return _offerCard(base, constraints.maxWidth);
                  }
                  return ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: 4,
                    separatorBuilder: (_, _) => const SizedBox(width: 12),
                    itemBuilder: (context, index) =>
                        _bookCard(base, constraints.maxHeight),
                  );
                },
              ),
            ),
    );
  }
}
