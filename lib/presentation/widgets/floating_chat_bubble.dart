import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../pages/chat_page.dart';
import '../providers/app_providers.dart';

class FloatingChatBubble extends ConsumerStatefulWidget {
  final bool showInChatTab;

  const FloatingChatBubble({
    Key? key,
    this.showInChatTab = false,
  }) : super(key: key);

  @override
  ConsumerState<FloatingChatBubble> createState() => _FloatingChatBubbleState();
}

class _FloatingChatBubbleState extends ConsumerState<FloatingChatBubble>
    with TickerProviderStateMixin {
  Offset? _position;
  Offset _startLongPressPosition = Offset.zero;
  final double _bubbleSize = 56;
  bool _isAnimating = false;
  double _trashScale = 1.0;
  double _bubbleScale = 1.0;
  late AnimationController _bubbleScaleController;
  late AnimationController _trashAnimationController;
  Offset _dragOffset = Offset.zero;
  late AnimationController _waveController;
  // ✅ Track previous enable state để detect toggle
  bool _previousEnableBubble = true;
  // ✅ Flag để force use default position khi bật lại
  bool _forceDefaultPosition = false;

  @override
  void initState() {
    super.initState();
    _bubbleScaleController = AnimationController(
      duration: const Duration(milliseconds: 100),
      vsync: this,
    );
    _trashAnimationController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    
    _trashAnimationController.addStatusListener((status) {
      if (status == AnimationStatus.dismissed && _isAnimating && mounted) {
        setState(() {
          _isAnimating = false;
          _trashScale = 1.0;
        });
      }
    });

    _waveController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    
    Future.delayed(Duration.zero, () {
      if (mounted) {
        // ✅ Lấy vị trí từ provider (nếu đã lưu trước đó)
        // Nhưng bỏ qua nếu flag _forceDefaultPosition = true
        final savedPosition = !_forceDefaultPosition 
            ? ref.read(chatBubblePositionProvider)
            : null;
        
        setState(() {
          if (savedPosition != null) {
            _position = savedPosition;  // ✅ Restore vị trí cũ
          } else {
            // Default position
            var initialPosition = Offset(
              MediaQuery.of(context).size.width - _bubbleSize - 16,
              MediaQuery.of(context).size.height - 180 - _bubbleSize,
            );
            _position = _clampPositionToBounds(initialPosition);
          }
          // Reset flag sau khi initialize
          _forceDefaultPosition = false;
        });
      }
    });
  }

  @override
  void dispose() {
    _bubbleScaleController.dispose();
    _trashAnimationController.dispose();
    _waveController.dispose();
    super.dispose();
  }

  void _openChat() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (context) => const ChatPage()),
    );
  }

  void _deleteBubble() {
    ref.read(enableChatBubbleProvider.notifier).state = false;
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

  bool _isInTrashArea(Offset position) {
    final screenHeight = MediaQuery.of(context).size.height;
    final screenWidth = MediaQuery.of(context).size.width;

    const trashAreaHeight = 120.0;
    const trashAreaWidth = 140.0;

    return position.dy > (screenHeight - trashAreaHeight - 40) &&
        position.dx > (screenWidth / 2 - trashAreaWidth / 2) &&
        position.dx < (screenWidth / 2 + trashAreaWidth / 2);
  }

  Offset _clampPositionToBounds(Offset position) {
    final screenSize = MediaQuery.of(context).size;
    const minX = 0.0;
    final maxX = screenSize.width - _bubbleSize;
    const minY = 0.0;
    final maxY = screenSize.height - _bubbleSize;

    return Offset(
      position.dx.clamp(minX, maxX),
      position.dy.clamp(minY, maxY),
    );
  }

  void _animateReturnPosition() {
    final targetPosition = _startLongPressPosition;
    final currentPosition = _position!;
    final startTime = DateTime.now();
    const duration = 300;

    void updatePosition() {
      if (!mounted) return;
      
      final elapsed = DateTime.now().difference(startTime).inMilliseconds;
      final progress = (elapsed / duration).clamp(0.0, 1.0);
      
      final easeProgress = progress < 0.5
          ? 2 * progress * progress
          : -1 + (4 - 2 * progress) * progress;
      
      setState(() {
        _position = Offset(
          currentPosition.dx + (targetPosition.dx - currentPosition.dx) * easeProgress,
          currentPosition.dy + (targetPosition.dy - currentPosition.dy) * easeProgress,
        );
        // ✅ Lưu vị trí vào provider khi animate
        ref.read(chatBubblePositionProvider.notifier).state = _position;
      });

      if (progress < 1.0) {
        Future.delayed(const Duration(milliseconds: 16), updatePosition);
      }
    }

    updatePosition();
  }

  // ✅ Tính toán vị trí snap tới cạnh gần nhất
  Offset _getSnappedPosition(Offset currentPosition) {
    final screenSize = MediaQuery.of(context).size;
    const edgePadding = 1.7;

    // Tính khoảng cách đến 4 cạnh
    final distanceToLeft = currentPosition.dx;
    final distanceToRight = screenSize.width - (currentPosition.dx + _bubbleSize);
    final distanceToTop = currentPosition.dy;
    final distanceToBottom = screenSize.height - (currentPosition.dy + _bubbleSize);

    // Tìm khoảng cách nhỏ nhất
    final minDistance = [
      distanceToLeft,
      distanceToRight,
      distanceToTop,
      distanceToBottom,
    ].reduce((a, b) => a < b ? a : b);

    // Snap tới cạnh tương ứng
    if (minDistance == distanceToLeft) {
      // Snap to left edge
      return Offset(edgePadding, currentPosition.dy);
    } else if (minDistance == distanceToRight) {
      // Snap to right edge
      return Offset(screenSize.width - _bubbleSize - edgePadding, currentPosition.dy);
    } else if (minDistance == distanceToTop) {
      // Snap to top edge
      return Offset(currentPosition.dx, edgePadding);
    } else {
      // Snap to bottom edge
      return Offset(currentPosition.dx, screenSize.height - _bubbleSize - edgePadding);
    }
  }

  // ✅ Animate bubble sang cạnh gần nhất khi drag kết thúc
  void _animateToSnappedEdge() {
    final targetPosition = _getSnappedPosition(_position!);
    final currentPosition = _position!;
    final startTime = DateTime.now();
    const duration = 300;

    void updatePosition() {
      if (!mounted) return;
      
      final elapsed = DateTime.now().difference(startTime).inMilliseconds;
      final progress = (elapsed / duration).clamp(0.0, 1.0);
      
      // ✅ Sử dụng cubic easing để animation mượt
      final easeProgress = progress < 0.5
          ? 2 * progress * progress
          : -1 + (4 - 2 * progress) * progress;
      
      setState(() {
        _position = Offset(
          currentPosition.dx + (targetPosition.dx - currentPosition.dx) * easeProgress,
          currentPosition.dy + (targetPosition.dy - currentPosition.dy) * easeProgress,
        );
        // ✅ Lưu vị trí cuối cùng vào provider
        ref.read(chatBubblePositionProvider.notifier).state = _position;
      });

      if (progress < 1.0) {
        Future.delayed(const Duration(milliseconds: 16), updatePosition);
      }
    }

    updatePosition();
  }


  @override
  Widget build(BuildContext context) {
    final enableChatBubble = ref.watch(enableChatBubbleProvider);

    // ✅ Detect khi toggle bubble từ false → true (bật lại từ settings)
    if (!_previousEnableBubble && enableChatBubble) {
      // Ngay lập tức set position về default (không cần setState, chỉ update variable)
      _forceDefaultPosition = true;
      var initialPosition = Offset(
        MediaQuery.of(context).size.width - _bubbleSize - 16,
        MediaQuery.of(context).size.height - 180 - _bubbleSize,
      );
      _position = _clampPositionToBounds(initialPosition);
      _previousEnableBubble = enableChatBubble;
    } else {
      _previousEnableBubble = enableChatBubble;
    }

    if (!enableChatBubble) {
      return const SizedBox.shrink();
    }

    if (_position == null) {
      return const SizedBox.shrink();
    }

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
                      isActive: _isInTrashArea(_position!),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
        Positioned(
          left: _position!.dx,
          top: _position!.dy,
          child: AnimatedBuilder(
            animation: _bubbleScaleController,
            builder: (context, child) {
              _bubbleScale = 1.0 + _bubbleScaleController.value * 0.2;
              return Transform.scale(
                scale: _bubbleScale,
                child: child,
              );
            },
            child: GestureDetector(
              onLongPressStart: (details) {
  _startLongPressPosition = _position!;
  _dragOffset = details.globalPosition - _position!; // ✅ THÊM DÒNG NÀY

  setState(() {
    _isAnimating = true;
  });

  _bubbleScaleController.forward();
  _trashAnimationController.forward();
  _waveController.repeat();
},
            onLongPressMoveUpdate: (details) {
  if (_trashAnimationController.value > 0.1) {
    setState(() {
      var newPosition = details.globalPosition - _dragOffset; // ✅ FIX

      _position = _clampPositionToBounds(newPosition);

      ref.read(chatBubblePositionProvider.notifier).state = _position;
      _trashScale = _getTrashScale(_position!);
    });
  }
},
              onLongPressEnd: (details) {
  _waveController.stop();
  _waveController.reset();

  if (_isInTrashArea(_position!)) {
    _bubbleScaleController.reverse();
    _trashAnimationController.reverse();
    _deleteBubble();
  } else {
    _bubbleScaleController.reverse();
    _trashAnimationController.reverse();
    _animateReturnPosition();
  }
},
            onPanStart: (details) {
  _dragOffset = details.globalPosition - _position!;
},

onPanUpdate: (details) {
  if (!_isAnimating) {
    setState(() {
      var newPosition = details.globalPosition - _dragOffset;
      _position = _clampPositionToBounds(newPosition);
      // ✅ Lưu vị trí mới vào provider
      ref.read(chatBubblePositionProvider.notifier).state = _position;
    });
  }
},
              onPanEnd: (details) {
  if (!_isAnimating) {
    _animateToSnappedEdge();
  }
},
              onTap: () {
                if (!_isAnimating) {
                  _openChat();
                }
              },
             child: SizedBox(
  width: _bubbleSize,
  height: _bubbleSize,
  child: Stack(
    alignment: Alignment.center,
    clipBehavior: Clip.none, // 👈 QUAN TRỌNG
    children: [
     AnimatedBuilder(
  animation: _waveController,
  builder: (context, child) {
    final size = _bubbleSize + (_waveController.value * 60);

    return Positioned(
      left: - (size - _bubbleSize) / 2,
      top: - (size - _bubbleSize) / 2,
      child: ShaderMask(
        shaderCallback: (rect) {
          return const LinearGradient(
            colors: [
              Color.fromARGB(255, 22, 49, 207),
              Color.fromARGB(255, 35, 224, 253),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ).createShader(rect);
        },
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: Colors.white.withValues(
                alpha: (1 - _waveController.value) * 0.6,
              ),
              width: 2,
            ),
          ),
        ),
      ),
    );
  },
),
      // 👉 Bubble gốc
      Container(
        width: _bubbleSize,
        height: _bubbleSize,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: const LinearGradient(
            colors: [
              Color.fromARGB(255, 22, 49, 207),
              Color.fromARGB(255, 35, 224, 253),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),

           border: _isAnimating && _isInTrashArea(_position!)
      ? Border.all(
          color: const Color.fromARGB(255, 2, 29, 91),
          width: 3,
        )
      : null,

          boxShadow: [
            // ✅ Gradient shadow effect
            BoxShadow(
              offset: const Offset(0, 4),
              blurRadius: 10,
              spreadRadius: 1,
              color: const Color.fromARGB(255, 22, 49, 207).withValues(alpha: 0.4),
            ),
            BoxShadow(
              offset: const Offset(0, 4),
              blurRadius: 15,
              spreadRadius: 2,
              color: const Color.fromARGB(255, 35, 224, 253).withValues(alpha: 0.3),
            ),
          ],
        ),
        child: Center(
  child: _isAnimating
      ? ShaderMask(
          shaderCallback: (bounds) {
            return const LinearGradient(
              colors: [
                Color.fromARGB(255, 93, 247, 255), // xanh dương
                Color.fromARGB(255, 228, 111, 252), // tím
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ).createShader(bounds);
          },
          child: const Icon(
            Icons.chat_bubble,
            color: Colors.white, // 👈 bắt buộc
            size: 28,
          ),
        )
      : const Icon(
          Icons.chat_bubble,
          color: Colors.white,
          size: 28,
        ),
),
      ),
    ],
  ),
),
            ),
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
              color: isActive ? Colors.black.withValues(alpha: 0.5) : Colors.white.withValues(alpha: 0.8),
            ),
            child: Center(
              child: Icon(
                Icons.close,
                color: isActive ? Colors.red : Colors.black.withValues(alpha: 0.5),
                size: isActive ? 28 : 26,
              ),
            ),
          ),
        ),
      ),
    );
  }
}