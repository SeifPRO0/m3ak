import 'package:flutter/material.dart';
import '../services/tts_service.dart';
import '../theme/app_colors.dart';
import '../utils/responsive.dart';
import '../widgets/service_card.dart';

/// Screen 10: Smart Assistant (المساعد الذكي) matching the reference design.
class SmartAssistantScreen extends StatefulWidget {
  final String? initialPrompt;
  const SmartAssistantScreen({super.key, this.initialPrompt});

  @override
  State<SmartAssistantScreen> createState() => _SmartAssistantScreenState();
}

class _SmartAssistantScreenState extends State<SmartAssistantScreen> {
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  final List<_ChatMessage> _messages = [
    _ChatMessage(
      text: 'مرحباً بك في سند 👋\nكيف يمكنني مساعدتك اليوم؟',
      isUser: false,
    ),
  ];

  static const List<String> _suggestions = [
    'أريد جدولاً يومياً',
    'أخبرني عن الخدمات',
    'ساعدني في التعلم',
  ];

  @override
  void initState() {
    super.initState();
    TtsService().init();
    if (widget.initialPrompt != null && widget.initialPrompt!.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _sendMessage(widget.initialPrompt!);
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  String _generateReply(String input) {
    final text = input.trim();
    if (text.contains('جدول')) {
      return 'بالتأكيد! إليك جدول يومي بسيط:\n• 8:00 ص: الاستيقاظ والإفطار\n• 9:30 ص: نشاط تعليمي قصير\n• 11:00 ص: وقت استراحة ولعب\n• 1:00 م: الغداء\n• 4:00 م: قصة اجتماعية أو مراجعة\n• 8:30 م: الاستعداد للنوم';
    } else if (text.contains('خدمات') || text.contains('مركز')) {
      return 'يوفر تطبيق سند:\n• ترجمة لغة الإشارة بالكاميرا الذكية\n• عالم التوحد ومتلازمة داون\n• مساعد الرؤية للمكفوفين وضعاف البصر\n• لوحة التواصل ومساعد النطق\n• دليل المراكز والخدمات القريبة منك';
    } else if (text.contains('تعلم') || text.contains('حروف')) {
      return 'يمكنك البدء بتعلم الحروف العربية بلغة الإشارة من قسم «لغة الإشارة»، ثم تجربتها مباشرة عبر «الكاميرا الذكية» للتأكد من إتقانها!';
    }
    return 'شكراً لتواصلك مع سند! يمكنك سؤالي عن «الجدول اليومي»، «الخدمات المتاحة»، أو «المساعدة في التعلم».';
  }

  void _sendMessage(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;

    setState(() {
      _messages.add(_ChatMessage(text: trimmed, isUser: true));
      _controller.clear();
    });

    final reply = _generateReply(trimmed);
    Future.delayed(const Duration(milliseconds: 300), () {
      if (!mounted) return;
      setState(() {
        _messages.add(_ChatMessage(text: reply, isUser: false));
      });
      _scrollToBottom();
    });
    _scrollToBottom();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent + 120,
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final r = Responsive(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Responsive.constrain(
          child: Column(
            children: [
              const SanadScreenHeader(
                title: 'المساعد الذكي',
                titleIcon: Icons.smart_toy_rounded,
                titleIconColor: AppColors.pastelBlueAccent,
              ),
              // Messages list
              Expanded(
                child: ListView.builder(
                  controller: _scrollController,
                  padding: EdgeInsets.symmetric(
                    horizontal: r.horizontalPadding,
                    vertical: 10,
                  ),
                  itemCount: _messages.length + 1,
                  itemBuilder: (context, index) {
                    if (index == 0) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 14),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Container(
                              width: r.sp(66),
                              height: r.sp(66),
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [AppColors.pastelBlue, AppColors.pastelPurple],
                                ),
                                shape: BoxShape.circle,
                                border: Border.all(color: Colors.white, width: 2),
                              ),
                              child: Icon(
                                Icons.smart_toy_rounded,
                                size: r.sp(36),
                                color: AppColors.primaryDark,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Container(
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: AppColors.pastelBlue,
                                  borderRadius: const BorderRadius.only(
                                    topLeft: Radius.circular(20),
                                    topRight: Radius.circular(20),
                                    bottomLeft: Radius.circular(20),
                                    bottomRight: Radius.circular(6),
                                  ),
                                ),
                                child: Text(
                                  _messages.first.text,
                                  style: const TextStyle(
                                    fontFamily: 'Cairo',
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.primaryDark,
                                    height: 1.45,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    }

                    final msg = _messages[index];
                    return Align(
                      alignment: msg.isUser ? Alignment.centerLeft : Alignment.centerRight,
                      child: Container(
                        constraints: BoxConstraints(maxWidth: r.width * 0.78),
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                        decoration: BoxDecoration(
                          color: msg.isUser ? AppColors.primaryDark : Colors.white,
                          borderRadius: BorderRadius.circular(18),
                          border: msg.isUser
                              ? null
                              : Border.all(color: AppColors.divider.withAlpha(140)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Flexible(
                              child: Text(
                                msg.text,
                                style: TextStyle(
                                  fontFamily: 'Cairo',
                                  fontSize: 13.5,
                                  color: msg.isUser ? Colors.white : AppColors.primaryDark,
                                  height: 1.45,
                                ),
                              ),
                            ),
                            if (!msg.isUser) ...[
                              const SizedBox(width: 6),
                              InkWell(
                                onTap: () => TtsService().speak(msg.text),
                                child: const Icon(
                                  Icons.volume_up_rounded,
                                  size: 18,
                                  color: AppColors.accent,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),

              // Quick Suggestions Chips
              Padding(
                padding: EdgeInsets.fromLTRB(
                  r.horizontalPadding,
                  4,
                  r.horizontalPadding,
                  8,
                ),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  alignment: WrapAlignment.start,
                  children: _suggestions.map((s) {
                    return ActionChip(
                      label: Text(
                        s,
                        style: const TextStyle(
                          fontFamily: 'Cairo',
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primaryDark,
                        ),
                      ),
                      backgroundColor: Colors.white,
                      side: BorderSide(color: AppColors.divider.withAlpha(180)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                      onPressed: () => _sendMessage(s),
                    );
                  }).toList(),
                ),
              ),

              // Input bar matching Screen 10
              Container(
                padding: EdgeInsets.fromLTRB(
                  r.horizontalPadding,
                  8,
                  r.horizontalPadding,
                  12,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primaryDark.withAlpha(12),
                      blurRadius: 10,
                      offset: const Offset(0, -2),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _controller,
                        onSubmitted: _sendMessage,
                        style: const TextStyle(fontFamily: 'Cairo', fontSize: 14),
                        decoration: InputDecoration(
                          hintText: 'اكتب رسالتك هنا...',
                          fillColor: AppColors.inputBg,
                          prefixIcon: const Icon(
                            Icons.mic_none_rounded,
                            color: AppColors.textMuted,
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 11,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(28),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Material(
                      color: AppColors.primaryDark,
                      shape: const CircleBorder(),
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: () => _sendMessage(_controller.text),
                        child: const Padding(
                          padding: EdgeInsets.all(13),
                          child: Icon(Icons.send_rounded, color: Colors.white, size: 20),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ChatMessage {
  final String text;
  final bool isUser;
  _ChatMessage({required this.text, required this.isUser});
}
