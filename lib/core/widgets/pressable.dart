import 'package:flutter/material.dart';

/// Envuelve cualquier hijo para darle feedback táctil al presionar: una leve
/// reducción de escala (0.97). Hace que la UI se sienta "viva" y responsiva
/// (principio de Emil: los elementos presionables deben responder al toque).
///
/// El feedback es inmediato (~110ms ease-out). Expone semántica de botón y
/// respeta la preferencia de movimiento reducido del sistema.
class Pressable extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;

  /// Escala al presionar (0.95 a 0.98 recomendado).
  final double pressedScale;

  /// Etiqueta para lectores de pantalla.
  final String? semanticLabel;

  const Pressable({
    super.key,
    required this.child,
    this.onTap,
    this.pressedScale = 0.97,
    this.semanticLabel,
  });

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _pressed = false;

  bool get _enabled => widget.onTap != null;

  void _setPressed(bool value) {
    if (!_enabled) return;
    if (_pressed != value) setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.maybeOf(context)?.disableAnimations ?? false;

    return Semantics(
      button: true,
      enabled: _enabled,
      label: widget.semanticLabel,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => _setPressed(true),
        onTapUp: (_) => _setPressed(false),
        onTapCancel: () => _setPressed(false),
        onTap: widget.onTap,
        child: AnimatedScale(
          scale: _pressed ? widget.pressedScale : 1,
          duration: reduceMotion
              ? Duration.zero
              : const Duration(milliseconds: 110),
          curve: Curves.easeOut,
          child: widget.child,
        ),
      ),
    );
  }
}
