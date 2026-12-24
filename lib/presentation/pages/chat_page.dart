import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../config/app_config.dart';
import '../providers/app_providers.dart';

class ChatPage extends ConsumerStatefulWidget {
  const ChatPage({Key? key}) : super(key: key);

  @override
  ConsumerState<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends ConsumerState<ChatPage> {
  late TextEditingController _messageController;
  late ScrollController _scrollController;
  bool _isLoadingResponse = false;
  final List<ChatMessage> _messages = [
    ChatMessage(
      text: 'Xin chào! 👋 Tôi là trợ lý lập kế hoạch thông minh của bạn. Tôi có thể:\n\n🕐 Gợi ý thời gian tối ưu cho hoạt động\n📊 Phân tích thói quen & năng suất của bạn\n📈 Theo dõi tiến độ hàng ngày\n🧠 Giảng giải mọi tính năng trong app\n\nHãy hỏi tôi bất kỳ điều gì!',
      isUser: false,
      timestamp: DateTime.now(),
    ),
  ];

  @override
  void initState() {
    super.initState();
    _messageController = TextEditingController();
    _scrollController = ScrollController();
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  // Scroll đến tin nhắn user vừa gửi (delay ngắn)
  void _scrollToUserMessage() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        Future.delayed(const Duration(milliseconds: 100), () {
          if (_scrollController.hasClients) {
            _scrollController.animateTo(
              _scrollController.position.maxScrollExtent,
              duration: const Duration(milliseconds: 400),
              curve: Curves.easeOut,
            );
          }
        });
      }
    });
  }

  // Scroll đến tin nhắn AI khi render xong (delay lâu hơn)
  void _scrollToAIMessage() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        Future.delayed(const Duration(milliseconds: 600), () {
          if (_scrollController.hasClients) {
            _scrollController.animateTo(
              _scrollController.position.maxScrollExtent,
              duration: const Duration(milliseconds: 1000),
              curve: Curves.easeOut,
            );
          }
        });
      }
    });
  }

  void _sendMessage() async {
    if (_messageController.text.isEmpty) return;

    final userMessage = _messageController.text;
    
    setState(() {
      _messages.add(ChatMessage(
        text: userMessage,
        isUser: true,
        timestamp: DateTime.now(),
      ));
      _isLoadingResponse = true;
    });

    _messageController.clear();
    _scrollToUserMessage(); // Scroll đến tin nhắn user

    try {
      // 🤖 Gọi smart chat providers để lấy response thông minh
      final response = await ref.read(
        generateSmartResponseProvider(userMessage).future,
      );

      setState(() {
        _messages.add(ChatMessage(
          text: response,
          isUser: false,
          timestamp: DateTime.now(),
        ));
        _isLoadingResponse = false;
      });

      _scrollToAIMessage(); // Scroll đến tin nhắn AI sau khi render
    } catch (e) {
      setState(() {
        _messages.add(ChatMessage(
          text: '❌ Có lỗi xảy ra. Vui lòng thử lại!\n\nLỗi: ${e.toString()}',
          isUser: false,
          timestamp: DateTime.now(),
        ));
        _isLoadingResponse = false;
      });
      _scrollToAIMessage();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('💬 Trợ Lý Thông Minh'),
        flexibleSpace: AppColors.appBarGradient, 
        centerTitle: true,
        elevation: 0,
      ),
      body: Column(
        children: [
          // 📋 Messages list
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.all(AppSpacing.md),
              itemCount: _messages.length + (_isLoadingResponse ? 1 : 0),
              itemBuilder: (context, index) {
                // Loading indicator
                if (index == _messages.length) {
                  return Align(
                    alignment: Alignment.centerLeft,
                    child: Container(
                      margin: const EdgeInsets.only(bottom: AppSpacing.md),
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                        vertical: AppSpacing.sm,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.grey[200],
                        borderRadius: BorderRadius.circular(AppRadii.lg),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                AppColors.primary,
                              ),
                            ),
                          ),
                          SizedBox(width: 8),
                          Text('Trợ lý đang suy nghĩ...'),
                        ],
                      ),
                    ),
                  );
                }

                final message = _messages[index];
                return Align(
                  alignment: message.isUser 
                    ? Alignment.centerRight 
                    : Alignment.centerLeft,
                  child: Container(
                    margin: const EdgeInsets.only(bottom: AppSpacing.md),
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.sm,
                    ),
                    constraints: BoxConstraints(
                      maxWidth: MediaQuery.of(context).size.width * 0.8,
                    ),
                    decoration: BoxDecoration(
                      color: message.isUser 
                        ? AppColors.primary 
                        : Colors.grey[200],
                      borderRadius: BorderRadius.only(
                        topLeft: const Radius.circular(AppRadii.lg),
                        topRight: const Radius.circular(AppRadii.lg),
                        bottomLeft: Radius.circular(
                          message.isUser ? AppRadii.lg : 0,
                        ),
                        bottomRight: Radius.circular(
                          message.isUser ? 0 : AppRadii.lg,
                        ),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.05),
                          blurRadius: 4,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Text(
                      message.text,
                      style: TextStyle(
                        color: message.isUser 
                          ? Colors.white 
                          : Colors.black87,
                        fontSize: 14,
                        height: 1.5,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),

          // 💬 Input area
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border(
                top: BorderSide(
                  color: Colors.grey[300]!,
                  width: 1,
                ),
              ),
            ),
            child: SafeArea(
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _messageController,
                      enabled: !_isLoadingResponse,
                      maxLines: null,
                      decoration: InputDecoration(
                        hintText: _isLoadingResponse 
                          ? 'Chờ phản hồi...' 
                          : 'Đặt câu hỏi cho trợ lý...',
                        prefixIcon: const Icon(Icons.message),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(AppRadii.lg),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                          vertical: AppSpacing.sm,
                        ),
                      ),
                      onSubmitted: (_) => _sendMessage(),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  FloatingActionButton(
                    onPressed: _isLoadingResponse ? null : _sendMessage,
                    mini: true,
                    backgroundColor: _isLoadingResponse 
                      ? Colors.grey[400]
                      : AppColors.primary,
                    child: Icon(
                      _isLoadingResponse ? Icons.hourglass_top : Icons.send,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class ChatMessage {
  final String text;
  final bool isUser;
  final DateTime timestamp;

  ChatMessage({
    required this.text,
    required this.isUser,
    required this.timestamp,
  });
}
