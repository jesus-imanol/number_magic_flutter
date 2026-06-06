import 'package:flutter/material.dart';

/// Animación de entrada sutil: aparece con fade + leve desplazamiento hacia
/// arriba (slide-up). Sirve para escalonar (stagger) la entrada de una columna.
///
/// Respeta la preferencia de movimiento reducido del sistema
/// (`MediaQuery.disableAnimations`): en ese caso muestra el contenido estático.
/// Curva ease-out y duración corta (craft: la entrada se siente responsiva,
/// no decorativa).
class FadeIn extends StatefulWidget {
  final Widget child;

  /// Retraso antes de iniciar (para escalonar varios elementos).
  final Duration delay;

  /// Duración de la animación de entrada.
  final Duration duration;

  /// Desplazamiento vertical inicial, como fracción de la altura del hijo.
  final double offsetY;

  const FadeIn({
    super.key,
    required this.child,
    this.delay = Duration.zero,
    this.duration = const Duration(milliseconds: 420),
    this.offsetY = 0.08,
  });

  @override
  State<FadeIn> createState() => _FadeInState();
}

class _FadeInState extends State<FadeIn> with SingleTickerProviderStateMixin {
  late final AnimationController _controller =
      AnimationController(vsync: this, duration: widget.duration);
  late final Animation<double> _opacity = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeOut,
  );
  late final Animation<Offset> _offset = Tween<Offset>(
    begin: Offset(0, widget.offsetY),
    end: Offset.zero,
  ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));

  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;

    final reduceMotion = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (reduceMotion) {
      _controller.value = 1; // sin movimiento: estado final directo
    } else if (widget.delay == Duration.zero) {
      _controller.forward();
    } else {
      Future.delayed(widget.delay, () {
        if (mounted) _controller.forward();
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _opacity,
      child: SlideTransition(position: _offset, child: widget.child),
    );
  }
}
