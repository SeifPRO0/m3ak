import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

class VisionAssistantScreen extends StatelessWidget {
  const VisionAssistantScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('مساعد الرؤية'),
        backgroundColor: AppColors.primaryDark,
        leading: IconButton(icon: const Icon(Icons.arrow_forward_rounded), onPressed: () => Navigator.pop(context)),
      ),
      body: Column(
        children: [
          // Camera preview placeholder
          Expanded(
            flex: 3,
            child: Container(
              width: double.infinity,
              margin: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.primaryDark.withAlpha(229),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: AppColors.accent.withAlpha(76), width: 2),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 80, height: 80,
                    decoration: BoxDecoration(color: AppColors.accent.withAlpha(51), shape: BoxShape.circle),
                    child: const Icon(Icons.camera_alt_rounded, size: 40, color: AppColors.accentLight),
                  ),
                  const SizedBox(height: 16),
                  Text('وجّه الكاميرا نحو ما تريد معرفته',
                    style: TextStyle(fontSize: 16, color: Colors.white.withAlpha(204), fontFamily: 'Cairo', fontWeight: FontWeight.w600)),
                  const SizedBox(height: 8),
                  Text('سيتم وصف ما تراه الكاميرا صوتياً',
                    style: TextStyle(fontSize: 13, color: Colors.white.withAlpha(127), fontFamily: 'Cairo')),
                ],
              ),
            ),
          ),
          // Results section
          Expanded(
            flex: 2,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
                boxShadow: [BoxShadow(color: Colors.black.withAlpha(12), blurRadius: 20, offset: const Offset(0, -4))],
              ),
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(color: AppColors.accent.withAlpha(25), borderRadius: BorderRadius.circular(10)),
                          child: const Icon(Icons.description_rounded, color: AppColors.accent, size: 22),
                        ),
                        const SizedBox(width: 10),
                        const Text('الوصف', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.textPrimary, fontFamily: 'Cairo')),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(color: AppColors.background, borderRadius: BorderRadius.circular(14)),
                      child: const Text(
                        'اضغط زر التصوير لبدء التعرف على المحيط. سيقوم التطبيق بوصف الأشياء والنصوص الموجودة أمامك بشكل صوتي.',
                        style: TextStyle(fontSize: 13, color: AppColors.textSecondary, fontFamily: 'Cairo', height: 1.5),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: SizedBox(
                            height: 50,
                            child: ElevatedButton.icon(
                              onPressed: () {},
                              icon: const Icon(Icons.camera_rounded, size: 22),
                              label: const Text('التقط صورة', style: TextStyle(fontSize: 15, fontFamily: 'Cairo', fontWeight: FontWeight.w700)),
                              style: ElevatedButton.styleFrom(backgroundColor: AppColors.accent, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Container(
                          height: 50, width: 50,
                          decoration: BoxDecoration(color: AppColors.primaryDark.withAlpha(25), borderRadius: BorderRadius.circular(14)),
                          child: IconButton(onPressed: () {}, icon: const Icon(Icons.flashlight_on_rounded, color: AppColors.primaryDark)),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
