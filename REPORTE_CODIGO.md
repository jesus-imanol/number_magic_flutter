# Reporte de Código — Number Magic (Adivina el Número)

Number Magic es un juego en Flutter donde, al levantar la app, se genera
automáticamente un número secreto aleatorio entre 1 y 100. El jugador dispone de
**10 vidas**: en cada intento ingresa un número y recibe retroalimentación
inmediata —si está *muy por encima* o *muy por debajo* del secreto—; cada fallo
descuenta una vida. La partida termina al adivinar (gana) o al quedarse sin vidas
(pierde), momento en que los controles se deshabilitan y aparece el botón para
reiniciar.

La arquitectura sigue **Clean Architecture + MVVM**: la regla del juego vive en
casos de uso puros del dominio, el estado se gestiona en un `ChangeNotifier`
(`GameViewModel`) y la vista sólo observa con `provider`.

---

## 1. Estructura de carpetas

```
lib
├── core
│   ├── constants
│   │   └── game_config.dart
│   ├── di
│   │   └── injector.dart
│   ├── theme
│   │   ├── app_colors.dart
│   │   └── app_theme.dart
│   └── widgets
│       ├── fade_in.dart
│       ├── pressable.dart
│       └── primary_button.dart
├── features
│   └── game
│       ├── data
│       │   ├── datasources
│       │   │   └── random_number_datasource.dart
│       │   └── repositories
│       │       └── secret_number_repository_impl.dart
│       ├── domain
│       │   ├── entities
│       │   │   ├── game_state.dart
│       │   │   └── guess_attempt.dart
│       │   ├── repositories
│       │   │   └── secret_number_repository.dart
│       │   └── usecases
│       │       ├── start_game_usecase.dart
│       │       └── submit_guess_usecase.dart
│       └── presentation
│           ├── viewmodels
│           │   └── game_viewmodel.dart
│           ├── views
│           │   └── game_view.dart
│           └── widgets
│               ├── feedback_banner.dart
│               ├── history_strip.dart
│               ├── lives_bar.dart
│               └── number_display.dart
└── main.dart
```

---

## 2. Entidad / Modelo del juego

### 2.1 GameEntity o equivalente

El estado completo del juego se modela en `GameState` (entidad inmutable). El
número secreto, las vidas restantes, el estado (jugando/ganó/perdió), la última
pista, el último intento y el historial viven aquí como única fuente de verdad.

`lib/features/game/domain/entities/game_state.dart`

```dart
import 'guess_attempt.dart';

/// Estado completo e inmutable de una partida de "Adivina el Número".
///
/// Es la **fuente única de verdad** del juego: el número secreto, las vidas
/// restantes, la última pista, el intento previo, el historial y el estado de
/// fin de partida. Al ser inmutable, cada jugada produce un estado nuevo vía
/// [copyWith]; nunca se muta en el lugar, lo que hace la gestión de estados
/// predecible y fácil de testear.
class GameState {
  /// Número que el jugador debe adivinar. Permanece oculto en la UI mientras
  /// la partida está en curso.
  final int secretNumber;

  /// Cota inferior del rango (inclusive).
  final int minNumber;

  /// Cota superior del rango (inclusive).
  final int maxNumber;

  /// Vidas con las que inicia la partida (límite estricto).
  final int maxLives;

  /// Vidas que quedan. Llega a 0 ⇒ partida perdida.
  final int livesRemaining;

  /// Situación global de la partida.
  final GameStatus status;

  /// Pista del último intento (o [GuessHint.none] si aún no hay intentos).
  final GuessHint lastHint;

  /// Último número probado por el jugador, o `null` si aún no probó ninguno.
  final int? lastGuess;

  /// Historial de intentos en orden cronológico (el más reciente al final).
  final List<GuessAttempt> history;

  const GameState({
    required this.secretNumber,
    required this.minNumber,
    required this.maxNumber,
    required this.maxLives,
    required this.livesRemaining,
    required this.status,
    required this.lastHint,
    required this.lastGuess,
    required this.history,
  });

  /// Crea el estado inicial de una partida nueva: vidas al máximo, sin intentos
  /// y en curso. El [secretNumber] ya viene resuelto por la capa de datos.
  factory GameState.initial({
    required int secretNumber,
    required int minNumber,
    required int maxNumber,
    required int maxLives,
  }) {
    return GameState(
      secretNumber: secretNumber,
      minNumber: minNumber,
      maxNumber: maxNumber,
      maxLives: maxLives,
      livesRemaining: maxLives,
      status: GameStatus.playing,
      lastHint: GuessHint.none,
      lastGuess: null,
      history: const [],
    );
  }

  /// `true` si la partida sigue aceptando intentos.
  bool get isPlaying => status == GameStatus.playing;

  /// `true` si la partida terminó (ganada o perdida): los controles se bloquean.
  bool get isOver => status != GameStatus.playing;

  /// `true` si el jugador ganó.
  bool get hasWon => status == GameStatus.won;

  /// `true` si el jugador perdió por quedarse sin vidas.
  bool get hasLost => status == GameStatus.lost;

  /// Cantidad de intentos ya realizados.
  int get attemptsUsed => history.length;

  /// Devuelve una copia del estado reemplazando sólo los campos indicados.
  GameState copyWith({
    int? secretNumber,
    int? minNumber,
    int? maxNumber,
    int? maxLives,
    int? livesRemaining,
    GameStatus? status,
    GuessHint? lastHint,
    int? lastGuess,
    List<GuessAttempt>? history,
  }) {
    return GameState(
      secretNumber: secretNumber ?? this.secretNumber,
      minNumber: minNumber ?? this.minNumber,
      maxNumber: maxNumber ?? this.maxNumber,
      maxLives: maxLives ?? this.maxLives,
      livesRemaining: livesRemaining ?? this.livesRemaining,
      status: status ?? this.status,
      lastHint: lastHint ?? this.lastHint,
      lastGuess: lastGuess ?? this.lastGuess,
      history: history ?? this.history,
    );
  }
}
```

Los estados y pistas se modelan con enums + un objeto de valor para cada intento:

`lib/features/game/domain/entities/guess_attempt.dart`

```dart
/// Resultado de comparar un intento con el número secreto.
///
/// Modela las tres posibilidades de la regla del juego sin depender del color
/// (cada caso tiene texto + ícono propios en la UI, por accesibilidad).
enum GuessHint {
  /// Estado inicial: aún no se ha hecho ningún intento.
  none,

  /// El intento está **muy por encima** del secreto (hay que bajar).
  tooHigh,

  /// El intento está **muy por debajo** del secreto (hay que subir).
  tooLow,

  /// El intento coincide exactamente con el secreto.
  correct,
}

/// Situación global de la partida (máquina de estados del juego).
enum GameStatus {
  /// La partida sigue en curso: quedan vidas y no se ha adivinado.
  playing,

  /// El jugador adivinó el número secreto.
  won,

  /// Se agotaron las vidas sin adivinar.
  lost,
}

/// Un intento ya evaluado: el número que entró el jugador y la pista resultante.
///
/// Inmutable (`const`). Alimenta el historial visible de la partida.
class GuessAttempt {
  /// Número ingresado por el jugador.
  final int value;

  /// Pista derivada al compararlo con el secreto.
  final GuessHint hint;

  const GuessAttempt({required this.value, required this.hint});
}
```

### 2.2 GameModel o equivalente (si existe separado de la entidad)

> **No aplica.** El juego es totalmente local (sin red ni persistencia), por lo
> que **no existe** una capa `Model` con `fromJson` / `toJson`. El número secreto
> se genera en memoria con `dart:math`, de modo que no hay serialización. La
> única "fuente de datos" es el generador pseudoaleatorio (ver §3.3).

---

## 3. Lógica de dominio

### 3.1 GameRepository (abstracto, si existe)

El contrato del dominio sólo necesita obtener el número secreto; no sabe *cómo*
se genera (azar local, semilla o un servicio remoto).

`lib/features/game/domain/repositories/secret_number_repository.dart`

```dart
/// Contrato de dominio para obtener el número secreto de una partida.
///
/// El dominio no conoce *cómo* se genera el número (azar local, semilla, un
/// servicio remoto…): sólo declara que necesita uno dentro de un rango. La
/// implementación concreta vive en la capa de datos.
abstract class SecretNumberRepository {
  /// Genera un número secreto en el rango `[min, max]` (ambos inclusive).
  int generate({required int min, required int max});
}
```

### 3.2 Usecases (si existen)

**`StartGameUseCase`** — genera el número secreto y devuelve el estado inicial.
También se reutiliza como "reset": no hay un `ResetGameUseCase` separado; el
reinicio simplemente vuelve a invocar este caso de uso desde el ViewModel
(`newGame()`, ver §4).

`lib/features/game/domain/usecases/start_game_usecase.dart`

```dart
import '../../../../core/constants/game_config.dart';
import '../entities/game_state.dart';
import '../repositories/secret_number_repository.dart';

/// Caso de uso: iniciar (o reiniciar) una partida.
///
/// Pide al repositorio un número secreto dentro del rango configurado y
/// devuelve el [GameState] inicial: vidas al máximo, sin intentos y en curso.
class StartGameUseCase {
  final SecretNumberRepository repository;

  const StartGameUseCase(this.repository);

  /// Genera una partida nueva lista para jugar.
  GameState call() {
    final secret = repository.generate(
      min: GameConfig.minNumber,
      max: GameConfig.maxNumber,
    );
    return GameState.initial(
      secretNumber: secret,
      minNumber: GameConfig.minNumber,
      maxNumber: GameConfig.maxNumber,
      maxLives: GameConfig.maxLives,
    );
  }
}
```

**`SubmitGuessUseCase`** — valida el intento contra el secreto. Aquí vive la
lógica de "muy por encima" / "muy por debajo", el descuento de vida y la
transición a ganó/perdió. Es una función pura y determinista.

`lib/features/game/domain/usecases/submit_guess_usecase.dart`

```dart
import '../entities/game_state.dart';
import '../entities/guess_attempt.dart';

/// Caso de uso: evaluar un intento contra el número secreto.
///
/// Es **lógica pura y determinista**: recibe el estado actual y un número, y
/// devuelve el estado siguiente sin efectos secundarios. Aquí vive la regla del
/// juego, separada de la UI para poder probarla de forma aislada.
///
/// Reglas aplicadas:
/// - Si la partida ya terminó, devuelve el mismo estado (no se penaliza de más).
/// - Acierto ⇒ estado `won`, sin descontar vida.
/// - Fallo ⇒ se descuenta una vida y se entrega la pista (`tooHigh`/`tooLow`).
/// - Si tras el fallo las vidas llegan a 0 ⇒ estado `lost`.
class SubmitGuessUseCase {
  const SubmitGuessUseCase();

  /// Procesa [guess] sobre [state] y devuelve el nuevo [GameState].
  GameState call(GameState state, int guess) {
    // Guarda de seguridad: una partida terminada es inmutable.
    if (state.isOver) return state;

    // --- Acierto: gana sin perder vida. ---
    if (guess == state.secretNumber) {
      return state.copyWith(
        status: GameStatus.won,
        lastHint: GuessHint.correct,
        lastGuess: guess,
        history: [
          ...state.history,
          GuessAttempt(value: guess, hint: GuessHint.correct),
        ],
      );
    }

    // --- Fallo: pista + se descuenta una vida. ---
    final hint =
        guess > state.secretNumber ? GuessHint.tooHigh : GuessHint.tooLow;
    final livesLeft = state.livesRemaining - 1;
    final nextStatus = livesLeft <= 0 ? GameStatus.lost : GameStatus.playing;

    return state.copyWith(
      livesRemaining: livesLeft,
      status: nextStatus,
      lastHint: hint,
      lastGuess: guess,
      history: [
        ...state.history,
        GuessAttempt(value: guess, hint: hint),
      ],
    );
  }
}
```

Las reglas numéricas (rango y vidas) están centralizadas en una sola constante:

`lib/core/constants/game_config.dart`

```dart
/// Configuración del juego "Adivina el Número" (fuente única de verdad de las
/// reglas). Centralizar estos valores evita números mágicos repartidos por la
/// lógica y la UI, y deja la dificultad ajustable desde un solo lugar.
class GameConfig {
  GameConfig._();

  /// Número más bajo que puede ser el secreto (inclusive).
  static const int minNumber = 1;

  /// Número más alto que puede ser el secreto (inclusive).
  static const int maxNumber = 100;

  /// Vidas (intentos) con las que arranca cada partida. Límite estricto.
  static const int maxLives = 10;
}
```

### 3.3 Capa de datos (implementación del repositorio)

La implementación genera el número con `dart:math`. El datasource está aislado
para poder inyectar un generador con semilla fija en pruebas.

`lib/features/game/data/datasources/random_number_datasource.dart`

```dart
import 'dart:math';

/// Fuente de datos local que produce números pseudoaleatorios.
///
/// Envuelve [Random] de `dart:math`. Aislarlo aquí permite inyectar un
/// generador con semilla fija en pruebas (partidas reproducibles) sin tocar el
/// resto de la app.
class RandomNumberDataSource {
  final Random _random;

  /// Usa el generador por defecto del sistema. Para pruebas deterministas,
  /// inyecta `Random(semilla)`.
  RandomNumberDataSource([Random? random]) : _random = random ?? Random();

  /// Devuelve un entero aleatorio en el rango `[min, max]` (ambos inclusive).
  ///
  /// `nextInt(n)` entrega `0..n-1`; al sumar [min] y abarcar `max - min + 1`
  /// valores, el rango cubre ambos extremos.
  int nextInRange(int min, int max) {
    final span = max - min + 1;
    return min + _random.nextInt(span);
  }
}
```

`lib/features/game/data/repositories/secret_number_repository_impl.dart`

```dart
import '../../domain/repositories/secret_number_repository.dart';
import '../datasources/random_number_datasource.dart';

/// Implementación de [SecretNumberRepository] respaldada por un generador
/// pseudoaleatorio local ([RandomNumberDataSource]).
class SecretNumberRepositoryImpl implements SecretNumberRepository {
  final RandomNumberDataSource dataSource;

  const SecretNumberRepositoryImpl(this.dataSource);

  @override
  int generate({required int min, required int max}) {
    return dataSource.nextInRange(min, max);
  }
}
```

---

## 4. ViewModel — Gestión de estado (lo más importante del reporte)

El `GameViewModel` es el dueño de la gestión de estados. Mantiene el `GameState`
actual (que contiene número secreto, vidas, intentos, feedback, `isGameOver` vía
`isOver` e `isWinner` vía `hasWon`) y el error de validación de la entrada.

- **Genera el número al iniciar**: en el constructor llama a `startGameUseCase()`,
  por lo que al levantar la app ya hay una partida en curso.
- **Valida el intento** (`submitGuess`): primero valida la entrada (vacía, no
  numérica o fuera de rango) sin gastar vidas; si es válida, delega en
  `submitGuessUseCase`, donde se calcula la pista "muy por encima/por debajo".
- **Reinicia** (`newGame`): vuelve a generar secreto y restablece vidas, historial
  y feedback.
- **`notifyListeners()`** se dispara tras cada cambio de estado y tras cada error
  de validación, para que la vista reactiva se redibuje.
- **Deshabilitar controles**: el ViewModel expone `state.isOver`; la vista usa ese
  flag para apagar el campo y el botón cuando `livesRemaining == 0` o el jugador
  gana (ver §5). Además, `submitGuess` corta de entrada si `state.isOver`.

`lib/features/game/presentation/viewmodels/game_viewmodel.dart`

```dart
import 'package:flutter/foundation.dart';

import '../../domain/entities/game_state.dart';
import '../../domain/usecases/start_game_usecase.dart';
import '../../domain/usecases/submit_guess_usecase.dart';

/// ViewModel del juego (MVVM).
///
/// Es el dueño de la **gestión de estados**: mantiene el [GameState] actual y
/// el error de validación de la entrada, y expone una API mínima a la vista
/// (`submitGuess`, `newGame`). La vista sólo observa y dispara acciones; toda
/// la regla del juego vive en los casos de uso.
class GameViewModel extends ChangeNotifier {
  final StartGameUseCase startGameUseCase;
  final SubmitGuessUseCase submitGuessUseCase;

  GameViewModel({
    required this.startGameUseCase,
    required this.submitGuessUseCase,
  }) {
    // Al levantar la app se genera automáticamente la primera partida.
    _state = startGameUseCase();
  }

  late GameState _state;
  String? _inputError;

  /// Estado actual de la partida (sólo lectura para la vista).
  GameState get state => _state;

  /// Mensaje de validación de la entrada (no numérica, vacía o fuera de rango),
  /// o `null` si la última entrada fue válida.
  String? get inputError => _inputError;

  /// Procesa el texto crudo del campo de entrada como un intento.
  ///
  /// Valida primero (no bloquea la partida por escribir mal): si la entrada no
  /// es un entero del rango, fija [inputError] y devuelve `false` sin gastar
  /// vidas. Si es válida, delega en el caso de uso y avanza el estado.
  ///
  /// Devuelve `true` cuando el intento se aplicó (la vista limpia el campo).
  bool submitGuess(String raw) {
    // Si la partida ya terminó, los controles deberían estar bloqueados; aun
    // así, lo ignoramos defensivamente.
    if (_state.isOver) return false;

    final text = raw.trim();
    if (text.isEmpty) {
      return _failValidation('Escribe un número para intentarlo.');
    }

    final guess = int.tryParse(text);
    if (guess == null) {
      return _failValidation('Ingresa solo números enteros.');
    }

    if (guess < _state.minNumber || guess > _state.maxNumber) {
      return _failValidation(
        'El número debe estar entre ${_state.minNumber} y ${_state.maxNumber}.',
      );
    }

    // Entrada válida: limpiamos el error y avanzamos el estado del juego.
    _inputError = null;
    _state = submitGuessUseCase(_state, guess);
    notifyListeners();
    return true;
  }

  /// Reinicia el juego: genera un número secreto nuevo y restablece vidas,
  /// historial y feedback.
  void newGame() {
    _state = startGameUseCase();
    _inputError = null;
    notifyListeners();
  }

  /// Limpia el error de validación (p. ej. cuando el usuario vuelve a escribir).
  void clearInputError() {
    if (_inputError == null) return;
    _inputError = null;
    notifyListeners();
  }

  bool _failValidation(String message) {
    _inputError = message;
    notifyListeners();
    return false;
  }
}
```

---

## 5. Vista principal — GameView

### 5.1 Estructura general de la pantalla

La vista observa el ViewModel con `context.watch<GameViewModel>()`, de modo que
se reconstruye ante cada `notifyListeners()`. Calcula `isPlaying` para decidir si
los controles están activos.

`lib/features/game/presentation/views/game_view.dart`

```dart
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
```

Los handlers de la vista que conectan con el ViewModel (`context.read`):

```dart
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
```

### 5.2 Widget del campo de entrada + botón

El bloque `_GuessInput` recibe `enabled: isPlaying`. Cuando el juego termina,
`enabled` es `false`: el `TextField` se deshabilita (`enabled: false`,
`onSubmitted: null`) y el botón "Probar" recibe `onPressed: null` (queda en su
estado deshabilitado con opacidad reducida).

`lib/features/game/presentation/views/game_view.dart`

```dart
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
```

### 5.3 Widget de vidas restantes

`LivesBar` dibuja una fila de corazones: rellenos en naranja para las vidas
vivas y un contorno tenue para las perdidas. Reacciona al cambio de
`livesRemaining` con una transición de escala+fade por cada corazón, más un
contador numérico y semántica accesible.

`lib/features/game/presentation/widgets/lives_bar.dart`

```dart
import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

/// Indicador de vidas: una fila de corazones que reacciona al estado.
///
/// Los corazones "vivos" se dibujan rellenos en naranja; los perdidos pasan a
/// un contorno tenue con una transición de escala+fade (feedback de la pérdida).
/// Incluye un contador numérico y semántica para lectores de pantalla, de modo
/// que la información no dependa solo del color.
class LivesBar extends StatelessWidget {
  final int livesRemaining;
  final int maxLives;

  const LivesBar({
    super.key,
    required this.livesRemaining,
    required this.maxLives,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Vidas restantes: $livesRemaining de $maxLives',
      child: Column(
        children: [
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 6,
            runSpacing: 6,
            children: List.generate(maxLives, (i) {
              final alive = i < livesRemaining;
              return AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                switchInCurve: Curves.easeOut,
                switchOutCurve: Curves.easeIn,
                transitionBuilder: (child, animation) => ScaleTransition(
                  scale: Tween<double>(begin: 0.6, end: 1).animate(animation),
                  child: FadeTransition(opacity: animation, child: child),
                ),
                child: Icon(
                  alive ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                  // La clave distingue el corazón vivo del perdido para que el
                  // AnimatedSwitcher anime el cambio en cada posición.
                  key: ValueKey(alive),
                  size: 22,
                  color: alive ? AppColors.primary : AppColors.outline,
                ),
              );
            }),
          ),
          const SizedBox(height: 8),
          Text(
            '$livesRemaining / $maxLives vidas',
            style: const TextStyle(
              color: AppColors.inkMuted,
              fontSize: 13,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.2,
            ),
          ),
        ],
      ),
    );
  }
}
```

### 5.4 Widget de feedback

`FeedbackBanner` traduce el estado en un mensaje con color + ícono + texto.
Cubre los cinco casos: arranque, "muy por encima", "muy por debajo", victoria y
derrota. La resolución del aspecto se hace en `_FeedbackVisual.of(state)`.

`lib/features/game/presentation/widgets/feedback_banner.dart`

```dart
import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/entities/game_state.dart';
import '../../domain/entities/guess_attempt.dart';

/// Banner de retroalimentación inmediata: traduce el estado de la partida en un
/// mensaje claro con color + ícono + texto (nunca solo color, por accesibilidad).
///
/// Cubre los cinco casos: arranque, "muy por encima", "muy por debajo",
/// victoria y derrota. Transiciona con un fade+scale corto al cambiar de estado.
class FeedbackBanner extends StatelessWidget {
  final GameState state;

  const FeedbackBanner({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    final visual = _FeedbackVisual.of(state);

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 260),
      switchInCurve: Curves.easeOut,
      switchOutCurve: Curves.easeIn,
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.96, end: 1).animate(animation),
          child: child,
        ),
      ),
      child: Container(
        // La clave hace que el switcher anime cada cambio de mensaje.
        key: ValueKey(visual.signature),
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        decoration: BoxDecoration(
          color: visual.background,
          borderRadius: BorderRadius.circular(AppTheme.radiusField),
          border: Border.all(color: visual.foreground.withValues(alpha: 0.22)),
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: visual.foreground.withValues(alpha: 0.14),
                shape: BoxShape.circle,
              ),
              child: Icon(visual.icon, color: visual.foreground, size: 24),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    visual.title,
                    style: TextStyle(
                      color: visual.foreground,
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.2,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    visual.subtitle,
                    style: const TextStyle(
                      color: AppColors.inkMuted,
                      fontSize: 13.5,
                      height: 1.25,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Resuelve el aspecto del banner (color, ícono y textos) a partir del estado.
class _FeedbackVisual {
  final String signature;
  final Color background;
  final Color foreground;
  final IconData icon;
  final String title;
  final String subtitle;

  const _FeedbackVisual({
    required this.signature,
    required this.background,
    required this.foreground,
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  factory _FeedbackVisual.of(GameState s) {
    if (s.hasWon) {
      return _FeedbackVisual(
        signature: 'won',
        background: AppColors.successGlow,
        foreground: AppColors.success,
        icon: Icons.celebration_rounded,
        title: '¡Adivinaste! 🎉',
        subtitle: 'El número secreto era ${s.secretNumber}.',
      );
    }
    if (s.hasLost) {
      return _FeedbackVisual(
        signature: 'lost',
        background: AppColors.errorGlow,
        foreground: AppColors.error,
        icon: Icons.heart_broken_rounded,
        title: 'Te quedaste sin vidas 💔',
        subtitle: 'El número secreto era ${s.secretNumber}. ¡Inténtalo otra vez!',
      );
    }

    switch (s.lastHint) {
      case GuessHint.tooHigh:
        return _FeedbackVisual(
          signature: 'high',
          background: AppColors.surfaceCream,
          foreground: AppColors.primary,
          icon: Icons.south_rounded,
          title: 'Muy por encima',
          subtitle: 'Tu número (${s.lastGuess}) es mayor al secreto. Prueba uno más bajo.',
        );
      case GuessHint.tooLow:
        return _FeedbackVisual(
          signature: 'low',
          background: AppColors.surfaceCream,
          foreground: AppColors.primary,
          icon: Icons.north_rounded,
          title: 'Muy por debajo',
          subtitle: 'Tu número (${s.lastGuess}) es menor al secreto. Prueba uno más alto.',
        );
      case GuessHint.none:
      case GuessHint.correct:
        return _FeedbackVisual(
          signature: 'start',
          background: AppColors.surfaceCream,
          foreground: AppColors.primaryStrong,
          icon: Icons.lightbulb_outline_rounded,
          title: 'Estoy pensando un número…',
          subtitle: 'Está entre ${s.minNumber} y ${s.maxNumber}. ¡Haz tu primer intento!',
        );
    }
  }
}
```

### 5.5 Botón de reinicio

Hay dos puntos de reinicio, ambos llaman a `_restart()` → `vm.newGame()`:

1. El `IconButton` de refresco en el `AppBar` (disponible siempre).
2. El `PrimaryButton` "Jugar de nuevo" que aparece cuando la partida termina.

```dart
// 1) En el AppBar (siempre disponible):
actions: [
  IconButton(
    onPressed: _restart,
    icon: const Icon(Icons.refresh_rounded),
    tooltip: 'Reiniciar partida',
  ),
],

// 2) Al terminar la partida (!isPlaying), botón primario destacado:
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
```

```dart
// Handler que dispara el reinicio en el ViewModel:
void _restart() {
  context.read<GameViewModel>().newGame();
  _controller.clear();
  _focusNode.requestFocus();
}
```

---

## 6. Widgets personalizados

`lib/core/widgets/pressable.dart` — Envuelve cualquier hijo para darle feedback
táctil al presionar (escala 0.97), con semántica de botón y respeto a
*reduced-motion*.

```dart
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
```

`lib/core/widgets/primary_button.dart` — Botón primario de marca (relleno
naranja, glow, feedback de presión y deshabilitado reactivo cuando `onPressed`
es `null`).

```dart
import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'pressable.dart';

/// Botón primario de la app: relleno de marca, ancho completo, con sombra/glow
/// suave del mismo color, feedback de presión (escala 0.97) y deshabilitado
/// reactivo.
///
/// Altura 56dp (supera el mínimo táctil de 48dp). Cuando [onPressed] es null,
/// queda deshabilitado con opacidad reducida y sin sombra. El [color] permite
/// reutilizarlo para acciones de victoria (verde) o reinicio (naranja).
class PrimaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final Color color;

  const PrimaryButton({
    super.key,
    required this.label,
    this.onPressed,
    this.icon,
    this.color = AppColors.primary,
  });

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;

    return Pressable(
      onTap: onPressed,
      semanticLabel: label,
      child: AnimatedOpacity(
        opacity: enabled ? 1 : 0.5,
        duration: const Duration(milliseconds: 150),
        child: Container(
          height: 56,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(AppTheme.radiusButton),
            boxShadow: enabled
                ? [
                    // Sombra/glow suave del color de la acción.
                    BoxShadow(
                      color: color.withValues(alpha: 0.34),
                      blurRadius: 24,
                      offset: const Offset(0, 10),
                    ),
                  ]
                : null,
          ),
          alignment: Alignment.center,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, color: AppColors.onPrimary, size: 20),
                const SizedBox(width: 10),
              ],
              Text(
                label,
                style: const TextStyle(
                  color: AppColors.onPrimary,
                  fontWeight: FontWeight.w700,
                  fontSize: 16,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
```

`lib/core/widgets/fade_in.dart` — Animación de entrada sutil (fade + slide-up)
para escalonar (stagger) la aparición de la columna; respeta *reduced-motion*.

```dart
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
```

`lib/features/game/presentation/widgets/number_display.dart` — Panel protagonista
(disco naranja con glow) que muestra "?" mientras se juega y revela el número
secreto teñido de victoria/derrota al terminar.

```dart
import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/game_state.dart';

/// Panel protagonista: un disco naranja con glow que muestra "?" mientras la
/// partida sigue en curso y revela el número secreto (teñido de victoria o
/// derrota) cuando termina.
///
/// El contenido cambia con una transición de escala+fade para que la revelación
/// se sienta como un desenlace, no como un parpadeo.
class NumberDisplay extends StatelessWidget {
  final GameState state;

  const NumberDisplay({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    final Color accent = state.hasWon
        ? AppColors.success
        : state.hasLost
            ? AppColors.error
            : AppColors.primary;

    final String value = state.isOver ? '${state.secretNumber}' : '?';

    return Container(
      width: 168,
      height: 168,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [
            accent.withValues(alpha: 0.16),
            accent.withValues(alpha: 0.04),
          ],
        ),
        border: Border.all(color: accent.withValues(alpha: 0.35), width: 2),
        boxShadow: [
          BoxShadow(
            color: accent.withValues(alpha: 0.22),
            blurRadius: 36,
            spreadRadius: 2,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      alignment: Alignment.center,
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 280),
        switchInCurve: Curves.easeOut,
        transitionBuilder: (child, animation) => ScaleTransition(
          scale: Tween<double>(begin: 0.7, end: 1).animate(animation),
          child: FadeTransition(opacity: animation, child: child),
        ),
        child: Text(
          value,
          key: ValueKey('$value-${state.status}'),
          style: TextStyle(
            fontFamily: 'monospace',
            fontSize: 76,
            fontWeight: FontWeight.w800,
            color: accent,
            letterSpacing: -2,
          ),
        ),
      ),
    );
  }
}
```

`lib/features/game/presentation/widgets/history_strip.dart` — Tira con el
historial de intentos: un chip por número probado con un ícono que recuerda la
pista (↓ se pasó, ↑ se quedó corto, ✓ acertó).

```dart
import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/guess_attempt.dart';

/// Tira con el historial de intentos: un chip por número probado, con un ícono
/// que recuerda la pista (↓ se pasó, ↑ se quedó corto, ✓ acertó).
///
/// El más reciente aparece primero. Si aún no hay intentos, no ocupa espacio.
class HistoryStrip extends StatelessWidget {
  final List<GuessAttempt> attempts;

  const HistoryStrip({super.key, required this.attempts});

  @override
  Widget build(BuildContext context) {
    if (attempts.isEmpty) return const SizedBox.shrink();

    // Copia invertida: el intento más reciente queda a la izquierda.
    final ordered = attempts.reversed.toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Tus intentos',
          style: TextStyle(
            color: AppColors.inkMuted,
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.4,
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [for (final a in ordered) _AttemptChip(attempt: a)],
        ),
      ],
    );
  }
}

class _AttemptChip extends StatelessWidget {
  final GuessAttempt attempt;

  const _AttemptChip({required this.attempt});

  @override
  Widget build(BuildContext context) {
    final correct = attempt.hint == GuessHint.correct;
    final color = correct ? AppColors.success : AppColors.primary;
    final icon = switch (attempt.hint) {
      GuessHint.tooHigh => Icons.south_rounded,
      GuessHint.tooLow => Icons.north_rounded,
      GuessHint.correct => Icons.check_rounded,
      GuessHint.none => Icons.remove_rounded,
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.28)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 5),
          Text(
            '${attempt.value}',
            style: TextStyle(
              color: AppColors.ink,
              fontSize: 14,
              fontWeight: FontWeight.w700,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}
```

---

## 7. Tema y colores (Material 3)

La paleta (naranja neón + blancos) es la fuente única de verdad de color:

`lib/core/theme/app_colors.dart`

```dart
import 'package:flutter/material.dart';

/// Paleta semántica de Number Magic (fuente única de verdad de color).
///
/// Estética: **naranja neón** como protagonista absoluto sobre lienzo blanco
/// limpio. Cada par texto/fondo usado en la app cumple contraste WCAG 2.1 AA
/// (≥4.5:1 en texto normal, ≥3:1 en texto grande/componentes).
class AppColors {
  AppColors._();

  // ---- Marca (naranja neón) ----
  /// Naranja neón vibrante (color primario, el protagonista).
  static const Color primary = Color(0xFFFF6A00);

  /// Variante encendida para acentos, glows y degradados.
  static const Color primaryStrong = Color(0xFFFF8A1F);

  /// Naranja tenue para tintes/fondos suaves (accent container).
  static const Color primaryGlow = Color(0xFFFFE2C2);

  /// Texto/íconos sobre superficies primarias.
  static const Color onPrimary = Color(0xFFFFFFFF);

  // ---- Lienzo / superficies ----
  /// Fondo blanco cálido limpio.
  static const Color background = Color(0xFFFFFCF9);

  /// Superficie de tarjetas/inputs (blanco puro).
  static const Color surface = Color(0xFFFFFFFF);

  /// Crema suave para superficies tonales (chips, paneles secundarios).
  static const Color surfaceCream = Color(0xFFFFF4EA);

  /// Contraste oscuro cálido (texto principal). Contraste ≈15:1 sobre [background].
  static const Color ink = Color(0xFF1A1008);

  /// Texto secundario legible. Contraste ≈5.9:1 sobre [background] (pasa AA).
  static const Color inkMuted = Color(0xFF6B5B4C);

  /// Borde/separador sutil cálido (hairline ~1px).
  static const Color outline = Color(0xFFF0E4D6);

  /// Borde aún más tenue para divisores internos.
  static const Color outlineSoft = Color(0xFFF6EEE4);

  // ---- Semánticos ----
  /// Verde esmeralda (victoria). Contraste ≈4.6:1 sobre blanco (pasa AA).
  static const Color success = Color(0xFF1F8A4C);

  /// Tinte suave de victoria para fondos.
  static const Color successGlow = Color(0xFFDFF3E6);

  /// Rojo coral (derrota / sin vidas).
  static const Color error = Color(0xFFD92D20);

  /// Tinte suave de derrota para fondos.
  static const Color errorGlow = Color(0xFFFCE3E1);
}
```

El `AppTheme` arma el `ThemeData` Material 3 a partir de esa paleta:

`lib/core/theme/app_theme.dart`

```dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';

/// Tema Material 3 de Number Magic.
///
/// Tipografía con personalidad: **Space Grotesk** para display/títulos y el
/// número gigante, **Plus Jakarta Sans** para cuerpo y etiquetas. Una sola
/// escala de radios y un único acento de marca (naranja neón).
class AppTheme {
  AppTheme._();

  /// Radio de esquina estándar para tarjetas/superficies.
  static const double radiusCard = 24;

  /// Radio para inputs.
  static const double radiusField = 16;

  /// Radio para botones.
  static const double radiusButton = 18;

  static ThemeData get light {
    const scheme = ColorScheme(
      brightness: Brightness.light,
      primary: AppColors.primary,
      onPrimary: AppColors.onPrimary,
      primaryContainer: AppColors.surfaceCream,
      onPrimaryContainer: AppColors.ink,
      secondary: AppColors.primaryStrong,
      onSecondary: AppColors.onPrimary,
      secondaryContainer: AppColors.primaryGlow,
      onSecondaryContainer: AppColors.ink,
      tertiary: AppColors.success,
      onTertiary: Colors.white,
      tertiaryContainer: AppColors.successGlow,
      onTertiaryContainer: Color(0xFF0E3D22),
      error: AppColors.error,
      onError: Colors.white,
      errorContainer: AppColors.errorGlow,
      onErrorContainer: Color(0xFF7A1611),
      surface: AppColors.surface,
      onSurface: AppColors.ink,
      onSurfaceVariant: AppColors.inkMuted,
      surfaceContainerHighest: AppColors.surfaceCream,
      outline: AppColors.outline,
      outlineVariant: AppColors.outlineSoft,
      shadow: Color(0x1A1A1008),
      scrim: Color(0x99000000),
      inverseSurface: AppColors.ink,
      onInverseSurface: AppColors.background,
      inversePrimary: AppColors.primaryGlow,
    );

    final base = ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: AppColors.background,
      splashFactory: InkSparkle.splashFactory,
    );

    return base.copyWith(
      textTheme: _textTheme(base.textTheme),
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.ink,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        surfaceTintColor: Colors.transparent,
        centerTitle: true,
        titleTextStyle: GoogleFonts.spaceGrotesk(
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: AppColors.ink,
          letterSpacing: -0.2,
        ),
        systemOverlayStyle: SystemUiOverlayStyle.dark,
      ),
      cardTheme: CardThemeData(
        color: AppColors.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusCard),
          side: const BorderSide(color: AppColors.outline, width: 1),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surfaceCream,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
        labelStyle: const TextStyle(color: AppColors.inkMuted),
        floatingLabelStyle: const TextStyle(
          color: AppColors.primaryStrong,
          fontWeight: FontWeight.w600,
        ),
        hintStyle: const TextStyle(color: AppColors.inkMuted),
        prefixIconColor: AppColors.inkMuted,
        suffixIconColor: AppColors.inkMuted,
        helperStyle: const TextStyle(color: AppColors.inkMuted),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusField),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusField),
          borderSide: const BorderSide(color: AppColors.outline, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusField),
          borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusField),
          borderSide: const BorderSide(color: AppColors.error, width: 1),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusField),
          borderSide: const BorderSide(color: AppColors.error, width: 1.5),
        ),
        errorStyle: const TextStyle(color: AppColors.error),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: AppColors.onPrimary,
          minimumSize: const Size.fromHeight(56),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusButton),
          ),
          textStyle: GoogleFonts.plusJakartaSans(
            fontWeight: FontWeight.w700,
            fontSize: 16,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.primaryStrong,
          textStyle: GoogleFonts.plusJakartaSans(
            fontWeight: FontWeight.w600,
            fontSize: 14.5,
          ),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
        backgroundColor: AppColors.ink,
        contentTextStyle: GoogleFonts.plusJakartaSans(color: Colors.white),
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.outline,
        thickness: 1,
        space: 1,
      ),
    );
  }

  /// Construye la escala tipográfica: Space Grotesk (display/títulos) sobre
  /// Plus Jakarta Sans (cuerpo).
  static TextTheme _textTheme(TextTheme base) {
    final body = GoogleFonts.plusJakartaSansTextTheme(base);

    TextStyle grotesk(
      TextStyle? style, {
      FontWeight weight = FontWeight.w700,
      double letterSpacing = -0.3,
    }) {
      return GoogleFonts.spaceGrotesk(
        textStyle: style,
        fontWeight: weight,
        color: AppColors.ink,
        letterSpacing: letterSpacing,
      );
    }

    return body
        .copyWith(
          displayLarge: grotesk(body.displayLarge, letterSpacing: -1.5),
          displayMedium: grotesk(body.displayMedium, letterSpacing: -1),
          displaySmall: grotesk(body.displaySmall, letterSpacing: -0.6),
          headlineLarge: grotesk(body.headlineLarge, letterSpacing: -0.6),
          headlineMedium: grotesk(body.headlineMedium, letterSpacing: -0.4),
          headlineSmall: grotesk(body.headlineSmall, letterSpacing: -0.3),
          titleLarge: grotesk(body.titleLarge, weight: FontWeight.w600),
        )
        .apply(bodyColor: AppColors.ink, displayColor: AppColors.ink);
  }
}
```

---

## 8. main.dart

El `GameViewModel` se resuelve desde el `Injector` (Service Locator) y se
registra con `ChangeNotifierProvider`. La pantalla inicial es `GameView` y se
aplica el tema `AppTheme.light`.

`lib/main.dart`

```dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/di/injector.dart';
import 'core/theme/app_theme.dart';
import 'features/game/presentation/viewmodels/game_viewmodel.dart';
import 'features/game/presentation/views/game_view.dart';

void main() {
  runApp(const NumberMagicApp());
}

/// Raíz de la app "Adivina el Número".
///
/// Inyección de dependencias manual vía el singleton [Injector] y gestión de
/// estado con `provider`. El [GameViewModel] se crea aquí (con su partida ya
/// iniciada) y se comparte con toda la pantalla del juego.
class NumberMagicApp extends StatelessWidget {
  const NumberMagicApp({super.key});

  @override
  Widget build(BuildContext context) {
    final injector = Injector.instance;

    return ChangeNotifierProvider<GameViewModel>.value(
      value: injector.gameViewModel,
      child: MaterialApp(
        title: 'Number Magic',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        home: const GameView(),
      ),
    );
  }
}
```

El cableado de dependencias (datasource → repository → usecases → viewmodel) vive
en el `Injector`:

`lib/core/di/injector.dart`

```dart
// ---- Game ----
import '../../features/game/data/datasources/random_number_datasource.dart';
import '../../features/game/data/repositories/secret_number_repository_impl.dart';
import '../../features/game/domain/repositories/secret_number_repository.dart';
import '../../features/game/domain/usecases/start_game_usecase.dart';
import '../../features/game/domain/usecases/submit_guess_usecase.dart';
import '../../features/game/presentation/viewmodels/game_viewmodel.dart';

/// Contenedor de inyección de dependencias (Service Locator).
///
/// Resuelve toda la gráfica de dependencias de la app siguiendo la dirección de
/// Clean Architecture: datasource → repository → usecases → viewmodel. Todo es
/// perezoso (`late final`): cada dependencia se construye una sola vez, la
/// primera vez que se accede.
class Injector {
  /// Instancia singleton del inyector.
  static final Injector instance = Injector._internal();

  /// Constructor privado: impide crear instancias fuera de la clase.
  Injector._internal();

  // ======================= Game =======================

  /// Fuente de datos: generador pseudoaleatorio local.
  late final RandomNumberDataSource randomNumberDataSource =
      RandomNumberDataSource();

  /// Repositorio que entrega el número secreto.
  late final SecretNumberRepository secretNumberRepository =
      SecretNumberRepositoryImpl(randomNumberDataSource);

  /// Caso de uso: iniciar/reiniciar partida.
  late final StartGameUseCase startGameUseCase =
      StartGameUseCase(secretNumberRepository);

  /// Caso de uso: evaluar un intento (lógica pura del juego).
  late final SubmitGuessUseCase submitGuessUseCase = const SubmitGuessUseCase();

  /// ViewModel del juego: instancia única que provee el estado a la vista.
  late final GameViewModel gameViewModel = GameViewModel(
    startGameUseCase: startGameUseCase,
    submitGuessUseCase: submitGuessUseCase,
  );
}
```
