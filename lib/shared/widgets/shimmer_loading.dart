import 'package:flutter/material.dart';
import 'package:hamrokotha/core/constants/app_colors.dart';

/// Lightweight shimmer sweep, no external dependency.
/// Wrap any skeleton-shaped box (grey rounded container) with this
/// to get an animated loading placeholder.
class ShimmerLoading extends StatefulWidget {
  final Widget child;
  final bool isLoading;

  const ShimmerLoading({super.key, required this.child, this.isLoading = true});

  @override
  State<ShimmerLoading> createState() => _ShimmerLoadingState();
}

class _ShimmerLoadingState extends State<ShimmerLoading>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.isLoading) return widget.child;
    // Reduced motion: static skeleton, no sweep.
    if (MediaQuery.disableAnimationsOf(context)) {
      return ExcludeSemantics(child: widget.child);
    }
    // Isolate the per-frame shader repaint and pause offscreen tickers.
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          if (!TickerMode.of(context)) return child!;
          return ShaderMask(
            blendMode: BlendMode.srcATop,
            shaderCallback: (bounds) {
              final t = _controller.value;
              return LinearGradient(
                colors: const [
                  AppColors.shimmerBase,
                  AppColors.shimmerHighlight,
                  AppColors.shimmerBase,
                ],
                stops: const [0.35, 0.5, 0.65],
                begin: Alignment(-1 - t * 3, 0),
                end: Alignment(1 - t * 3 + 1, 0),
              ).createShader(bounds);
            },
            child: child,
          );
        },
        child: ExcludeSemantics(child: widget.child),
      ),
    );
  }
}

/// A plain rounded box in the shimmer base color — the "skeleton" shape.
class ShimmerBox extends StatelessWidget {
  final double? width;
  final double? height;
  final BorderRadius borderRadius;

  const ShimmerBox({
    super.key,
    this.width,
    this.height,
    this.borderRadius = const BorderRadius.all(Radius.circular(8)),
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: AppColors.shimmerBase,
        borderRadius: borderRadius,
      ),
    );
  }
}
