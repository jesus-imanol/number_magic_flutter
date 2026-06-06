import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/fade_in.dart';
import '../../../../core/widgets/primary_button.dart';
import '../viewmodels/game_viewmodel.dart';
import '../widgets/feedback_banner.dart';
import '../widgets/history_strip.dart';
import '../widgets/lives_bar.dart';
import '../widgets/number_display.dart';

/// Pantalla del juego "Adivina el Número".
///
/// Es puramente reactiva: observa el [GameViewModel] y se redibuja ante cada
/// cambio de estado. La vista no contiene reglas del juego; sólo recoge la
/// entrada, dispara acciones y deshabilita los controles cuando la partida
/// termina (victoria o sin vidas).
class GameView extends StatefulWidget {
  const GameView({super.key});

  @override
  State<GameView> createState() => _GameViewState();
}

class _GameViewState extends State<GameView> {
  final TextEditingController _controller = TextEditingController();
  final FocusNode _focusNode = FocusNode();

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _submit() {
    final vm = context.read<GameViewModel>();
    final applied = vm.submitGuess(_controller.text);
    if (applied) {
      _controller.clear();
      // Si la partida sigue, conservamos el foco para encadenar intentos.
      if (vm.state.isPlaying) {
        _focusNode.requestFocus();
      } else {
        _focusNode.unfocus();
      }
    }
  }

  void _restart() {
    context.read<GameViewModel>().newGame();
    _controller.clear();
    _focusNode.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    // watch: la vista se reconstruye ante cada notifyListeners() del ViewModel.
    final vm = context.watch<GameViewModel>();
    final state = vm.state;
    final isPlaying = state.isPlaying;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Adivina el Número'),
        actions: [
          IconButton(
            onPressed: _restart,
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Reiniciar partida',
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 12, 24, 32),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  FadeIn(
                    child: NumberDisplay(state: state),
                  ),
                  const SizedBox(height: 28),
                  FadeIn(
                    delay: const Duration(milliseconds: 60),
                    child: LivesBar(
                      livesRemaining: state.livesRemaining,
                      maxLives: state.maxLives,
                    ),
                  ),
                  const SizedBox(height: 24),
                  FadeIn(
                    delay: const Duration(milliseconds: 120),
                    child: FeedbackBanner(state: state),
                  ),
                  const SizedBox(height: 24),
                  FadeIn(
                    delay: const Duration(milliseconds: 180),
                    child: _GuessInput(
                      controller: _controller,
                      focusNode: _focusNode,
                      enabled: isPlaying,
                      errorText: vm.inputError,
                      onChanged: (_) => vm.clearInputError(),
                      onSubmit: _submit,
                    ),
                  ),
                  // Botón primario contextual: probar (jugando) o jugar de nuevo
                  // (terminada). Se separa del campo para que la acción de fin
                  // de partida sea inequívoca.
                  if (!isPlaying) ...[
                    const SizedBox(height: 14),
                    FadeIn(
                      child: PrimaryButton(
                        label: 'Jugar de nuevo',
                        icon: Icons.replay_rounded,
                        onPressed: _restart,
                      ),
                    ),
                  ],
                  const SizedBox(height: 28),
                  HistoryStrip(attempts: state.history),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Bloque de entrada: campo numérico + botón "Probar", con mensaje de error de
/// validación animado. Se deshabilita por completo cuando [enabled] es falso.
class _GuessInput extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode focusNode;
  final bool enabled;
  final String? errorText;
  final ValueChanged<String> onChanged;
  final VoidCallback onSubmit;

  const _GuessInput({
    required this.controller,
    required this.focusNode,
    required this.enabled,
    required this.errorText,
    required this.onChanged,
    required this.onSubmit,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: controller,
          focusNode: focusNode,
          enabled: enabled,
          keyboardType: TextInputType.number,
          textInputAction: TextInputAction.done,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(3),
          ],
          onChanged: onChanged,
          onSubmitted: enabled ? (_) => onSubmit() : null,
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: AppColors.ink,
          ),
          decoration: InputDecoration(
            prefixIcon: const Icon(Icons.tag_rounded),
            hintText: 'Tu número',
            counterText: '',
          ),
        ),
        // Error de validación: aparece/desaparece con una transición suave sin
        // empujar bruscamente el resto de la columna.
        AnimatedSize(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          alignment: Alignment.topCenter,
          child: (errorText != null && enabled)
              ? Padding(
                  padding: const EdgeInsets.only(top: 8, left: 4),
                  child: Row(
                    children: [
                      const Icon(Icons.error_outline_rounded,
                          size: 16, color: AppColors.error),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          errorText!,
                          style: const TextStyle(
                            color: AppColors.error,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                )
              : const SizedBox(width: double.infinity),
        ),
        const SizedBox(height: 14),
        PrimaryButton(
          label: 'Probar',
          icon: Icons.send_rounded,
          onPressed: enabled ? onSubmit : null,
        ),
      ],
    );
  }
}
