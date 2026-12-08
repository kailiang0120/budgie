import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../utils/app_constants.dart';
import 'package:budgie/app/routing/route_observers.dart';

/// Refined fintech floating action button with subtle depth and route-aware entrance.
class AnimatedFloatButton extends StatefulWidget {
  final VoidCallback onPressed;
  final Color? backgroundColor;
  final Widget child;
  final ShapeBorder? shape;
  final bool enableFeedback;
  final Duration duration;
  final Curve curve;
  final double? elevation;
  final bool reactToRouteChange;

  const AnimatedFloatButton({
    super.key,
    required this.onPressed,
    this.backgroundColor,
    required this.child,
    this.shape = const CircleBorder(),
    this.enableFeedback = true,
    this.duration = AppConstants.animationDurationMedium,
    this.curve = Curves.easeOutCubic,
    this.elevation,
    this.reactToRouteChange = true,
  });

  @override
  State<AnimatedFloatButton> createState() => _AnimatedFloatButtonState();
}

class _AnimatedFloatButtonState extends State<AnimatedFloatButton>
    with SingleTickerProviderStateMixin, RouteAware {
  final RouteObserver<PageRoute> _routeObserver = fabRouteObserver;

  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  late Animation<double> _opacityAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: widget.duration,
    );

    _scaleAnimation = Tween<double>(
      begin: 0.85,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: widget.curve,
    ));

    _opacityAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: widget.curve,
    ));

    _controller.forward();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (widget.reactToRouteChange) {
      final ModalRoute<dynamic>? route = ModalRoute.of(context);
      if (route is PageRoute) {
        _routeObserver.subscribe(this, route);
      }
    }
  }

  @override
  void dispose() {
    if (widget.reactToRouteChange) {
      _routeObserver.unsubscribe(this);
    }
    _controller.dispose();
    super.dispose();
  }

  @override
  void didPushNext() {
    if (widget.reactToRouteChange) {
      _controller.reverse();
    }
  }

  @override
  void didPopNext() {
    if (widget.reactToRouteChange) {
      _controller.forward();
    }
  }

  @override
  Widget build(BuildContext context) {
    final effectiveBg =
        widget.backgroundColor ?? Theme.of(context).colorScheme.primary;

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return FadeTransition(
          opacity: _opacityAnimation,
          child: Transform.scale(
            scale: _scaleAnimation.value,
            child: child,
          ),
        );
      },
      child: Container(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: effectiveBg.withValues(alpha: 0.28),
              blurRadius: 14.r,
              offset: Offset(0, 4.h),
            ),
          ],
        ),
        child: FloatingActionButton(
          onPressed: widget.onPressed,
          backgroundColor: effectiveBg,
          shape: widget.shape,
          enableFeedback: widget.enableFeedback,
          elevation: widget.elevation ?? 0,
          highlightElevation: 0,
          child: widget.child,
        ),
      ),
    );
  }
}
