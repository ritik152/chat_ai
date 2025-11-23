// lib/.../my_home_page.dart
import 'dart:async';

import 'package:chat_ai/theme_controller.dart';
import 'package:chat_ai/utils/colors.dart';
import 'package:chat_ai/utils/responsive.dart';
import 'package:chat_ai/utils/widgets/common_text.dart';
import 'package:chat_ai/utils/widgets/common_text_field.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:speech_to_text/speech_to_text.dart';

class MyHomePage extends StatefulWidget {
  final String title;

  const MyHomePage({super.key, required this.title});

  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> {
  final SpeechToText _speech = SpeechToText();
  bool _speechAvailable = false;
  bool _isListening = false;
  bool _dialogOpen = false;
  double _soundLevel = 0.0;
  Timer? _silenceTimer; // debounce to detect end of speech

  static final List<Map<String, dynamic>> messages = [
    {"me": true, "text": "Hello! How can I help you today?"},
    {"me": false, "text": "I want to learn Flutter UI development."},
    {"me": true, "text": "Great! Flutter is awesome for building UIs."},
    {"me": false, "text": "Can you show me some sample designs?"},
    {"me": true, "text": "Sure! I can help you with any UI layout."},
  ];

  @override
  void initState() {
    super.initState();
    _initSpeech();
  }

  Future<void> _initSpeech() async {
    try {
      _speechAvailable = await _speech.initialize(
        onStatus: _onSpeechStatus,
        onError: _onSpeechError,
      );
    } catch (e) {
      _speechAvailable = false;
      debugPrint("Speech initialize error: $e");
    }
    if (mounted) setState(() {});
  }

  void _onSpeechStatus(String status) {
    // debugPrint('Speech status: $status');
    // when speech recognizer stops listening, close dialog if it is open
    if (status == "notListening" && _isListening) {
      _closeRecordingDialog();
      setState(() => _isListening = false);
    }
  }

  void _onSpeechError(dynamic error) {
    debugPrint('Speech error: $error');
    // Stop listening and close dialog safely
    _stopListening();
    _closeRecordingDialog();
  }

  Future<void> _startListening(BuildContext context, Responsive responsive) async {
    if (!_speechAvailable) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Speech recognition not available')),
      );
      return;
    }

    if (_isListening) return; // already listening

    try {
      await _speech.listen(
        onResult: (result) {
          if (result.finalResult) {
            setState(() {
              messages.add({"me": true, "text": result.recognizedWords});
            });
            _stopListening();
            _closeRecordingDialog();
          }
        },
        onSoundLevelChange: (level) {
          _handleSoundLevel(level, context);
        },
        listenFor: const Duration(minutes: 1),
        pauseFor: const Duration(seconds: 3),
        cancelOnError: true,
        partialResults: true,
      );

      // Check if listening actually started
      _isListening = _speech.isListening;

      if (_isListening) {
        setState(() {});
        _openRecordingDialog(context, responsive);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to start speech recognition')),
        );
      }
    } catch (e) {
      debugPrint("Error starting listen: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Error starting speech recognition')),
      );
    }
  }

  void _handleSoundLevel(double level, BuildContext context) {
    _soundLevel = level;
    // if sound level goes above some threshold, cancel silence timer
    const double threshold = 4.0; // tune this for your use-case
    if (_soundLevel > threshold) {
      // user is speaking — cancel any silence timer.
      _silenceTimer?.cancel();
      _silenceTimer = null;
    } else {
      // low sound level — start debounce to auto-stop after 1 second of silence
      _silenceTimer?.cancel();
      _silenceTimer = Timer(const Duration(milliseconds: 900), () {
        // if still low, stop listening
        if (_soundLevel <= threshold) {
          _stopListening();
          _closeRecordingDialog();
        }
      });
    }
  }

  void _stopListening() {
    try {
      if (_speech.isListening) {
        _speech.stop();
      }
    } catch (e) {
      debugPrint('Error stopping speech: $e');
    }
    _silenceTimer?.cancel();
    _silenceTimer = null;
    if (mounted) setState(() => _isListening = false);
  }

  void _openRecordingDialog(BuildContext context, Responsive responsive) {
    if (_dialogOpen) return;

    _dialogOpen = true;

    // showDialog returns a Future that completes when the dialog is popped.
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        return Material(
          color: Colors.black54,
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // pulsing mic animation
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: 1.0, end: 1.3),
                  duration: const Duration(milliseconds: 700),
                  curve: Curves.easeInOut,
                  builder: (context, scale, child) {
                    return Transform.scale(
                      scale: scale,
                      child: Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: AppColors.primaryBlue.withOpacity(0.2),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          LucideIcons.mic,
                          size: 60,
                          color: AppColors.primaryBlue,
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 20),
                TText(
                  _isListening ? "Listening..." : "Preparing...",
                  fontSize: responsive.scale(20),
                  // Use AppColors helper for auto theme color
                  color: AppColors.textColor(isDark),
                ),
                const SizedBox(height: 12),
                // show live sound level as a small meter
                SizedBox(
                  width: 140,
                  child: LinearProgressIndicator(
                    value: (_soundLevel / 30).clamp(0.0, 1.0),
                    backgroundColor:
                    AppColors.primaryBlue.withOpacity(0.12),
                    valueColor:
                    AlwaysStoppedAnimation<Color>(AppColors.primaryBlue),
                  ),
                ),
                const SizedBox(height: 30),
                ElevatedButton(
                  onPressed: () {
                    _stopListening();
                    if (Navigator.canPop(context)) Navigator.pop(context);
                  },
                  child: const Text("Stop"),
                ),
              ],
            ),
          ),
        );
      },
    ).then((_) {
      // when dialog is dismissed, mark flag
      _dialogOpen = false;
    });
  }

  void _closeRecordingDialog() {
    if (_dialogOpen && Navigator.canPop(context)) {
      Navigator.pop(context);
      _dialogOpen = false;
    }
  }

  @override
  void dispose() {
    _silenceTimer?.cancel();
    _speech.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    var responsive = Responsive(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
        actions: [
          Padding(
            padding: EdgeInsets.only(right: responsive.padding(20)),
            child: GestureDetector(
              onTap: () {
                Get.find<ThemeController>().toggleTheme();
              },
              child: Obx(() {
                return Icon(
                  (Get.find<ThemeController>().themeMode.value ==
                      ThemeMode.light)
                      ? LucideIcons.moon
                      : LucideIcons.sunMedium,
                );
              }),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              padding: EdgeInsets.all(responsive.padding(16)),
              itemCount: messages.length,
              itemBuilder: (context, index) {
                bool isMe = messages[index]["me"];
                return Align(
                  alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
                  child: Container(
                    margin: const EdgeInsets.symmetric(
                      vertical: 4,
                      horizontal: 8,
                    ),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: isMe
                          ? (Theme.of(context).brightness == Brightness.dark
                          ? AppColors.primaryBlue.withOpacity(0.7)
                          : AppColors.primaryBlue)
                          : (Theme.of(context).brightness == Brightness.dark
                          ? AppColors.darkFillColor
                          : AppColors.lightFillColor),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(
                      messages[index]["text"],
                      style: TextStyle(
                        fontSize: responsive.font(14),
                        color: isMe
                            ? Colors.white
                            : (Theme.of(context).brightness == Brightness.dark
                            ? AppColors.darkTextPrimary
                            : AppColors.lightTextPrimary),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          Padding(
            padding: EdgeInsets.all(responsive.padding(12)),
            child: TTextField(
              label: "Write a message",
              suffixIcon: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  GestureDetector(
                    onLongPress: () {
                      // Start listening safely (uses already-initialized _speech)
                      _startListening(context, responsive);
                    },
                    child: Container(
                      alignment: Alignment.center,
                      width: responsive.scale(40),
                      child: Icon(LucideIcons.mic),
                    ),
                  ),
                  GestureDetector(
                    onTap: () {
                      // send button - example behaviour (add whatever you need)
                    },
                    child: Container(
                      alignment: Alignment.center,
                      width: responsive.scale(60),
                      child: Icon(LucideIcons.send),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}