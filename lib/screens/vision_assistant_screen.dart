import 'package:flutter/material.dart';
import 'blind_camera_screen.dart';

/// Vision Assistant entry screen delegating to the accessible [BlindCameraScreen].
class VisionAssistantScreen extends StatelessWidget {
  const VisionAssistantScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const BlindCameraScreen();
  }
}
