import 'package:flutter/material.dart';
import 'package:open_filex/open_filex.dart';

import '../services/update_service.dart';
import '../theme/app_colors.dart';

/// تنفيذ فحص التحديثات (تطبيق + نموذج ذكاء اصطناعي).
/// عند `silent == true` لا تظهر أي رسائل عند انقطاع الإنترنت أو عدم وجود تحديث.
Future<void> checkForAppAndModelUpdates(
  BuildContext context, {
  bool silent = true,
  UpdateService? updateService,
}) async {
  final service = updateService ?? UpdateService();
  final messenger = ScaffoldMessenger.maybeOf(context);
  final manifest = await service.fetchManifest(bypassCache: !silent);

  if (manifest == null) {
    if (!silent && context.mounted) {
      messenger?.showSnackBar(
        const SnackBar(
          content: Text(
            'تعذّر الاتصال بخادم التحديثات. تأكد من الاتصال بالإنترنت.',
            style: TextStyle(fontFamily: 'Cairo'),
          ),
        ),
      );
    }
    return;
  }

  final hasApkUpdate = await service.hasAppUpdate(manifest);
  if (hasApkUpdate) {
    if (context.mounted) {
      await showAppUpdateDialog(
        context,
        manifest: manifest,
        updateService: service,
      );
    }
    // عدم تنزيل نموذج جديد أثناء وجود تحديث تطبيق معلق أو إجباري.
    return;
  }

  if (!silent && context.mounted) {
    messenger?.showSnackBar(
      const SnackBar(
        content: Text(
          'أنت تستخدم أحدث إصدار من التطبيق.',
          style: TextStyle(fontFamily: 'Cairo'),
        ),
      ),
    );
  }

  // تحديث نموذج ONNX في الخلفية دون تعطيل واجهة الإعدادات أو مؤشر التحميل.
  service.updateModelIfNeeded(manifest).then((modelUpdated) {
    if (modelUpdated && messenger != null && messenger.mounted) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text(
            'تم تحديث نموذج الترجمة بنجاح إلى أحدث إصدار.',
            style: TextStyle(fontFamily: 'Cairo'),
          ),
        ),
      );
    }
  });
}

/// عرض حوار تحديث التطبيق باللغة العربية (RTL) مع شريط تقدم أثناء التنزيل.
Future<void> showAppUpdateDialog(
  BuildContext context, {
  required Map<String, dynamic> manifest,
  required UpdateService updateService,
}) {
  final forceUpdate = manifest['force_update'] == true;
  return showDialog<void>(
    context: context,
    barrierDismissible: !forceUpdate,
    builder: (dialogContext) => _AppUpdateDialog(
      manifest: manifest,
      forceUpdate: forceUpdate,
      updateService: updateService,
    ),
  );
}

class _AppUpdateDialog extends StatefulWidget {
  const _AppUpdateDialog({
    required this.manifest,
    required this.forceUpdate,
    required this.updateService,
  });

  final Map<String, dynamic> manifest;
  final bool forceUpdate;
  final UpdateService updateService;

  @override
  State<_AppUpdateDialog> createState() => _AppUpdateDialogState();
}

class _AppUpdateDialogState extends State<_AppUpdateDialog> {
  bool _isDownloading = false;
  double _progress = 0.0;
  String? _errorMessage;

  Future<void> _startDownload() async {
    final apkUrl = (widget.manifest['apk_url'] as String?)?.trim() ?? '';
    if (apkUrl.isEmpty) {
      setState(() {
        _errorMessage = 'رابط التحديث غير متوفر حالياً.';
      });
      return;
    }

    setState(() {
      _isDownloading = true;
      _progress = 0.0;
      _errorMessage = null;
    });

    try {
      final result = await widget.updateService.downloadAndInstallApk(
        apkUrl,
        (progress) {
          if (mounted) {
            setState(() => _progress = progress);
          }
        },
      );

      if (!mounted) {
        return;
      }

      if (result.type == ResultType.done) {
        if (!widget.forceUpdate) {
          Navigator.of(context).pop();
        } else {
          setState(() => _isDownloading = false);
        }
      } else {
        setState(() {
          _isDownloading = false;
          _errorMessage = _mapOpenResultError(result);
        });
      }
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _isDownloading = false;
        _errorMessage = 'تعذّر تنزيل التحديث. يرجى المحاولة لاحقاً.';
      });
    }
  }

  String _mapOpenResultError(OpenResult result) {
    switch (result.type) {
      case ResultType.permissionDenied:
        return 'يرجى السماح بصلاحية تثبيت التطبيقات من مصادر غير معروفة.';
      case ResultType.fileNotFound:
        return 'لم يتم العثور على ملف التحديث.';
      case ResultType.noAppToOpen:
        return 'لا يوجد مثبّت حزم متاح لفتح ملف التحديث.';
      case ResultType.error:
      case ResultType.done:
        return result.message.isNotEmpty
            ? result.message
            : 'تعذّر فتح ملف التحديث.';
    }
  }

  @override
  Widget build(BuildContext context) {
    final versionName =
        (widget.manifest['version_name'] as String?)?.trim() ?? '';
    final notes = (widget.manifest['notes'] as String?)?.trim() ?? '';

    return PopScope(
      canPop: !widget.forceUpdate && !_isDownloading,
      child: Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: const Row(
            children: [
              Icon(Icons.system_update_rounded, color: AppColors.accent),
              SizedBox(width: 8),
              Text(
                'تحديث جديد متاح',
                style: TextStyle(
                  fontFamily: 'Cairo',
                  fontWeight: FontWeight.w800,
                  fontSize: 18,
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (versionName.isNotEmpty)
                Text(
                  'الإصدار: $versionName',
                  style: const TextStyle(
                    fontFamily: 'Cairo',
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                    color: AppColors.primaryDark,
                  ),
                ),
              if (notes.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  notes,
                  style: const TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 14,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
              if (_isDownloading) ...[
                const SizedBox(height: 16),
                LinearProgressIndicator(
                  value: _progress > 0 ? _progress : null,
                  color: AppColors.accent,
                  backgroundColor: AppColors.accent.withAlpha(40),
                ),
                const SizedBox(height: 8),
                Text(
                  _progress > 0
                      ? 'جارٍ التنزيل... ${(_progress * 100).toStringAsFixed(0)}%'
                      : 'جارٍ بدء التنزيل...',
                  style: const TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
              if (_errorMessage != null) ...[
                const SizedBox(height: 12),
                Text(
                  _errorMessage!,
                  style: const TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 13,
                    color: Colors.red,
                  ),
                ),
              ],
            ],
          ),
          actions: [
            if (!widget.forceUpdate)
              TextButton(
                onPressed: _isDownloading
                    ? null
                    : () => Navigator.of(context).pop(),
                child: const Text(
                  'لاحقاً',
                  style: TextStyle(fontFamily: 'Cairo'),
                ),
              ),
            ElevatedButton(
              onPressed: _isDownloading ? null : _startDownload,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.accent,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text(
                'تحديث الآن',
                style: TextStyle(
                  fontFamily: 'Cairo',
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
