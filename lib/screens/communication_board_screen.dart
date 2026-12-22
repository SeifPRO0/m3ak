import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../services/tts_service.dart';

class CommunicationBoardScreen extends StatefulWidget {
  const CommunicationBoardScreen({super.key});

  @override
  State<CommunicationBoardScreen> createState() => _CommunicationBoardScreenState();
}

class _CommunicationBoardScreenState extends State<CommunicationBoardScreen> {
  int _selectedCategory = 0;
  final List<String> _selectedPhrases = [];

  @override
  void initState() {
    super.initState();
    TtsService().init();
  }

  static final List<_Category> _categories = [
    _Category('الأساسيات', Icons.star_rounded, [
      _CommItem('نعم', Icons.check_circle_outline, Colors.green),
      _CommItem('لا', Icons.cancel_outlined, Colors.red),
      _CommItem('من فضلك', Icons.favorite_rounded, Colors.pink),
      _CommItem('شكراً', Icons.thumb_up_rounded, Colors.blue),
      _CommItem('مرحباً', Icons.waving_hand, Colors.orange),
      _CommItem('مع السلامة', Icons.back_hand_rounded, Colors.teal),
      _CommItem('آسف', Icons.sentiment_dissatisfied, Colors.purple),
      _CommItem('ممتاز', Icons.celebration, Colors.amber),
    ]),
    _Category('المشاعر', Icons.emoji_emotions_rounded, [
      _CommItem('سعيد', Icons.sentiment_very_satisfied, Colors.amber),
      _CommItem('حزين', Icons.sentiment_very_dissatisfied, Colors.blue),
      _CommItem('خائف', Icons.sentiment_neutral_rounded, Colors.purple),
      _CommItem('غاضب', Icons.mood_bad, Colors.red),
      _CommItem('متعب', Icons.bedtime, Colors.indigo),
      _CommItem('مريض', Icons.local_hospital, Colors.red),
      _CommItem('جائع', Icons.restaurant, Colors.orange),
      _CommItem('عطشان', Icons.water_drop, Colors.cyan),
    ]),
    _Category('الأماكن', Icons.place_rounded, [
      _CommItem('البيت', Icons.home_rounded, Colors.brown),
      _CommItem('المدرسة', Icons.school_rounded, Colors.blue),
      _CommItem('المستشفى', Icons.local_hospital_rounded, Colors.red),
      _CommItem('السوق', Icons.store_rounded, Colors.green),
      _CommItem('المسجد', Icons.mosque_rounded, Colors.teal),
      _CommItem('الحديقة', Icons.park_rounded, Colors.green),
      _CommItem('المطعم', Icons.restaurant_rounded, Colors.orange),
      _CommItem('الصيدلية', Icons.local_pharmacy_rounded, Colors.red),
    ]),
    _Category('الاحتياجات', Icons.help_rounded, [
      _CommItem('أحتاج مساعدة', Icons.support_rounded, Colors.red),
      _CommItem('أريد الأكل', Icons.fastfood_rounded, Colors.orange),
      _CommItem('أريد الشرب', Icons.local_drink_rounded, Colors.blue),
      _CommItem('أريد النوم', Icons.hotel_rounded, Colors.indigo),
      _CommItem('أحتاج الحمام', Icons.bathroom_rounded, Colors.teal),
      _CommItem('أشعر بالألم', Icons.healing_rounded, Colors.red),
      _CommItem('اتصل بأهلي', Icons.phone_rounded, Colors.green),
      _CommItem('أريد الخروج', Icons.exit_to_app, Colors.purple),
    ]),
  ];

  @override
  Widget build(BuildContext context) {
    final currentCat = _categories[_selectedCategory];
    return Scaffold(
      appBar: AppBar(
        title: const Text('لوحة التواصل'),
        backgroundColor: AppColors.primaryDark,
        leading: Navigator.canPop(context)
            ? IconButton(icon: const Icon(Icons.arrow_forward_rounded), onPressed: () => Navigator.pop(context))
            : null,
      ),
      body: Column(
        children: [
          // Selected phrases display
          Container(
            width: double.infinity,
            constraints: const BoxConstraints(minHeight: 64),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            color: AppColors.primaryDark.withAlpha(12),
            child: _selectedPhrases.isEmpty
                ? const Center(
                    child: Text('اضغط على الصور لتكوين جملة...', style: TextStyle(color: AppColors.textSecondary, fontFamily: 'Cairo', fontSize: 15)),
                  )
                : Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: _selectedPhrases
                        .map((p) => Chip(
                              label: Text(p, style: const TextStyle(fontFamily: 'Cairo', fontWeight: FontWeight.w600)),
                              backgroundColor: AppColors.accent.withAlpha(30),
                              deleteIcon: const Icon(Icons.close, size: 18),
                              onDeleted: () => setState(() => _selectedPhrases.remove(p)),
                            ))
                        .toList(),
                  ),
          ),
          // Action buttons
          if (_selectedPhrases.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () {
                        final textToSpeak = _selectedPhrases.join(' ');
                        TtsService().speak(textToSpeak);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('🔊 $textToSpeak', style: const TextStyle(fontFamily: 'Cairo')),
                            backgroundColor: AppColors.accent,
                            duration: const Duration(seconds: 2),
                          ),
                        );
                      },
                      icon: const Icon(Icons.volume_up_rounded),
                      label: const Text('نطق الجملة'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  OutlinedButton(
                    onPressed: () => setState(() => _selectedPhrases.clear()),
                    child: const Text('مسح', style: TextStyle(fontFamily: 'Cairo')),
                  ),
                ],
              ),
            ),
          // Category tabs
          Container(
            height: 50,
            margin: const EdgeInsets.symmetric(vertical: 8),
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              itemCount: _categories.length,
              itemBuilder: (context, index) {
                final cat = _categories[index];
                final isSelected = _selectedCategory == index;
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: ChoiceChip(
                    label: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(cat.icon, size: 18, color: isSelected ? Colors.white : AppColors.textSecondary),
                        const SizedBox(width: 6),
                        Text(cat.name, style: TextStyle(fontFamily: 'Cairo', fontWeight: FontWeight.w600, color: isSelected ? Colors.white : AppColors.textSecondary)),
                      ],
                    ),
                    selected: isSelected,
                    selectedColor: AppColors.accent,
                    backgroundColor: Colors.white,
                    onSelected: (_) => setState(() => _selectedCategory = index),
                  ),
                );
              },
            ),
          ),
          // Grid
          Expanded(
            child: GridView.builder(
              padding: const EdgeInsets.all(16),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: MediaQuery.sizeOf(context).width >= 600
                    ? 6
                    : (MediaQuery.sizeOf(context).width < 360 ? 3 : 4),
                childAspectRatio: 0.85,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
              ),
              itemCount: currentCat.items.length,
              itemBuilder: (context, index) {
                final item = currentCat.items[index];
                return Material(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  elevation: 1.5,
                  shadowColor: item.color.withAlpha(51),
                  child: InkWell(
                    onTap: () {
                      setState(() => _selectedPhrases.add(item.label));
                      TtsService().speak(item.label);
                    },
                    borderRadius: BorderRadius.circular(14),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(color: item.color.withAlpha(30), shape: BoxShape.circle),
                          child: Icon(item.icon, color: item.color, size: 24),
                        ),
                        const SizedBox(height: 6),
                        Text(item.label, textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.textPrimary, fontFamily: 'Cairo'),
                          maxLines: 2, overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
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

class _Category {
  final String name;
  final IconData icon;
  final List<_CommItem> items;
  _Category(this.name, this.icon, this.items);
}

class _CommItem {
  final String label;
  final IconData icon;
  final Color color;
  _CommItem(this.label, this.icon, this.color);
}
