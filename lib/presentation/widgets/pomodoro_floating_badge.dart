import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../config/app_config.dart';
import '../providers/app_providers.dart';
import '../pages/timer_page.dart';

class PomodoroFloatingBadge extends ConsumerStatefulWidget {
  const PomodoroFloatingBadge({Key? key}) : super(key: key);

  @override
  ConsumerState<PomodoroFloatingBadge> createState() =>
      _PomodoroFloatingBadgeState();
}

class _PomodoroFloatingBadgeState
    extends ConsumerState<PomodoroFloatingBadge>
    with TickerProviderStateMixin {
  late AnimationController _pulseController;
  late AnimationController _scaleController;
  late AnimationController _trashAnimationController;
  final GlobalKey _badgeKey = GlobalKey();
  Offset _dragOffset = Offset.zero;
  Offset _startLongPressPosition = Offset.zero;
  bool _isDragging = false;
  bool _isCollapsed = false;
  double _trashScale = 1.0;
  @override
  void initState() {
    super.initState();

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );

    _scaleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 100),
    );

    _trashAnimationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );

    _trashAnimationController.addStatusListener((status) {
      if (status == AnimationStatus.dismissed && _isDragging && mounted) {
        setState(() {
          _isDragging = false;
        });
      }
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _pulseController.repeat(reverse: true);
      }
    });
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _scaleController.dispose();
    _trashAnimationController.dispose();
    super.dispose();
  }

  // ✅ Lấy size thực của badge (khi expand/collapse)
  Size _getBadgeSize() {
    final ctx = _badgeKey.currentContext;
    if (ctx == null) return const Size(0, 0);
    final box = ctx.findRenderObject() as RenderBox?;
    return box?.size ?? const Size(0, 0);
  }

  bool _isInTrashArea(Offset position) {
    final screenHeight = MediaQuery.of(context).size.height;
    final screenWidth = MediaQuery.of(context).size.width;

    const trashAreaHeight = 120.0;
    const trashAreaWidth = 140.0;

    return position.dy > (screenHeight - trashAreaHeight - 40) &&
        position.dx > (screenWidth / 2 - trashAreaWidth / 2) &&
        position.dx < (screenWidth / 2 + trashAreaWidth / 2);
  }

  double _getTrashScale(Offset currentPosition) {
    final screenHeight = MediaQuery.of(context).size.height;
    final screenWidth = MediaQuery.of(context).size.width;

    final trashCenterX = screenWidth / 2;
    final trashCenterY = screenHeight - 100;

    final distanceToTrash = ((currentPosition.dx - trashCenterX).abs() +
            (currentPosition.dy - trashCenterY).abs()) /
        100;

    final scale = (1.2 - (distanceToTrash * 0.15)).clamp(1.0, 1.5);
    return scale;
  }

  void _animateReturnPosition(Offset startPosition) {
    final targetPosition = _startLongPressPosition;
    final currentPosition = startPosition;
    final startTime = DateTime.now();
    const duration = 300;

    void updatePosition() {
      if (!mounted) return;

      final elapsed = DateTime.now().difference(startTime).inMilliseconds;
      final progress = (elapsed / duration).clamp(0.0, 1.0);

      final easeProgress = progress < 0.5
          ? 2 * progress * progress
          : -1 + (4 - 2 * progress) * progress;

      final newPosition = Offset(
        currentPosition.dx +
            (targetPosition.dx - currentPosition.dx) * easeProgress,
        currentPosition.dy +
            (targetPosition.dy - currentPosition.dy) * easeProgress,
      );

      ref
          .read(pomodoroStateProvider.notifier)
          .updateBadgePosition(newPosition);

      if (progress < 1.0) {
        Future.delayed(const Duration(milliseconds: 16), updatePosition);
      }
    }

    updatePosition();
  }

  Offset _getSnappedPosition(Offset currentPosition) {
    final screenSize = MediaQuery.of(context).size;
    final badgeSize = _getBadgeSize();
    const edgePadding = 0.0;

    final distanceToLeft = currentPosition.dx;
    final distanceToRight = screenSize.width - (currentPosition.dx + badgeSize.width);
    final distanceToTop = currentPosition.dy;
    final distanceToBottom = screenSize.height - (currentPosition.dy + badgeSize.height);

    final minDistance = [
      distanceToLeft,
      distanceToRight,
      distanceToTop,
      distanceToBottom
    ].reduce((a, b) => a < b ? a : b);

    if (minDistance == distanceToLeft) {
      return Offset(edgePadding, currentPosition.dy);
    } else if (minDistance == distanceToRight) {
      return Offset(
          screenSize.width - badgeSize.width - edgePadding, currentPosition.dy);
    } else if (minDistance == distanceToTop) {
      return Offset(currentPosition.dx, edgePadding);
    } else {
      return Offset(
        currentPosition.dx,
        screenSize.height - badgeSize.height - edgePadding
      );
    }
  }

  void _animateToSnappedEdge(Offset startPosition) {
    final targetPosition = _getSnappedPosition(startPosition);
    final currentPosition = startPosition;
    final startTime = DateTime.now();
    const duration = 300;

    void updatePosition() {
      if (!mounted) return;

      final elapsed = DateTime.now().difference(startTime).inMilliseconds;
      final progress = (elapsed / duration).clamp(0.0, 1.0);

      final easeProgress = progress < 0.5
          ? 2 * progress * progress
          : -1 + (4 - 2 * progress) * progress;

      final newPosition = Offset(
        currentPosition.dx +
            (targetPosition.dx - currentPosition.dx) * easeProgress,
        currentPosition.dy +
            (targetPosition.dy - currentPosition.dy) * easeProgress,
      );

      ref
          .read(pomodoroStateProvider.notifier)
          .updateBadgePosition(newPosition);

      if (progress < 1.0) {
        Future.delayed(const Duration(milliseconds: 16), updatePosition);
      }
    }

    updatePosition();
  }

  void _toggleTimer(WidgetRef ref) {
    ref.read(pomodoroStateProvider.notifier).toggleTimer();
  }

  // ✅ FIX RESTART LOGIC
  void _restartTimer(WidgetRef ref) {
    final pomodoroState = ref.read(pomodoroStateProvider);

    int minutes;
    switch (pomodoroState.timerType) {
      case 'work':
        minutes = 25;
        break;
      case 'break':
        minutes = 5;
        break;
      case 'long_break':
        minutes = 15;
        break;
      default:
        minutes = 25;
    }

    ref.read(pomodoroStateProvider.notifier).resetTimer(
          minutes,
          timerType: pomodoroState.timerType,
        );
  }

  void _closeBadge(WidgetRef ref) {
    ref.read(pomodoroStateProvider.notifier).closeBadge();
  }

  String _getTimerTypeLabel(String timerType) {
    switch (timerType) {
      case 'work':
        return 'Làm việc';
      case 'break':
        return 'Nghỉ';
      case 'long_break':
        return 'Nghỉ dài';
      default:
        return 'Làm việc';
    }
  }

  void _goToTimer(BuildContext context, WidgetRef ref) {
    Navigator.of(context)
        .push(MaterialPageRoute(builder: (context) => const TimerPage()));
  }

  @override
  Widget build(BuildContext context) {
    final pomodoroState = ref.watch(pomodoroStateProvider);

    if (!pomodoroState.isVisible) {
      return const SizedBox.shrink();
    }

    final minutes = pomodoroState.remainingSeconds ~/ 60;
    final seconds = pomodoroState.remainingSeconds % 60;

    final timeString =
        '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';

    return Stack(
      children: [
        AnimatedBuilder(
          animation: _trashAnimationController,
          builder: (context, child) {
            return Positioned(
              bottom: 20,
              left: 0,
              right: 0,
              child: Transform.translate(
                offset: Offset(
                  0,
                  (1 - _trashAnimationController.value) * 100,
                ),
                child: Opacity(
                  opacity: _trashAnimationController.value,
                  child: Center(
                    child: _TrashIndicator(
                      scale: _trashScale,
                      isActive:
                          _isInTrashArea(pomodoroState.badgePosition),
                    ),
                  ),
                ),
              ),
            );
          },
        ),

        Positioned(
          left: pomodoroState.badgePosition.dx,
          top: pomodoroState.badgePosition.dy,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              GestureDetector(
                behavior: HitTestBehavior.translucent,

                // ✅ COLLAPSE/EXPAND với bù vị trí
                onTap: () {
                  final oldSize = _getBadgeSize();
                  final pos = ref.read(pomodoroStateProvider).badgePosition;
                  final screenSize = MediaQuery.of(context).size;

                  setState(() {
                    _isCollapsed = !_isCollapsed;
                  });

                  // 👇 Đợi render xong để lấy size mới
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    final newSize = _getBadgeSize();

                    double newX = pos.dx;
                    double newY = pos.dy;

                    // ✅ Nếu đang dính RIGHT
                    if ((pos.dx + oldSize.width) >= screenSize.width - 1) {
                      newX = pos.dx - (newSize.width - oldSize.width);
                    }

                    // ✅ Nếu đang dính BOTTOM
                    if ((pos.dy + oldSize.height) >= screenSize.height - 1) {
                      newY = pos.dy - (newSize.height - oldSize.height);
                    }

                    ref.read(pomodoroStateProvider.notifier)
                        .updateBadgePosition(Offset(newX, newY));
                  });
                },

                onLongPressStart: (details) {
                  _startLongPressPosition = pomodoroState.badgePosition;
                  final badgeSize = _getBadgeSize();
                  _dragOffset = details.globalPosition -
                      (pomodoroState.badgePosition +
                          Offset(badgeSize.width / 2, badgeSize.height / 2));
                  setState(() => _isDragging = true);
                  _scaleController.forward();
                  _trashAnimationController.forward();
                },
                onLongPressMoveUpdate: (details) {
                  final screenSize = MediaQuery.of(context).size;
                  final badgeSize = _getBadgeSize();
                  if (_isDragging &&
                      _trashAnimationController.value > 0.1) {
                    final newPosition = Offset(
                      (details.globalPosition.dx - _dragOffset.dx - (badgeSize.width / 2)).clamp(
                        0,
                        screenSize.width - badgeSize.width,
                      ),
                      (details.globalPosition.dy - _dragOffset.dy - (badgeSize.height / 2)).clamp(
                        0,
                        screenSize.height - badgeSize.height,
                      ),
                    );
                    ref
                        .read(pomodoroStateProvider.notifier)
                        .updateBadgePosition(newPosition);
                    _trashScale = _getTrashScale(newPosition);
                    setState(() {});
                  }
                },
                onLongPressEnd: (details) {
                  _scaleController.reverse();
                  _trashAnimationController.reverse();

                  if (_isInTrashArea(
                      pomodoroState.badgePosition)) {
                    _closeBadge(ref);
                  } else {
                    _animateReturnPosition(
                        pomodoroState.badgePosition);
                  }
                },
                onPanStart: (details) {
                  _dragOffset = details.globalPosition - pomodoroState.badgePosition;
                },
                onPanUpdate: (details) {
                  final screenSize = MediaQuery.of(context).size;
                  final badgeSize = _getBadgeSize();
                  if (!_isDragging) {
                    final newPosition = Offset(
                      (details.globalPosition.dx - _dragOffset.dx).clamp(
                        0,
                        screenSize.width - badgeSize.width,
                      ),
                      (details.globalPosition.dy - _dragOffset.dy).clamp(
                        0,
                        screenSize.height - badgeSize.height,
                      ),
                    );
                    ref
                        .read(pomodoroStateProvider.notifier)
                        .updateBadgePosition(newPosition);
                  }
                },
                onPanEnd: (details) {
                  if (!_isDragging) {
                    _animateToSnappedEdge(
                        pomodoroState.badgePosition);
                  }
                },
                child: AnimatedBuilder(
                  animation: _scaleController,
                  builder: (context, child) {
                    final scale =
                        1.0 + (_scaleController.value * 0.1);
                    return Transform.scale(
                        scale: scale, child: child);
                  },
                  child: Material(
                    color: Colors.transparent,
                    child: AnimatedBuilder(
                      animation: _pulseController,
                      builder: (context, child) {
                        final scale =
                            pomodoroState.isRunning
                                ? 1 +
                                    (_pulseController.value *
                                        0.05)
                                : 1.0;

                        return Transform.scale(
                            scale: scale, child: child);
                      },
                      child: Container(
                        key: _badgeKey,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 12),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              pomodoroState.isRunning
                                  ? Colors.red
                                  : AppColors.primary,
                              pomodoroState.isRunning
                                  ? Colors.red.shade700
                                  : AppColors.primaryDark,
                            ],
                          ),
                          borderRadius:
                              BorderRadius.circular(14),
                          border: _isDragging &&
                                  _isInTrashArea(
                                      pomodoroState
                                          .badgePosition)
                              ? Border.all(
                                  color: const Color.fromARGB(
                                      255, 110, 3, 3),
                                  width: 3,
                                )
                              : null,
                          boxShadow: [
                            BoxShadow(
                              color: (pomodoroState
                                          .isRunning
                                      ? Colors.red
                                      : AppColors.primary)
                                  .withValues(alpha: 0.5),
                              blurRadius: 12,
                            ),
                          ],
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              _getTimerTypeLabel(
                                  pomodoroState.timerType),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              timeString,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Visibility(
                              visible: !_isCollapsed,
                              child: Row(
                                mainAxisSize:
                                    MainAxisSize.min,
                                children: [
                                  InkWell(
                                    onTap: () =>
                                        _toggleTimer(ref),
                                    child: Icon(
                                      pomodoroState.isRunning ? Icons.pause : Icons.play_arrow,
                                      color: Colors.white,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  InkWell(
                                    onTap: () =>
                                        _restartTimer(ref),
                                    child: const Icon(
                                        Icons.refresh,
                                        color: Colors.white),
                                  ),
                                  const SizedBox(width: 8),
                                  InkWell(
                                    onTap: () =>
                                        _goToTimer(
                                            context, ref),
                                    child: const Icon(
                                        Icons.open_in_new,
                                        color: Colors.white),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _TrashIndicator extends StatelessWidget {
  final double scale;
  final bool isActive;

  const _TrashIndicator({
    required this.scale,
    required this.isActive,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedScale(
      scale: scale,
      duration: const Duration(milliseconds: 100),
      child: Container(
        width: 70,
        height: 70,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.black.withValues(alpha: 0.5),
        ),
        child: Center(
          child: Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isActive
                  ? Colors.black.withValues(alpha: 0.5)
                  : Colors.white.withValues(alpha: 0.8),
            ),
            child: Center(
              child: Icon(
                Icons.close,
                color: isActive
                    ? Colors.red
                    : Colors.black.withValues(alpha: 0.5),
                size: isActive ? 28 : 26,
              ),
            ),
          ),
        ),
      ),
    );
  }
}