import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:camera/camera.dart';
import 'package:tflite_flutter/tflite_flutter.dart';
import 'package:flutter_tts/flutter_tts.dart';
import '../theme/app_colors.dart';
import '../services/settings_manager.dart';
import '../services/tts_service.dart';
import '../services/dynamic_translation/dynamic_translation_models.dart';
import '../services/dynamic_translation/dynamic_translation_service.dart';

enum SignRecognitionMode {
  alphabet,     // Static alphabet recognition (الحروف الثابتة)
  dynamicWords, // Sequence dynamic words recognition (الكلمات الحركية)
}

class SignLanguageCameraScreen extends StatefulWidget {
  final AppSettings? settings;
  const SignLanguageCameraScreen({super.key, this.settings});

  @override
  State<SignLanguageCameraScreen> createState() => _SignLanguageCameraScreenState();
}

class _SignLanguageCameraScreenState extends State<SignLanguageCameraScreen> {
  CameraController? _cameraController;
  List<CameraDescription> _cameras = [];
  int _selectedCameraIndex = 0;

  String _currentSentence = "";
  String _debugStatus = "جاري تهيئة النظام...";
  bool _isCameraReady = false;
  bool _isBusy = false;
  DateTime _lastFrameTime = DateTime.now();

  Interpreter? _interpreter;
  final FlutterTts _flutterTts = FlutterTts();
  static const MethodChannel _platform = MethodChannel('mediapipe_hand');

  late AppSettings _settings;

  // ── Recognition Mode: Alphabet vs Dynamic Words ──
  SignRecognitionMode _recognitionMode = SignRecognitionMode.dynamicWords;

  // ── Dynamic Translation Service ──
  late final DynamicTranslationService _dynamicService;
  DynamicPredictionResult? _lastDynamicResult;

  // Sign detection parameters from Arabic Sign Language Model (Alphabet Mode)
  static const int handGoneFrames = 20;
  static const double emaAlpha = 0.3;

  String _currentState = "MOVING";
  int _stableCounter = 0;
  List<double>? _lastHandShape;
  int _handGoneCounter = 0;
  double _smoothedDistance = 0.0;
  String _lastPredictedLetter = "";
  bool _spaceAdded = false;
  List<List<double>> _currentHands = [];

  static const List<String> labels = [
    "أ", "ال", "ب", "ة", "ت", "ث", "ج", "ح", "خ", "د",
    "ذ", "ر", "ز", "س", "ش", "ص", "ض", "ط", "ظ", "ع",
    "غ", "ف", "ق", "ك", "ل", "لا", "م", "ن", "هـ", "و", "ي"
  ];

  static const List<double> scalerMean = [
    0.44323240258325153, 0.7373397234890552, 4.281831895373044e-07, 0.5508517339852428, 0.6612059994757292, -0.04738079819027164, 0.6127256913003946, 0.5543237971539207, -0.07657821165590888, 0.6230260664824708, 0.47390455574205737, -0.10733442996156793, 0.6120591847859262, 0.4268166833356245, -0.13415350010773933, 0.5064699172826544, 0.4328860728548846, -0.044889163025152654, 0.5451476053994027, 0.3515403026311545, -0.10699777627114611, 0.5747950124630076, 0.3317282579540587, -0.14556603980142155, 0.5937090614713892, 0.31976609888365193, -0.1666760241703431, 0.4348511433780803, 0.44845714496387373, -0.056515196999313226, 0.5021235613525687, 0.38252992080821197, -0.129049205105761, 0.5497834516563457, 0.41080773629664097, -0.15510941453006952, 0.5739622589226193, 0.4241187745326882, -0.16038463429771913, 0.378186482148195, 0.4866319720905061, -0.0757547555951538, 0.44736284452717506, 0.44848572293836353, -0.15067857060838533, 0.47996217610884456, 0.49823584665383136, -0.14902908562176062, 0.485175856505503, 0.5214623851363895, -0.13082560141108152, 0.33090778252019293, 0.5388557257447621, -0.09942959761287416, 0.3876026432572365, 0.5030963911319367, -0.1489838626310367, 0.41529417295601123, 0.5240820415124178, -0.140067893923841, 0.41826280941547667, 0.5310071277798487, -0.12242933971756477
  ];

  static const List<double> scalerScale = [
    0.1434039336822038, 0.11394195112234844, 1.016862023237553e-06, 0.13582046385759325, 0.10079877631703023, 0.050008798989503396, 0.12499543753731841, 0.09504405159002656, 0.06974639246234053, 0.11427654440548128, 0.10597953607104565, 0.08405856813979667, 0.14000748296234167, 0.13095285252676273, 0.09996304693387179, 0.11949564641124798, 0.0790228341134506, 0.07924832480481253, 0.12196813500421659, 0.07695484717120014, 0.09953978213774008, 0.13129867421844807, 0.09479549886918137, 0.10810651622373725, 0.14881838442040657, 0.12684855612403056, 0.11385658210791007, 0.0969420277875855, 0.08597206633645427, 0.0714924338381226, 0.08798372712205613, 0.10175477595268972, 0.09387525001261422, 0.10877077922602536, 0.1323082761321768, 0.09418734582570087, 0.13766061188620876, 0.16479715479025117, 0.09461781524423826, 0.08762787885490175, 0.10188492761469109, 0.06942287275082658, 0.09848227729472057, 0.11012204284320927, 0.08705780904959788, 0.10348121269945608, 0.12851613086861755, 0.07917705003248365, 0.11454475251317758, 0.1548560580455693, 0.07798709225580738, 0.10138748766588854, 0.11762899315152338, 0.07579594303663424, 0.1245314149257595, 0.12217738686069445, 0.08552575203372927, 0.13095468376131025, 0.1370906933735469, 0.08141606410295842, 0.13864676581155097, 0.1605851270020338, 0.08185649252455954
  ];

  @override
  void initState() {
    super.initState();
    _settings = widget.settings ?? AppSettings();

    // Initialize Dynamic Translation Service
    _dynamicService = DynamicTranslationService(
      targetWindowFrames: _settings.dynamicWindowFrames,
      triggerMode: _settings.dynamicTriggerMode == 'auto'
          ? DynamicTriggerMode.autoMotion
          : DynamicTriggerMode.manual,
    );
    _dynamicService.onWordRecognized = _handleDynamicWordRecognized;
    _dynamicService.onError = (message) {
      if (mounted && _recognitionMode == SignRecognitionMode.dynamicWords) {
        setState(() => _debugStatus = message);
      }
    };

    _initAll();
  }

  Future<void> _initAll() async {
    await _initTTS();
    await _loadModel();
    await _dynamicService.initialize();
    await _initCamera();
    try {
      final status = await _platform.invokeMethod('checkStatus');
      if (status != "READY" && mounted) {
        setState(() => _debugStatus = "MediaPipe: $status");
      }
    } catch (e) {
      if (mounted) setState(() => _debugStatus = "قناة الاتصال: $e");
    }
  }

  Future<void> _initTTS() async {
    try {
      await TtsService().init();
      await _flutterTts.setLanguage("ar-SA");
      await _flutterTts.setPitch(_settings.speechPitch);
      await _flutterTts.setSpeechRate(_settings.speechRate);
    } catch (_) {}
  }

  Future<void> _loadModel() async {
    try {
      final modelData = await rootBundle.load('assets/asl_model_mobile.tflite');
      final Uint8List modelBytes = modelData.buffer.asUint8List();
      final options = InterpreterOptions();
      _interpreter = Interpreter.fromBuffer(modelBytes, options: options);
      if (mounted) {
        setState(() => _debugStatus = "النموذج جاهز للترجمة");
      }
    } catch (e) {
      if (mounted) {
        setState(() => _debugStatus = "نموذج الذكاء الاصطناعي قيد التجهيز");
      }
    }
  }

  Future<void> _initCamera() async {
    try {
      _cameras = await availableCameras();
      if (_cameras.isEmpty) {
        setState(() => _debugStatus = "لا توجد كاميرا متاحة على هذا الجهاز");
        return;
      }

      final frontIndex = _cameras.indexWhere(
        (c) => c.lensDirection == CameraLensDirection.front,
      );
      _selectedCameraIndex = frontIndex != -1 ? frontIndex : 0;

      await _startCameraStream(_cameras[_selectedCameraIndex]);
    } catch (e) {
      if (mounted) {
        setState(() => _debugStatus = "خطأ في تشغيل الكاميرا: $e");
      }
    }
  }

  Future<void> _startCameraStream(CameraDescription camera) async {
    _cameraController = CameraController(
      camera,
      ResolutionPreset.low,
      enableAudio: false,
      imageFormatGroup: Platform.isAndroid ? ImageFormatGroup.yuv420 : ImageFormatGroup.bgra8888,
    );

    await _cameraController!.initialize();
    if (!mounted) return;

    setState(() => _isCameraReady = true);

    _cameraController!.startImageStream((image) {
      if (!_isBusy) {
        if (DateTime.now().difference(_lastFrameTime).inMilliseconds > 45) {
          _isBusy = true;
          _lastFrameTime = DateTime.now();
          _processFrame(image);
        }
      }
    });
  }

  Future<void> _toggleCamera() async {
    if (_cameras.length < 2) return;
    setState(() {
      _isCameraReady = false;
      _selectedCameraIndex = (_selectedCameraIndex + 1) % _cameras.length;
    });
    await _cameraController?.dispose();
    await _startCameraStream(_cameras[_selectedCameraIndex]);
  }

  Future<void> _processFrame(CameraImage image) async {
    try {
      final List<Uint8List> planes = image.planes.map((p) => p.bytes).toList();
      final bool isFront = _cameras.isNotEmpty &&
          _cameras[_selectedCameraIndex].lensDirection == CameraLensDirection.front;
      // The channel now returns a list of hands, each hand is a flat list of 63 float values.
      // The channel now returns a list of hands, each hand is a flat list of 63 float values.
      final List<dynamic>? handsRaw = await _platform.invokeMethod('detectHand', {
        'planes': planes,
        'width': image.width,
        'height': image.height,
        'isFrontCamera': isFront,
      });

      // Extract left and right hand raw lists (handles both List<List<num>> and legacy flat List<num>).
      List<dynamic>? leftRaw;
      List<dynamic>? rightRaw;
      if (handsRaw != null && handsRaw.isNotEmpty) {
        if (handsRaw.first is List) {
          final first = handsRaw[0] as List<dynamic>;
          if (first.length >= 63) leftRaw = first;
          if (handsRaw.length > 1 && handsRaw[1] is List) {
            final second = handsRaw[1] as List<dynamic>;
            if (second.length >= 63) rightRaw = second;
          }
        } else if (handsRaw.first is num && handsRaw.length >= 63) {
          leftRaw = handsRaw.sublist(0, 63);
          if (handsRaw.length >= 126) {
            rightRaw = handsRaw.sublist(63, 126);
          }
        }
      }

      // Update UI skeleton overlay for all detected hands (1 or 2 hands).
      final List<List<double>> detectedHands = [
        if (leftRaw != null) leftRaw.map((e) => (e as num).toDouble()).toList(),
        if (rightRaw != null) rightRaw.map((e) => (e as num).toDouble()).toList(),
      ];
      if (mounted) {
        setState(() {
          _currentHands = detectedHands;
        });
      }

      // For UI preview we keep the first available hand (used by the static alphabet mode).
      final List<dynamic>? previewHand = leftRaw ?? rightRaw;

      // ──────────────────────────────────────────────────────────
      // 1. DYNAMIC WORDS RECOGNITION MODE (Sequence Recognition)
      // ──────────────────────────────────────────────────────────
      if (_recognitionMode == SignRecognitionMode.dynamicWords) {
        final List<double> frameFeatures =
            _dynamicService.buildFrameFromHands(leftRaw, rightRaw);
        await _dynamicService.processFeatureFrame(frameFeatures);
        return;
      }

      // ──────────────────────────────────────────────────────────
      // 2. STATIC ALPHABET RECOGNITION MODE (Letter‑by‑letter)
      // ──────────────────────────────────────────────────────────
      if (previewHand != null) {
        final List<double> landmarks = previewHand.map((e) => (e as num).toDouble()).toList();
        // Existing static‑alphabet pipeline (uses only a single hand).
        final List<double> currentHandShape = [
          landmarks[0], landmarks[1],
          landmarks[4 * 3], landmarks[4 * 3 + 1],
          landmarks[8 * 3], landmarks[8 * 3 + 1],
          landmarks[12 * 3], landmarks[12 * 3 + 1],
        ];

        double distance = 0.0;
        if (_lastHandShape != null) {
          double maxPointDistance = 0.0;
          for (int i = 0; i < currentHandShape.length; i += 2) {
            double pDist = sqrt(
              pow(currentHandShape[i] - _lastHandShape![i], 2) +
              pow(currentHandShape[i + 1] - _lastHandShape![i + 1], 2),
            );
            if (pDist > maxPointDistance) {
              maxPointDistance = pDist;
            }
          }
          distance = maxPointDistance;
        }
        _lastHandShape = currentHandShape;
        _smoothedDistance = (emaAlpha * distance) + ((1 - emaAlpha) * _smoothedDistance);

        if (_smoothedDistance < _settings.stabilityThreshold) {
          _stableCounter++;
        } else {
          _stableCounter = 0;
          _currentState = "MOVING";
          _lastPredictedLetter = "";
          if (mounted) setState(() => _debugStatus = "اليد تتحرك...");
        }

        if (_currentState == "MOVING" && _stableCounter > _settings.stabilityFrames) {
          if (_interpreter != null) {
            final List<double> input = [];
            for (int i = 0; i < landmarks.length; i += 3) {
              double x = landmarks[i];
              double y = landmarks[i + 1];
              double z = landmarks[i + 2];

              double scaleX = scalerScale[i] == 0 ? 1.0 : scalerScale[i];
              double scaleY = scalerScale[i + 1] == 0 ? 1.0 : scalerScale[i + 1];
              double scaleZ = scalerScale[i + 2] == 0 ? 1.0 : scalerScale[i + 2];

              input.add((x - scalerMean[i]) / scaleX);
              input.add((y - scalerMean[i + 1]) / scaleY);
              input.add((z - scalerMean[i + 2]) / scaleZ);
            }

            final output = List.filled(labels.length, 0.0).reshape([1, labels.length]);
            _interpreter!.run([input], output);

            final List<double> scores = List<double>.from(output[0]);
            final double maxScore = scores.reduce(max);
            final int maxIdx = scores.indexOf(maxScore);

            if (maxScore > _settings.confidenceThreshold) {
              final String predictedLetter = labels[maxIdx];

              if (_settings.allowRepetition || predictedLetter != _lastPredictedLetter) {
                if (mounted) {
                  setState(() {
                    _currentSentence += predictedLetter;
                    _debugStatus = "تم التعرف: $predictedLetter (${(maxScore * 100).toInt()}%)";
                  });
                }
                _lastPredictedLetter = predictedLetter;
              }
            }
          }
          _currentState = "STABLE";
        }
        _handGoneCounter = 0;
        _spaceAdded = false;
      } else {
        // Hand not detected in this frame
        if (mounted) {
          setState(() {
            _currentHands = [];
          });
        }

        if (_recognitionMode == SignRecognitionMode.dynamicWords) {
          _dynamicService.handleHandLost();
          return;
        }

        if (_handGoneCounter < 100) _handGoneCounter++;
        if (_handGoneCounter > handGoneFrames && !_spaceAdded) {
          if (_settings.autoSpeak) {
            _speak();
          }
          _stableCounter = 0;
          _currentState = "MOVING";
          _lastPredictedLetter = "";
          _lastHandShape = null;

          if (_currentSentence.isNotEmpty && !_currentSentence.endsWith(" ")) {
            if (mounted) {
              setState(() {
                _currentSentence += " ";
              });
            }
          }
          _spaceAdded = true;
        }
      }
    } on PlatformException catch (e) {
      if (mounted) {
        final msg = (e.message != null && e.message!.trim().isNotEmpty)
            ? e.message!.trim()
            : 'تعذّر تهيئة تتبع اليد';
        setState(() => _debugStatus = msg);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _debugStatus = "خطأ في المعالجة: $e");
      }
    } finally {
      _isBusy = false;
    }
  }

  void _handleDynamicWordRecognized(DynamicPredictionResult result) {
    if (!mounted) return;
    HapticFeedback.mediumImpact();
    setState(() {
      _lastDynamicResult = result;
      final word = result.label.trim();
      if (_currentSentence.isEmpty || _currentSentence.endsWith(' ')) {
        _currentSentence += '$word ';
      } else {
        _currentSentence += ' $word ';
      }
      _debugStatus = 'تم التعرف على الكلمة: $word (${(result.confidence * 100).toInt()}%)';
    });

    if (_settings.autoSpeak) {
      TtsService().speak(result.label);
    }
  }

  void _speak() {
    final text = _currentSentence.trim();
    if (text.isNotEmpty) {
      TtsService().speak(text);
    }
  }

  void _clearText() {
    setState(() {
      _currentSentence = "";
      _lastPredictedLetter = "";
      _lastDynamicResult = null;
      _spaceAdded = true;
    });
    _dynamicService.reset();
  }

  void _backspace() {
    if (_currentSentence.isNotEmpty) {
      setState(() {
        // Remove trailing space or word/char
        String s = _currentSentence.trimRight();
        final lastSpace = s.lastIndexOf(' ');
        if (lastSpace != -1) {
          _currentSentence = '${s.substring(0, lastSpace)} ';
        } else {
          _currentSentence = "";
        }
        _lastPredictedLetter = "";
        _spaceAdded = true;
      });
    }
  }

  void _showVocabularyDialog() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        final vocab = _dynamicService.vocabulary;
        return Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.accent.withAlpha(30),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.menu_book_rounded, color: AppColors.accent, size: 22),
                  ),
                  const SizedBox(width: 10),
                  const Text(
                    'قاموس الكلمات الحركية المدعومة',
                    style: TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              const Text(
                'يمكنك أداء أي من الحركات والكلمات التالية، وسيقوم النظام بتسجيلها وتحليل التسلسل الزمني ونطقها:',
                style: TextStyle(fontFamily: 'Cairo', fontSize: 13, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 14),
              if (vocab.isEmpty)
                const Text(
                  'لم يتم تحميل النموذج الديناميكي الجديد بعد. أضف ملفَي dynamic_model.onnx و model_meta.json داخل assets/ml/ لتفعيل القاموس.',
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                )
              else
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: vocab.map((word) {
                    return Chip(
                      backgroundColor: AppColors.primaryDark.withAlpha(12),
                      side: BorderSide(color: AppColors.accent.withAlpha(60)),
                      avatar: const CircleAvatar(
                        backgroundColor: AppColors.accent,
                        radius: 10,
                        child: Icon(Icons.check, size: 12, color: Colors.white),
                      ),
                      label: Text(
                        word,
                        style: const TextStyle(
                          fontFamily: 'Cairo',
                          fontWeight: FontWeight.w600,
                          color: AppColors.primaryDark,
                        ),
                      ),
                    );
                  }).toList(),
                ),
              const SizedBox(height: 16),
            ],
          ),
        );
      },
    );
  }

  @override
  void dispose() {
    _cameraController?.dispose();
    _interpreter?.close();
    _dynamicService.dispose();
    _flutterTts.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('مترجم لغة الإشارة الذكي'),
        backgroundColor: AppColors.primaryDark,
        leading: IconButton(
          icon: const Icon(Icons.arrow_forward_rounded),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.menu_book_rounded),
            tooltip: 'قاموس الكلمات',
            onPressed: _showVocabularyDialog,
          ),
          IconButton(
            icon: const Icon(Icons.volume_up_rounded),
            tooltip: 'نطق الجملة',
            onPressed: _speak,
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline_rounded),
            tooltip: 'مسح الكل',
            onPressed: _clearText,
          ),
        ],
      ),
      body: Column(
        children: [
          // ── Mode Switcher: Static Alphabet vs Dynamic Words ──
          Container(
            margin: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withAlpha(10),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              children: [
                Expanded(
                  child: _ModeTab(
                    title: 'الكلمات والحركات (ديناميكي)',
                    icon: Icons.waving_hand_rounded,
                    isSelected: _recognitionMode == SignRecognitionMode.dynamicWords,
                    onTap: () {
                      setState(() {
                        _recognitionMode = SignRecognitionMode.dynamicWords;
                        _debugStatus = "وضع الكلمات الحركية المتصلة نشط";
                      });
                    },
                  ),
                ),
                Expanded(
                  child: _ModeTab(
                    title: 'الحروف الهجائية (ثابت)',
                    icon: Icons.spellcheck_rounded,
                    isSelected: _recognitionMode == SignRecognitionMode.alphabet,
                    onTap: () {
                      setState(() {
                        _recognitionMode = SignRecognitionMode.alphabet;
                        _debugStatus = "وضع الحروف الهجائية الثابتة نشط";
                      });
                    },
                  ),
                ),
              ],
            ),
          ),

          // ── Camera Feed & Skeleton & Dynamic Overlays ──
          Expanded(
            flex: 5,
            child: Container(
              margin: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.black,
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withAlpha(50),
                    blurRadius: 16,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(24),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (_isCameraReady && _cameraController != null && _cameraController!.value.isInitialized)
                      Transform(
                        alignment: Alignment.center,
                        transform: Matrix4.rotationY(
                          _cameras[_selectedCameraIndex].lensDirection == CameraLensDirection.front ? pi : 0,
                        ),
                        child: CameraPreview(_cameraController!),
                      )
                    else
                      Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              width: 80,
                              height: 80,
                              decoration: BoxDecoration(
                                color: AppColors.accent.withAlpha(40),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.videocam_rounded,
                                size: 40,
                                color: AppColors.accentLight,
                              ),
                            ),
                            const SizedBox(height: 16),
                            const Text(
                              'وجّه الكاميرا نحو يدك للإشارة',
                              style: TextStyle(
                                color: Colors.white,
                                fontFamily: 'Cairo',
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              _debugStatus,
                              style: TextStyle(
                                color: Colors.white.withAlpha(160),
                                fontFamily: 'Cairo',
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),

                    // Skeleton overlay (supports 1 or 2 hands)
                    if (_currentHands.isNotEmpty)
                      CustomPaint(
                        painter: HandPainter(
                          _currentHands,
                          isRecording: _dynamicService.isRecording,
                        ),
                      ),

                    // Live indicator
                    Positioned(
                      top: 14,
                      right: 14,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: Colors.redAccent.withAlpha(220),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.circle, color: Colors.white, size: 8),
                            SizedBox(width: 5),
                            Text(
                              'بث مباشر',
                              style: TextStyle(
                                color: Colors.white,
                                fontFamily: 'Cairo',
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    // Camera flip button
                    Positioned(
                      top: 14,
                      left: 14,
                      child: Material(
                        color: Colors.black.withAlpha(120),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        child: IconButton(
                          icon: const Icon(Icons.flip_camera_ios_rounded, color: Colors.white, size: 20),
                          onPressed: _toggleCamera,
                        ),
                      ),
                    ),

                    // ── Dynamic Gesture Status & Progress HUD ──
                    if (_recognitionMode == SignRecognitionMode.dynamicWords)
                      Positioned(
                        bottom: 16,
                        left: 16,
                        right: 16,
                        child: ValueListenableBuilder<DynamicGestureState>(
                          valueListenable: _dynamicService.stateNotifier,
                          builder: (context, state, child) {
                            return _DynamicGestureHUD(
                              state: state,
                              service: _dynamicService,
                              lastResult: _lastDynamicResult,
                              onTriggerModeChanged: (mode) {
                                setState(() {
                                  _dynamicService.triggerMode = mode;
                                });
                              },
                            );
                          },
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),

          // ── Real-time Translated Sentence Card ──
          Expanded(
            flex: 3,
            child: Container(
              width: double.infinity,
              margin: const EdgeInsets.symmetric(horizontal: 12),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withAlpha(15),
                    blurRadius: 10,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: AppColors.accent.withAlpha(30),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(Icons.translate_rounded, color: AppColors.accent, size: 20),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        _recognitionMode == SignRecognitionMode.dynamicWords
                            ? 'النص المترجم (كلمات)'
                            : 'النص المترجم (حروف)',
                        style: const TextStyle(
                          fontFamily: 'Cairo',
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const Spacer(),
                      IconButton(
                        icon: const Icon(Icons.backspace_rounded, color: Colors.redAccent, size: 22),
                        tooltip: 'حذف',
                        onPressed: _backspace,
                      ),
                    ],
                  ),
                  const Divider(height: 12),
                  Expanded(
                    child: SingleChildScrollView(
                      reverse: true,
                      child: Text(
                        _currentSentence.isEmpty
                            ? (_recognitionMode == SignRecognitionMode.dynamicWords
                                ? 'اضغط مطولاً أو حرّك يدك لأداء الكلمة، وستظهر الترجمة هنا فورياً...'
                                : 'ستظهر الحروف والكلمات المترجمة هنا فور التقاط الإشارة...')
                            : _currentSentence,
                        textAlign: TextAlign.right,
                        textDirection: TextDirection.rtl,
                        style: TextStyle(
                          fontSize: _currentSentence.isEmpty ? 13 : 22,
                          fontWeight: FontWeight.bold,
                          color: _currentSentence.isEmpty
                              ? AppColors.textSecondary
                              : AppColors.primaryDark,
                          fontFamily: 'Cairo',
                          height: 1.5,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: _speak,
                          icon: const Icon(Icons.volume_up_rounded, size: 20),
                          label: const Text('نطق الترجمة', style: TextStyle(fontFamily: 'Cairo')),
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton.filledTonal(
                        onPressed: () {
                          Clipboard.setData(ClipboardData(text: _currentSentence));
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('تم نسخ النص المترجم', style: TextStyle(fontFamily: 'Cairo')),
                            ),
                          );
                        },
                        icon: const Icon(Icons.copy_rounded, size: 18),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          // ── Status Bar ──
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                const Icon(Icons.info_outline, size: 16, color: AppColors.textSecondary),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    _debugStatus,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                      fontFamily: 'Cairo',
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Mode Tab Widget ──
class _ModeTab extends StatelessWidget {
  final String title;
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;

  const _ModeTab({
    required this.title,
    required this.icon,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.accent : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 16,
              color: isSelected ? Colors.white : AppColors.textSecondary,
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                title,
                style: TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 11,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                  color: isSelected ? Colors.white : AppColors.textSecondary,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Dynamic Gesture HUD (Heads-Up Display on Camera) ──
class _DynamicGestureHUD extends StatelessWidget {
  final DynamicGestureState state;
  final DynamicTranslationService service;
  final DynamicPredictionResult? lastResult;
  final ValueChanged<DynamicTriggerMode> onTriggerModeChanged;

  const _DynamicGestureHUD({
    required this.state,
    required this.service,
    required this.lastResult,
    required this.onTriggerModeChanged,
  });

  @override
  Widget build(BuildContext context) {
    final isManual = service.triggerMode == DynamicTriggerMode.manual;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.black.withAlpha(180),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: state == DynamicGestureState.recording
              ? AppColors.accentLight
              : Colors.white.withAlpha(40),
          width: 1.5,
        ),
        boxShadow: [
          if (state == DynamicGestureState.recording)
            BoxShadow(
              color: AppColors.accent.withAlpha(100),
              blurRadius: 16,
              spreadRadius: 2,
            ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Top Row: Trigger Mode Switch & State Badge
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Trigger Mode Toggle
              Container(
                decoration: BoxDecoration(
                  color: Colors.white.withAlpha(30),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _TriggerModeOption(
                      title: 'يدوي',
                      isSelected: isManual,
                      onTap: () => onTriggerModeChanged(DynamicTriggerMode.manual),
                    ),
                    _TriggerModeOption(
                      title: 'تلقائي',
                      isSelected: !isManual,
                      onTap: () => onTriggerModeChanged(DynamicTriggerMode.autoMotion),
                    ),
                  ],
                ),
              ),

              // State Indicator Badge
              _buildStateBadge(state),
            ],
          ),
          const SizedBox(height: 8),

          // Middle: Progress / Energy Bar
          ValueListenableBuilder<double>(
            valueListenable: service.progressNotifier,
            builder: (context, progress, child) {
              return ValueListenableBuilder<double>(
                valueListenable: service.motionEnergyNotifier,
                builder: (context, energy, _) {
                  return Column(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: isManual ? progress : (state == DynamicGestureState.recording ? progress : energy),
                          minHeight: 5,
                          backgroundColor: Colors.white.withAlpha(40),
                          valueColor: AlwaysStoppedAnimation<Color>(
                            state == DynamicGestureState.recording
                                ? AppColors.accent
                                : (isManual ? Colors.grey : Colors.amberAccent),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              );
            },
          ),
          const SizedBox(height: 8),

          // Bottom Action: Manual Hold/Tap Button OR Auto Status
          if (isManual)
            GestureDetector(
              onLongPressStart: (_) => service.startManualRecording(),
              onLongPressEnd: (_) => service.stopManualRecording(),
              onTap: () {
                if (service.isRecording) {
                  service.stopManualRecording();
                } else {
                  service.startManualRecording();
                }
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(
                  color: state == DynamicGestureState.recording
                      ? Colors.redAccent
                      : AppColors.accent,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      state == DynamicGestureState.recording
                          ? Icons.fiber_manual_record
                          : Icons.touch_app_rounded,
                      color: Colors.white,
                      size: 16,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      state == DynamicGestureState.recording
                          ? 'جاري التسجيل... ارفع يدك للإنهاء'
                          : 'اضغط مطولاً أو انقر لتسجيل الكلمة',
                      style: const TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.sensors_rounded, color: AppColors.accentLight, size: 14),
                SizedBox(width: 6),
                Text(
                  'كشف تلقائي: حرّك يدك لبدء التسجيل ثم ثبتها للترجمة',
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 11,
                    color: Colors.white70,
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildStateBadge(DynamicGestureState state) {
    Color color;
    String text;
    IconData icon;

    switch (state) {
      case DynamicGestureState.idle:
        color = Colors.white54;
        text = "جاهز للإشارة";
        icon = Icons.radio_button_unchecked;
        break;
      case DynamicGestureState.recording:
        color = Colors.redAccent;
        text = "جاري التقاط الحركة...";
        icon = Icons.fiber_manual_record;
        break;
      case DynamicGestureState.classifying:
        color = Colors.amber;
        text = "جاري التحليل والترجمة...";
        icon = Icons.sync_rounded;
        break;
      case DynamicGestureState.recognized:
        color = Colors.greenAccent;
        text = lastResult != null ? 'تم: ${lastResult!.label}' : 'تم التعرف';
        icon = Icons.check_circle_rounded;
        break;
      case DynamicGestureState.error:
        color = Colors.orangeAccent;
        text = service.modelStatus == DynamicModelStatus.modelMissing
            ? 'بانتظار النموذج الجديد'
            : 'تعذّر التحليل';
        icon = Icons.warning_amber_rounded;
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withAlpha(40),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withAlpha(120)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 10, color: color),
          const SizedBox(width: 4),
          Text(
            text,
            style: TextStyle(
              fontFamily: 'Cairo',
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _TriggerModeOption extends StatelessWidget {
  final String title;
  final bool isSelected;
  final VoidCallback onTap;

  const _TriggerModeOption({
    required this.title,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.accent : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          title,
          style: TextStyle(
            fontFamily: 'Cairo',
            fontSize: 10,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
            color: isSelected ? Colors.white : Colors.white70,
          ),
        ),
      ),
    );
  }
}

// ── Hand Landmarks and Skeleton Painter ──
class HandPainter extends CustomPainter {
  final List<List<double>> hands;
  final bool isRecording;

  HandPainter(this.hands, {this.isRecording = false});

  @override
  void paint(Canvas canvas, Size size) {
    final pointPaint = Paint()
      ..color = isRecording ? const Color(0xFF4DD4CC) : const Color(0xFF17B5AD) // Teal accent
      ..strokeWidth = isRecording ? 6 : 5
      ..style = PaintingStyle.fill;

    final linePaint = Paint()
      ..color = isRecording
          ? const Color(0xFF17B5AD) // Vibrant teal when recording
          : const Color(0xFFFF5252) // Red-orange skeleton default
      ..strokeWidth = isRecording ? 3.5 : 2.5
      ..style = PaintingStyle.stroke;

    for (final landmarks in hands) {
      final List<Offset> points = [];
      for (int i = 0; i + 1 < landmarks.length; i += 3) {
        double x = landmarks[i];
        double y = landmarks[i + 1];
        points.add(Offset(x * size.width, y * size.height));
      }

      // Connect fingers
      _drawFinger(canvas, linePaint, points, [0, 1, 2, 3, 4]);       // Thumb
      _drawFinger(canvas, linePaint, points, [0, 5, 6, 7, 8]);       // Index
      _drawFinger(canvas, linePaint, points, [0, 9, 10, 11, 12]);    // Middle
      _drawFinger(canvas, linePaint, points, [0, 13, 14, 15, 16]);   // Ring
      _drawFinger(canvas, linePaint, points, [0, 17, 18, 19, 20]);   // Pinky
      _drawFinger(canvas, linePaint, points, [5, 9, 13, 17, 0]);     // Palm base

      for (final point in points) {
        canvas.drawCircle(point, isRecording ? 5.0 : 4.0, pointPaint);
      }
    }
  }

  void _drawFinger(Canvas canvas, Paint paint, List<Offset> points, List<int> indices) {
    for (int i = 0; i < indices.length - 1; i++) {
      if (indices[i] < points.length && indices[i + 1] < points.length) {
        canvas.drawLine(points[indices[i]], points[indices[i + 1]], paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant HandPainter oldDelegate) => true;
}
