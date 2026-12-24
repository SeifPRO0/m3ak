import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:open_filex/open_filex.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// خدمة التحديث المزدوج (APK + نموذج ONNX) مع أمان كامل للعمل دون اتصال.
class UpdateService {
  UpdateService({Dio? dio})
      : _dio = dio ??
            Dio(
              BaseOptions(
                connectTimeout: const Duration(seconds: 5),
                receiveTimeout: const Duration(seconds: 15),
              ),
            );

  static const String manifestUrl =
      'https://raw.githubusercontent.com/SeifPRO0/m3ak/main/version.json';
  static const String _modelVersionKey = 'model_version';
  static const String _modelFileName = 'dynamic_model.onnx';
  static const String _metaFileName = 'model_meta.json';
  static const String _apkFileName = 'ma3ak_update.apk';

  final Dio _dio;

  /// جلب ملف version.json من GitHub. عند أي خطأ شبكة أو تحليل يرجع null بصمت.
  Future<Map<String, dynamic>?> fetchManifest() async {
    try {
      final response = await _dio.get<dynamic>(
        manifestUrl,
        options: Options(
          responseType: ResponseType.plain,
          sendTimeout: const Duration(seconds: 5),
          receiveTimeout: const Duration(seconds: 15),
        ),
      );

      final data = response.data;
      if (data is Map<String, dynamic>) {
        return data;
      }
      if (data is String && data.trim().isNotEmpty) {
        final decoded = jsonDecode(data);
        if (decoded is Map<String, dynamic>) {
          return decoded;
        }
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  /// التحقق مما إذا كان هناك إصدار APK أحدث من المثبّت حالياً.
  Future<bool> hasAppUpdate(Map<String, dynamic> manifest) async {
    try {
      final rawBuild = manifest['build_number'];
      final remoteBuild = rawBuild is num
          ? rawBuild.toInt()
          : int.tryParse(rawBuild?.toString() ?? '');
      if (remoteBuild == null) {
        return false;
      }

      final packageInfo = await PackageInfo.fromPlatform();
      final currentBuild = int.tryParse(packageInfo.buildNumber) ?? 0;
      return remoteBuild > currentBuild;
    } catch (_) {
      return false;
    }
  }

  /// تنزيل ملف APK إلى مجلد مؤقت ثم فتح مثبّت النظام وإرجاع نتيجة الفتح.
  Future<OpenResult> downloadAndInstallApk(
    String apkUrl,
    void Function(double progress) onProgress,
  ) async {
    final tempDir = await getTemporaryDirectory();
    final apkPath = '${tempDir.path}${Platform.pathSeparator}$_apkFileName';
    final apkFile = File(apkPath);

    if (await apkFile.exists()) {
      await apkFile.delete();
    }

    await _dio.download(
      apkUrl,
      apkPath,
      options: Options(
        receiveTimeout: const Duration(minutes: 5),
      ),
      onReceiveProgress: (received, total) {
        if (total > 0) {
          onProgress((received / total).clamp(0.0, 1.0));
        }
      },
    );

    if (!await apkFile.exists() || await apkFile.length() == 0) {
      return OpenResult(
        type: ResultType.error,
        message: 'تعذّر التحقق من ملف التحديث بعد تنزيله.',
      );
    }

    return OpenFilex.open(apkPath);
  }

  /// تحديث نموذج ONNX (وملف model_meta.json إن وُجد) في الخلفية بشكل ذري.
  /// يرجع `true` فقط عند اكتمال تنزيل وحفظ إصدار جديد بنجاح.
  Future<bool> updateModelIfNeeded(Map<String, dynamic> manifest) async {
    File? onnxTmpFile;
    File? metaTmpFile;

    try {
      final model = manifest['model'];
      if (model is! Map<String, dynamic>) {
        return false;
      }

      final remoteVersion = (model['version'] as num?)?.toInt();
      final onnxUrl = (model['onnx_url'] as String?)?.trim();
      final labelsUrl = (model['labels_url'] as String?)?.trim();

      if (remoteVersion == null || onnxUrl == null || onnxUrl.isEmpty) {
        return false;
      }

      final prefs = await SharedPreferences.getInstance();
      final currentVersion = prefs.getInt(_modelVersionKey) ?? 0;
      if (remoteVersion <= currentVersion) {
        return false;
      }

      final docsDir = await getApplicationDocumentsDirectory();
      final sep = Platform.pathSeparator;
      final onnxFinalPath = '${docsDir.path}$sep$_modelFileName';
      final onnxTmpPath = '$onnxFinalPath.tmp';
      onnxTmpFile = File(onnxTmpPath);

      if (await onnxTmpFile.exists()) {
        await onnxTmpFile.delete();
      }

      await _dio.download(
        onnxUrl,
        onnxTmpPath,
        options: Options(receiveTimeout: const Duration(minutes: 5)),
      );

      if (!await onnxTmpFile.exists() || await onnxTmpFile.length() == 0) {
        await _safeDelete(onnxTmpFile);
        return false;
      }

      final hasLabelsUrl = labelsUrl != null && labelsUrl.isNotEmpty;
      String? metaFinalPath;
      if (hasLabelsUrl) {
        metaFinalPath = '${docsDir.path}$sep$_metaFileName';
        final metaTmpPath = '$metaFinalPath.tmp';
        metaTmpFile = File(metaTmpPath);

        if (await metaTmpFile.exists()) {
          await metaTmpFile.delete();
        }

        await _dio.download(
          labelsUrl,
          metaTmpPath,
          options: Options(receiveTimeout: const Duration(minutes: 2)),
        );

        if (!await metaTmpFile.exists() || await metaTmpFile.length() == 0) {
          await _safeDelete(onnxTmpFile);
          await _safeDelete(metaTmpFile);
          return false;
        }
      }

      await onnxTmpFile.rename(onnxFinalPath);
      if (hasLabelsUrl && metaTmpFile != null && metaFinalPath != null) {
        await metaTmpFile.rename(metaFinalPath);
      }

      await prefs.setInt(_modelVersionKey, remoteVersion);
      return true;
    } catch (_) {
      await _safeDelete(onnxTmpFile);
      await _safeDelete(metaTmpFile);
      return false;
    }
  }

  /// مسار نموذج ONNX المنزّل محلياً إن وُجد وكان غير فارغ، وإلا null.
  static Future<String?> getDownloadedModelPath() =>
      _getDownloadedFilePath(_modelFileName);

  /// مسار ملف model_meta.json المنزّل محلياً إن وُجد وكان غير فارغ، وإلا null.
  static Future<String?> getDownloadedMetaPath() =>
      _getDownloadedFilePath(_metaFileName);

  static Future<String?> _getDownloadedFilePath(String fileName) async {
    try {
      final docsDir = await getApplicationDocumentsDirectory();
      final path = '${docsDir.path}${Platform.pathSeparator}$fileName';
      final file = File(path);
      if (await file.exists() && await file.length() > 0) {
        return path;
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  static Future<void> _safeDelete(File? file) async {
    try {
      if (file != null && await file.exists()) {
        await file.delete();
      }
    } catch (_) {
      // Ignore cleanup errors silently.
    }
  }
}
