import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart'; // Để dùng ConsumerStatefulWidget và ref
import 'package:url_launcher/url_launcher.dart'; // Để dùng launchUrl và LaunchMode
import 'package:cloud_firestore/cloud_firestore.dart'; // Để dùng FirebaseFirestore, Timestamp, FieldValue
import '../../config/app_config.dart';
import '../providers/auth_providers.dart';
import 'package:flutter/services.dart'; // Thư viện để dùng Clipboard

class HelpAndFeedbackPage extends ConsumerStatefulWidget {
  const HelpAndFeedbackPage({Key? key}) : super(key: key);

  @override
  ConsumerState<HelpAndFeedbackPage> createState() =>
      _HelpAndFeedbackPageState();
}

// 2. Đổi State thành ConsumerState
class _HelpAndFeedbackPageState extends ConsumerState<HelpAndFeedbackPage> {
  final TextEditingController _feedbackController = TextEditingController();
  bool _isSending = false;

  // --- HÀM MỞ LIÊN KẾT (MAIL/WEB) ---
  Future<void> _launchURL(String urlString) async {
    final Uri url = Uri.parse(urlString);
    if (!await launchUrl(url, mode: LaunchMode.externalApplication)) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Không thể mở liên kết này')),
        );
      }
    }
  }

  Future<void> _launchMail() async {
    const String email = 'support@planningapp.com';
    const String subject = 'Góp ý cho ứng dụng Planning';
    const String body = 'Chào đội ngũ hỗ trợ,\n\nTôi có ý kiến sau: \n';

    // 1. Tạo link soạn thư trực tiếp của Gmail (Dành cho Web)
    const String gmailUrl =
        'https://mail.google.com/mail/?view=cm&fs=1&to=$email&su=$subject&body=$body';

    // 2. Tạo link mailto truyền thống (Dành cho Mobile)
    final Uri mailtoUri = Uri(
      scheme: 'mailto',
      path: email,
      queryParameters: {'subject': subject, 'body': body},
    );

    try {
      // Kiểm tra nếu đang chạy trên Web thì ưu tiên mở thẳng trang Gmail
      if (identical(0, 0.0)) {
        // Cách kiểm tra đang chạy Web trong Flutter
        await launchUrl(Uri.parse(gmailUrl),
            mode: LaunchMode.externalApplication);
      } else {
        // Nếu là Mobile, mở App Email mặc định
        if (await canLaunchUrl(mailtoUri)) {
          await launchUrl(mailtoUri);
        }
      }
    } catch (e) {
      // Nếu tất cả đều thất bại
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Không thể mở ứng dụng Email')),
      );
    }
  }

  // --- HÀM GỬI PHẢN HỒI LÊN FIREBASE + GIỚI HẠN ---
  Future<void> _sendFeedback() async {
    // 1. Lấy AsyncValue từ provider
    final userAsync = ref.read(currentUserProvider);

    // 2. Trích xuất đối tượng User? thực sự từ trong AsyncValue
    // .value sẽ trả về User? (có thể null nếu chưa đăng nhập hoặc đang load)
    final user = userAsync.value;

    final content = _feedbackController.text.trim();

    if (content.isEmpty) return;

    // 3. Bây giờ kiểm tra null sẽ hoạt động chính xác
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Bạn cần đăng nhập tài khoản để thực hiện'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    setState(() => _isSending = true);

    try {
      final now = DateTime.now();
      // 4. Sử dụng user.uid (lúc này Dart đã biết user không null)
      final lastFeedback = await FirebaseFirestore.instance
          .collection('feedbacks')
          .where('userId', isEqualTo: user.uid)
          .orderBy('timestamp', descending: true)
          .limit(1)
          .get();

      if (lastFeedback.docs.isNotEmpty) {
        final lastTime =
            (lastFeedback.docs.first['timestamp'] as Timestamp).toDate();
        final difference = now.difference(lastTime).inMinutes;

        if (difference < 5) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                  content: Text(
                      'Bạn gửi quá nhanh! Vui lòng đợi ${5 - difference} phút nữa.')),
            );
          }
          setState(() => _isSending = false);
          return;
        }
      }

      // 5. Lưu vào Firebase dùng user.uid và user.email
      await FirebaseFirestore.instance.collection('feedbacks').add({
        'userId': user.uid,
        'userEmail': user.email ?? 'No Email',
        'content': content,
        'timestamp': FieldValue.serverTimestamp(),
        'status': 'pending',
      });

      if (mounted) {
        _feedbackController.clear();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Cảm ơn bạn! Phản hồi đã được gửi thành công.'),
              backgroundColor: Colors.green),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Lỗi: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Trợ giúp & Phản hồi'),
          centerTitle: true,
          flexibleSpace: AppColors.appBarGradient,
          bottom: TabBar(
              tabs: const [
                Tab(text: 'Trợ giúp', icon: Icon(Icons.help_outline)),
                Tab(text: 'Phản hồi', icon: Icon(Icons.feedback_outlined)),
                Tab(text: 'Điều khoản', icon: Icon(Icons.description_outlined)),
              ],
              indicatorColor: Colors.yellowAccent,
              labelStyle: const TextStyle(fontWeight: FontWeight.bold),
              labelColor: Colors.yellowAccent, // Màu icon và chữ khi được chọn
              unselectedLabelColor: Colors.white.withValues(alpha: 0.7)),
        ),
        body: TabBarView(
          children: [
            _buildHelpTab(),
            _buildFeedbackTab(),
            _buildTermsTab(),
          ],
        ),
      ),
    );
  }

  // ===== TAB 1: TRỢ GIÚP (FAQs) =====
  Widget _buildHelpTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text('Câu hỏi thường gặp',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 16),
        _buildFAQItem(
          'Làm thế nào để đồng bộ dữ liệu?',
          'Bạn cần đăng nhập tài khoản. Sau đó vào Cài đặt và bật "Đồng bộ tự động lên Cloud". Dữ liệu sẽ tự động lưu lên Firebase.',
        ),
        _buildFAQItem(
          'Tôi có thể lấy lại sự kiện đã xóa không?',
          'Có, mọi sự kiện đã xóa sẽ nằm trong "Thùng rác" trong vòng 30 ngày. Bạn có thể vào Cài đặt -> Thùng rác để khôi phục.',
        ),
        _buildFAQItem(
          'Làm sao để đổi chủ đề (Dark mode)?',
          'Vào phần Cài đặt -> Chủ đề và chọn Chế độ sáng, tối hoặc Night Stars.',
        ),
        _buildFAQItem(
          'Ứng dụng có hoạt động ngoại tuyến không?',
          'Có, ứng dụng lưu dữ liệu trực tiếp trên máy của bạn. Khi có mạng, dữ liệu sẽ được đồng bộ sau.',
        ),
      ],
    );
  }

  // ===== TAB 2: PHẢN HỒI =====
  Widget _buildFeedbackTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Gửi phản hồi cho chúng tôi',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          const Text(
              'Ý kiến của bạn giúp chúng tôi cải thiện ứng dụng tốt hơn.',
              style: TextStyle(color: Colors.grey)),
          const SizedBox(height: 20),
          TextField(
            controller: _feedbackController,
            maxLines: 5,
            decoration: InputDecoration(
              hintText: 'Nhập ý kiến hoặc báo cáo lỗi tại đây...',
              border:
                  OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide:
                    const BorderSide(color: AppColors.primary, width: 2),
              ),
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _isSending ? null : _sendFeedback,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              child: _isSending
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                          color: Colors.white, strokeWidth: 2))
                  : const Text('Gửi phản hồi',
                      style: TextStyle(
                          color: Colors.white, fontWeight: FontWeight.bold)),
            ),
          ),
          const SizedBox(height: 30),
          const Divider(),
          const Text('Liên hệ trực tiếp',
              style: TextStyle(fontWeight: FontWeight.bold)),
          ListTile(
            leading: const Icon(Icons.email, color: AppColors.primary),
            title: const Text('Email hỗ trợ'),
            subtitle: const Text('support@planningapp.com'),
            trailing: const Icon(Icons.open_in_new, size: 16),
            onTap: _launchMail,
            onLongPress: () async {
              // 🔥 ĐÂY LÀ LỆNH COPY THỰC SỰ
              await Clipboard.setData(
                  const ClipboardData(text: 'support@planningapp.com'));

              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('✅ Đã sao chép địa chỉ Email'),
                    backgroundColor: Colors.green,
                    duration: Duration(seconds: 1),
                  ),
                );
              }
            },
          ),
          ListTile(
            leading: const Icon(Icons.language, color: AppColors.primary),
            title: const Text('Website chính thức'),
            subtitle: const Text('https://www.planningapp.com'),
            trailing: const Icon(Icons.open_in_new, size: 16),
            onTap: () => _launchURL('https://www.planningapp.com'),
            onLongPress: () async {
              // 🔥 ĐÂY LÀ LỆNH COPY THỰC SỰ
              await Clipboard.setData(
                  const ClipboardData(text: 'https://www.planningapp.com'));

              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('✅ Đã sao chép địa chỉ Website'),
                    backgroundColor: Colors.green,
                    duration: Duration(seconds: 1),
                  ),
                );
              }
            },
          ),
        ],
      ),
    );
  }

  // ===== TAB 3: ĐIỀU KHOẢN (ExpansionTile) =====
  Widget _buildTermsTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _buildTermsSection(
          Icons.gavel_rounded,
          '1. Điều khoản Dịch vụ',
          'Sử dụng ứng dụng Planning đồng nghĩa với việc bạn chấp nhận các điều khoản về bảo mật và quyền sở hữu trí tuệ của chúng tôi.',
        ),
        _buildTermsSection(
          Icons.privacy_tip_rounded,
          '2. Chính sách Bảo mật',
          'Chúng tôi cam kết không bao giờ bán dữ liệu của bạn cho bên thứ ba. Mọi dữ liệu cá nhân được mã hóa và bảo vệ bởi Firebase.',
        ),
        _buildTermsSection(
          Icons.cloud_done_rounded,
          '3. Đồng bộ hóa & Cloud',
          'Dữ liệu đồng bộ là tài sản cá nhân của bạn. Bạn có quyền xuất hoặc xóa toàn bộ dữ liệu này bất cứ lúc nào.',
        ),
        _buildTermsSection(
          Icons.update_rounded,
          '4. Cập nhật phần mềm',
          'Ứng dụng có thể cập nhật tự động để bổ sung tính năng và sửa lỗi bảo mật nhằm đem lại trải nghiệm tốt nhất.',
        ),
      ],
    );
  }

  // --- WIDGETS HỖ TRỢ ---
  Widget _buildFAQItem(String question, String answer) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ExpansionTile(
        title: Text(question,
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        children: [Text(answer, style: const TextStyle(height: 1.4))],
      ),
    );
  }

  Widget _buildTermsSection(IconData icon, String title, String content) {
    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 8),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: ExpansionTile(
        leading: Icon(icon, color: AppColors.primary),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        children: [Text(content, style: const TextStyle(height: 1.4))],
      ),
    );
  }
}
