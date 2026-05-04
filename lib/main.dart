import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'ai_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await dotenv.load(fileName: ".env");
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      home: TtsExample(),
      debugShowCheckedModeBanner: false,
    );
  }
}

class TtsExample extends StatefulWidget {
  const TtsExample({super.key});

  @override
  State<TtsExample> createState() => _TtsExampleState();
}

class _TtsExampleState extends State<TtsExample> {
  final FlutterTts flutterTts = FlutterTts();
  final TextEditingController _textController = TextEditingController();

  bool _isFirstMessage = true;
  bool _isLoading = false;

  // 🔄 AUTO TALK
  Timer? _autoTalkTimer;
  bool _isAutoTalking = false;
  final Random _random = Random();
  DateTime? _autoTalkStartTime;
  final Duration _autoTalkDuration = const Duration(minutes: 15);

  @override
  void initState() {
    super.initState();
    _initTts();
  }

  Future<void> _initTts() async {
    await flutterTts.setLanguage("fr-FR");
    await flutterTts.setPitch(1.0);
    await flutterTts.setSpeechRate(0.5);
  }

  Future<void> _speak(String text) async {
    await flutterTts.stop();
    await flutterTts.speak(text);
  }

  Future<void> _handleTalk() async {
    final objectName = _textController.text.trim();
    if (objectName.isEmpty) return;

    setState(() => _isLoading = true);

    final response = await AIService.generateSpeech(
      objectName,
      isFirstMessage: _isFirstMessage,
    );

    _isFirstMessage = false;

    await _speak(response);

    setState(() => _isLoading = false);
  }

  // 🔥 DÉMARRER MODE AUTONOME
  void _startAutoTalk() {
    final objectName = _textController.text.trim();
    if (objectName.isEmpty) return;

    _isAutoTalking = true;
    _autoTalkStartTime = DateTime.now();

    _scheduleNextTalk();
  }

  // 🧠 BOUCLE INTELLIGENTE
  void _scheduleNextTalk() {
    if (!_isAutoTalking) return;

    // Stop après durée max
    if (_autoTalkStartTime != null &&
        DateTime.now().difference(_autoTalkStartTime!) > _autoTalkDuration) {
      _stopAutoTalk();
      return;
    }

    // Intervalle aléatoire (10 à 40 sec = naturel)
    final delay = 10 + _random.nextInt(30);

    _autoTalkTimer = Timer(Duration(seconds: delay), () async {
      if (_isLoading) {
        _scheduleNextTalk();
        return;
      }

      final objectName = _textController.text.trim();

      final response = await AIService.generateSpeech(
        objectName,
        isFirstMessage: _isFirstMessage,
      );

      _isFirstMessage = false;

      await _speak(response);

      _scheduleNextTalk();
    });
  }

  // 🛑 STOP
  void _stopAutoTalk() {
    _autoTalkTimer?.cancel();
    _isAutoTalking = false;
  }

  void _resetConversation() {
    final objectName = _textController.text.trim();
    if (objectName.isNotEmpty) {
      AIService.resetConversation(objectName);
    }

    setState(() {
      _isFirstMessage = true;
    });
  }

  @override
  void dispose() {
    flutterTts.stop();
    _autoTalkTimer?.cancel();
    _textController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Objet qui parle"),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _resetConversation,
          )
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            TextField(
              controller: _textController,
              decoration: const InputDecoration(
                labelText: "Nom de l'objet (lampe, peluche...)",
                border: OutlineInputBorder(),
              ),
            ),

            const SizedBox(height: 20),

            ElevatedButton(
              onPressed: _isLoading ? null : _handleTalk,
              child: _isLoading
                  ? const CircularProgressIndicator(color: Colors.white)
                  : const Text("Parler une fois"),
            ),

            const SizedBox(height: 10),

            ElevatedButton(
              onPressed: _isAutoTalking ? null : _startAutoTalk,
              child: const Text("Mode autonome (15 min)"),
            ),

            const SizedBox(height: 10),

            ElevatedButton(
              onPressed: _stopAutoTalk,
              child: const Text("Stop"),
            ),

            const SizedBox(height: 10),

            ElevatedButton(
              onPressed: _resetConversation,
              child: const Text("Reset"),
            ),

            // ElevatedButton(
            //   onPressed: () {
            //     AIService.debugModels();
            //   },
            //   child: const Text("Lister modèles (debug)"),
            // ),

            ElevatedButton(
              onPressed: () {
                final text = AIService.getRandomDefaultPhrase();
                _speak(text);
              },
              child: const Text("Phrase aléatoire ✨"),
            ),

            ElevatedButton(
              onPressed: () async {
                final list = List<String>.from(
                  AIService.getDefaultList(), // on récupère la liste complète
                );

                list.shuffle(); // optionnel : ordre aléatoire

                for (final text in list) {
                  await _speak(text);
                  await Future.delayed(const Duration(seconds: 2));
                }
              },
              child: const Text("Toutes les phrases 🎲"),
            ),

            ElevatedButton(
              onPressed: () {
                final msg = AIService.getSleepReminder();
                _speak(msg);
              },
              child: const Text("Mode nuit 🌙 (rappel sommeil)"),
            ),
          ],
        ),
      ),
    );
  }
}