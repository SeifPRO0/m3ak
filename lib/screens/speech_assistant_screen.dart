import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../services/tts_service.dart';

class SpeechAssistantScreen extends StatefulWidget {
  const SpeechAssistantScreen({super.key});

  @override
  State<SpeechAssistantScreen> createState() => _SpeechAssistantScreenState();
}

class _SpeechAssistantScreenState extends State<SpeechAssistantScreen> {
  final TextEditingController _controller = TextEditingController();
  final List<_SpokenPhrase> _history = [];

  final List<String> _quickPhrases = [
    'مرحباً، كيف حالك؟',
    'أنا بحاجة للمساعدة',
    'شكراً جزيلاً',
    'أين أجد...؟',
    'هل يمكنك مساعدتي؟',
    'أريد الذهاب إلى...',
  ];

  @override
  void initState() {
    super.initState();
    TtsService().init();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _speak(String text) {
    if (text.trim().isEmpty) return;
    setState(() {
      _history.insert(0, _SpokenPhrase(text, DateTime.now()));
      _controller.clear();
    });
    TtsService().speak(text);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('🔊 $text', style: const TextStyle(fontFamily: 'Cairo')),
        backgroundColor: AppColors.accent,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('مساعد النطق'),
        backgroundColor: AppColors.primaryDark,
        leading: IconButton(icon: const Icon(Icons.arrow_forward_rounded), onPressed: () => Navigator.pop(context)),
      ),
      body: Column(
        children: [
          // Input section
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [BoxShadow(color: Colors.black.withAlpha(12), blurRadius: 10, offset: const Offset(0, 4))],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('اكتب ما تريد قوله', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.textPrimary, fontFamily: 'Cairo')),
                const SizedBox(height: 12),
                TextField(
                  controller: _controller,
                  maxLines: 3,
                  decoration: InputDecoration(
                    hintText: 'اكتب النص هنا...',
                    hintStyle: const TextStyle(fontFamily: 'Cairo'),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  style: const TextStyle(fontFamily: 'Cairo', fontSize: 16),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton.icon(
                    onPressed: () => _speak(_controller.text),
                    icon: const Icon(Icons.volume_up_rounded, size: 26),
                    label: const Text('تحدث الآن', style: TextStyle(fontSize: 18, fontFamily: 'Cairo')),
                    style: ElevatedButton.styleFrom(backgroundColor: AppColors.accent, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                  ),
                ),
              ],
            ),
          ),
          // Quick phrases
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
            child: Row(
              children: const [
                Icon(Icons.flash_on_rounded, color: AppColors.accent, size: 20),
                SizedBox(width: 6),
                Text('عبارات سريعة', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.textPrimary, fontFamily: 'Cairo')),
              ],
            ),
          ),
          SizedBox(
            height: 44,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: _quickPhrases.length,
              itemBuilder: (context, index) {
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: ActionChip(
                    label: Text(_quickPhrases[index], style: const TextStyle(fontFamily: 'Cairo', fontWeight: FontWeight.w600, fontSize: 13)),
                    backgroundColor: AppColors.accent.withAlpha(25),
                    onPressed: () => _speak(_quickPhrases[index]),
                  ),
                );
              },
            ),
          ),
          // History
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
            child: Row(
              children: const [
                Icon(Icons.history_rounded, color: AppColors.textSecondary, size: 20),
                SizedBox(width: 6),
                Text('السجل', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.textPrimary, fontFamily: 'Cairo')),
              ],
            ),
          ),
          Expanded(
            child: _history.isEmpty
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.history_rounded, size: 48, color: AppColors.textSecondary.withAlpha(76)),
                        const SizedBox(height: 8),
                        Text('لم يتم نطق أي عبارة بعد', style: TextStyle(fontFamily: 'Cairo', color: AppColors.textSecondary.withAlpha(153))),
                      ],
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: _history.length,
                    itemBuilder: (context, index) {
                      final phrase = _history[index];
                      return Card(
                        margin: const EdgeInsets.symmetric(vertical: 4),
                        child: ListTile(
                          leading: Container(
                            width: 40, height: 40,
                            decoration: BoxDecoration(color: AppColors.accent.withAlpha(30), borderRadius: BorderRadius.circular(10)),
                            child: const Icon(Icons.volume_up_rounded, color: AppColors.accent, size: 20),
                          ),
                          title: Text(phrase.text, style: const TextStyle(fontFamily: 'Cairo', fontWeight: FontWeight.w600)),
                          subtitle: Text('${phrase.time.hour}:${phrase.time.minute.toString().padLeft(2, '0')}',
                            style: const TextStyle(fontFamily: 'Cairo', fontSize: 12, color: AppColors.textSecondary)),
                          trailing: IconButton(icon: const Icon(Icons.replay_rounded, color: AppColors.accent), onPressed: () => _speak(phrase.text)),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _SpokenPhrase {
  final String text;
  final DateTime time;
  _SpokenPhrase(this.text, this.time);
}
