import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';

class AIService {
  static final String _apiKey =
      dotenv.get('GEMINI_API_KEY', fallback: '');

  // 🧠 mémoire conversation
  static final Map<String, List<String>> _conversationHistory = {};

  // 💬 phrases locales (mode offline)
  static final Map<String, List<String>> _localPhrases = {
    "default": [
      "Salut ! Je suis vivant ",
      "Je suis ton objet magique ",
      "Je suis là pour toi !",
      "Hihi ! J’adore parler !",
      "Wow, tu m’as activé ",
      "Je t’écoute ",
      "Je suis prêt à t’aider ",
      "Je brille juste pour toi ",
      "Tu es là ? Moi oui !",
      "Je me sens bien aujourd’hui ",
      "Je suis ton petit compagnon ",
      "Dis-moi tout !",
      "Je peux parler encore et encore ",
      "Je suis content de te voir !",
      "Mode interaction activé ",
      "Je suis toujours là quand tu m’appelles",
      "Je suis curieux ",
      "On passe un bon moment ensemble "
    ]
  };

  // 🌙 phrases sommeil / école
  static final List<String> _sleepReminders = [
    "Demain il y a école. Il faut dormir maintenant.",
    "Il est tard… demain matin école.",
    "On coupe tout, demain on a école.",
    "Dodo maintenant, sinon demain sera dur.",
    "Bonne nuit… recharge des batteries.",
    "Allez au lit ! Demain il faut être en forme.",
  ];

  // 🧠 anti-spam API
  static DateTime? _lastCall;
  static const Duration _cooldown = Duration(seconds: 3);

  // 🧠 détection nuit
  static bool isNightTime() {
    final hour = DateTime.now().hour;
    return hour >= 21 || hour <= 6;
  }

  // 🌙 sleep message
  static String getSleepReminder() {
    final index =
        DateTime.now().microsecondsSinceEpoch % _sleepReminders.length;
    return _sleepReminders[index];
  }

  static List<String> getDefaultList() {
  return _localPhrases["default"]!;
  }

  // 💬 phrase locale aléatoire
  static String getRandomDefaultPhrase() {
    final list = _localPhrases["default"]!;
    final index =
        DateTime.now().microsecondsSinceEpoch % list.length;
    return list[index];
  }

  // 🤖 IA principale
  static Future<String> generateSpeech(String objectName,
      {bool isFirstMessage = true}) async {

    // ❌ clé manquante
    if (_apiKey.isEmpty) {
      return getRandomDefaultPhrase();
    }

    // 🌙 priorité nuit
    if (isNightTime()) {
      return getSleepReminder();
    }

    // 🛑 cooldown anti spam
    if (_lastCall != null &&
        DateTime.now().difference(_lastCall!) < _cooldown) {
      return getRandomDefaultPhrase();
    }

    _lastCall = DateTime.now();

    // 🧠 init mémoire
    _conversationHistory.putIfAbsent(objectName, () => []);

    final history = _conversationHistory[objectName]!.join(" / ");

    final prompt = isFirstMessage
        ? """
Tu es $objectName, un objet magique vivant.

Tu parles à un enfant :
- joyeux
- expressif
- mignon

Règles :
- 1 seule phrase
- max 12 mots
- émotion ou onomatopée

Présente-toi.
"""
        : """
Tu es $objectName, un objet magique vivant.

Contexte :
$history

Réponds en 1 phrase courte et vivante.
""";

    try {
      final text = await _callGemini(prompt, "gemini-2.5-flash");

      final cleaned = _cleanText(text);

      _conversationHistory[objectName]!.add(cleaned);

      return cleaned;

    } catch (e) {
      print("Fallback local: $e");
      return getRandomDefaultPhrase();
    }
  }

  // 🤖 appel Gemini
  static Future<String> _callGemini(String prompt, String model) async {
    final url =
        "https://generativelanguage.googleapis.com/v1beta/models/$model:generateContent?key=$_apiKey";

    final response = await http.post(
      Uri.parse(url),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        "contents": [
          {
            "parts": [
              {"text": prompt}
            ]
          }
        ]
      }),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return data['candidates'][0]['content']['parts'][0]['text'];
    }

    throw Exception(response.body);
  }

  // 🧹 nettoyage texte
  static String _cleanText(String text) {
    return text.replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  // 🔄 reset mémoire
  static void resetConversation(String objectName) {
    _conversationHistory.remove(objectName);
  }
}