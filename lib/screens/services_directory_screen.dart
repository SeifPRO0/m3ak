import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../utils/responsive.dart';
import '../widgets/service_card.dart';

/// Screen 12: Services Directory (دليل الخدمات) matching the reference design.
class ServicesDirectoryScreen extends StatefulWidget {
  const ServicesDirectoryScreen({super.key});

  @override
  State<ServicesDirectoryScreen> createState() => _ServicesDirectoryScreenState();
}

class _ServicesDirectoryScreenState extends State<ServicesDirectoryScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  static const List<_ServiceCenter> _centers = [
    _ServiceCenter(
      name: 'مركز التأهيل الشامل',
      area: 'المدينة - حي السلام',
      rating: 4.8,
      phone: '0100-123-4567',
      icon: Icons.local_hospital_rounded,
      color: AppColors.pastelBlueAccent,
    ),
    _ServiceCenter(
      name: 'أكاديمية النور للتخاطب',
      area: 'وسط المدينة',
      rating: 4.6,
      phone: '0100-987-6543',
      icon: Icons.record_voice_over_rounded,
      color: AppColors.pastelPurpleAccent,
    ),
    _ServiceCenter(
      name: 'مركز الأمل للتوحد',
      area: 'الحي الرابع',
      rating: 4.9,
      phone: '0100-456-7890',
      icon: Icons.extension_rounded,
      color: AppColors.pastelGreenAccent,
    ),
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final r = Responsive(context);
    final filtered = _query.isEmpty
        ? _centers
        : _centers
            .where((c) => c.name.contains(_query) || c.area.contains(_query))
            .toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Responsive.constrain(
          child: Column(
            children: [
              const SanadScreenHeader(
                title: 'دليل الخدمات',
                titleIcon: Icons.location_on_rounded,
                titleIconColor: AppColors.pastelBlueAccent,
                subtitle: 'ابحث عن المراكز والخدمات المناسبة لك',
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(
                  r.horizontalPadding,
                  4,
                  r.horizontalPadding,
                  12,
                ),
                child: TextField(
                  controller: _searchController,
                  onChanged: (v) => setState(() => _query = v.trim()),
                  decoration: const InputDecoration(
                    hintText: 'ابحث عن خدمة أو منطقة...',
                    prefixIcon: Icon(Icons.search_rounded, color: AppColors.textMuted),
                  ),
                ),
              ),
              // Stylized map preview card matching Screen 12
              Padding(
                padding: EdgeInsets.symmetric(horizontal: r.horizontalPadding),
                child: Container(
                  height: r.isCompact ? 150 : 185,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE5EEF8),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: Colors.white, width: 2),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(22),
                    child: Stack(
                      children: [
                        CustomPaint(
                          size: Size.infinite,
                          painter: _MapGridPainter(),
                        ),
                        const Positioned(
                          top: 34,
                          right: 68,
                          child: _MapPin(color: AppColors.purple),
                        ),
                        const Positioned(
                          top: 62,
                          left: 74,
                          child: _MapPin(color: AppColors.primaryDark),
                        ),
                        const Positioned(
                          bottom: 42,
                          right: 120,
                          child: _MapPin(color: AppColors.pastelBlueAccent),
                        ),
                        const Positioned(
                          bottom: 24,
                          left: 44,
                          child: _MapPin(color: AppColors.accentDark),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              // Centers list
              Expanded(
                child: ListView.separated(
                  padding: EdgeInsets.fromLTRB(
                    r.horizontalPadding,
                    0,
                    r.horizontalPadding,
                    20,
                  ),
                  itemCount: filtered.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final c = filtered[index];
                    return Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: AppColors.divider.withAlpha(140)),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 52,
                            height: 52,
                            decoration: BoxDecoration(
                              color: c.color.withAlpha(28),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Icon(c.icon, color: c.color, size: 28),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  c.name,
                                  style: const TextStyle(
                                    fontFamily: 'Cairo',
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.primaryDark,
                                  ),
                                ),
                                Text(
                                  c.area,
                                  style: const TextStyle(
                                    fontFamily: 'Cairo',
                                    fontSize: 12,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    const Icon(Icons.star_rounded,
                                        color: AppColors.warning, size: 17),
                                    const SizedBox(width: 3),
                                    Text(
                                      c.rating.toString(),
                                      style: const TextStyle(
                                        fontFamily: 'Cairo',
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.primaryDark,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          ElevatedButton.icon(
                            onPressed: () {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'الاتصال بـ ${c.name}: ${c.phone}',
                                    style: const TextStyle(fontFamily: 'Cairo'),
                                  ),
                                  backgroundColor: AppColors.primaryDark,
                                ),
                              );
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.pastelBlueAccent,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 9,
                              ),
                              minimumSize: Size.zero,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(20),
                              ),
                            ),
                            icon: const Icon(Icons.phone_rounded, size: 16),
                            label: const Text(
                              'اتصال',
                              style: TextStyle(fontFamily: 'Cairo', fontSize: 12.5),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MapPin extends StatelessWidget {
  final Color color;
  const _MapPin({required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 2),
        boxShadow: [
          BoxShadow(
            color: color.withAlpha(80),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: const Icon(Icons.location_on_rounded, color: Colors.white, size: 16),
    );
  }
}

class _MapGridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final roadPaint = Paint()
      ..color = Colors.white
      ..strokeWidth = 7
      ..style = PaintingStyle.stroke;

    final minorPaint = Paint()
      ..color = Colors.white.withAlpha(180)
      ..strokeWidth = 3;

    // Stylized roads
    canvas.drawLine(
      Offset(0, size.height * 0.35),
      Offset(size.width, size.height * 0.55),
      roadPaint,
    );
    canvas.drawLine(
      Offset(size.width * 0.32, 0),
      Offset(size.width * 0.58, size.height),
      roadPaint,
    );
    canvas.drawLine(
      Offset(size.width * 0.72, 0),
      Offset(size.width * 0.62, size.height),
      minorPaint,
    );
    canvas.drawLine(
      Offset(0, size.height * 0.72),
      Offset(size.width, size.height * 0.62),
      minorPaint,
    );

    // Park blocks
    final parkPaint = Paint()..color = const Color(0xFFCDE9D7).withAlpha(160);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(size.width * 0.08, size.height * 0.12, 62, 42),
        const Radius.circular(10),
      ),
      parkPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(size.width * 0.68, size.height * 0.56, 78, 48),
        const Radius.circular(12),
      ),
      parkPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _ServiceCenter {
  final String name;
  final String area;
  final double rating;
  final String phone;
  final IconData icon;
  final Color color;

  const _ServiceCenter({
    required this.name,
    required this.area,
    required this.rating,
    required this.phone,
    required this.icon,
    required this.color,
  });
}
