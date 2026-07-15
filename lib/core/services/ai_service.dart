import 'dart:convert';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:http/http.dart' as http;
import 'package:hive/hive.dart';
import '../models/transaction.dart';
import '../models/category.dart';
import '../models/wallet_balance.dart';
import '../utils/formatters.dart';
import '../utils/connectivity.dart';
import 'package:intl/intl.dart';

enum AiProvider { claude, gemini, deepseek }

class AiService {
  static final box = Hive.box('settings');

  static AiProvider get currentProvider {
    final String p = box.get('ai_provider', defaultValue: 'claude');
    return AiProvider.values.firstWhere((e) => e.name == p, orElse: () => AiProvider.claude);
  }

  static String get _apiKey {
    switch (currentProvider) {
      case AiProvider.claude:
        return box.get('claude_api_key', defaultValue: '');
      case AiProvider.gemini:
        return box.get('gemini_api_key', defaultValue: '');
      case AiProvider.deepseek:
        return box.get('deepseek_api_key', defaultValue: '');
    }
  }

  static Future<String> chat(String message) async {
    final hasInternet = await ConnectivityService.hasInternet();
    if (!hasInternet) {
      return "Désolé, aucune connexion internet n'est détectée. Veuillez vous connecter au réseau pour pouvoir discuter avec l'assistant.";
    }

    final key = _apiKey;
    if (key.isEmpty) {
      return "Désolé, aucune clé API n'est configurée pour ${currentProvider.name} dans les paramètres.";
    }

    final context = await _buildFinancialContext();
    final systemPrompt = "Tu es FinSight AI, un assistant financier expert pour les utilisateurs de Mobile Money (Orange Money et Moov Money) au Burkina Faso. "
                        "Ta mission est d'analyser les transactions de l'utilisateur, de donner des conseils d'épargne et de répondre à ses questions financières. "
                        "Sois concis, amical et utilise un ton encourageant. Parle en FCFA. "
                        "Voici le contexte financier actuel de l'utilisateur :\n$context";

    switch (currentProvider) {
      case AiProvider.claude:
        return _chatClaude(message, systemPrompt, key);
      case AiProvider.gemini:
        return _chatGemini(message, systemPrompt, key);
      case AiProvider.deepseek:
        return _chatDeepSeek(message, systemPrompt, key);
    }
  }

  static Future<String> _chatClaude(String message, String system, String key) async {
    const String url = 'https://api.anthropic.com/v1/messages';
    try {
      final response = await http.post(
        Uri.parse(url),
        headers: {
          'Content-Type': 'application/json',
          'x-api-key': key,
          'anthropic-version': '2023-06-01',
        },
        body: jsonEncode({
          'model': 'claude-3-haiku-20240307',
          'max_tokens': 1024,
          'system': system,
          'messages': [{'role': 'user', 'content': message}],
        }),
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(utf8.decode(response.bodyBytes));
        return data['content'][0]['text'];
      }
      return "Erreur Claude (${response.statusCode}): ${response.body}";
    } catch (e) {
      return "Erreur de connexion Claude: $e";
    }
  }

  static Future<String> _chatDeepSeek(String message, String system, String key) async {
    const String url = 'https://api.deepseek.com/chat/completions';
    try {
      final response = await http.post(
        Uri.parse(url),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $key',
        },
        body: jsonEncode({
          'model': 'deepseek-chat',
          'messages': [
            {'role': 'system', 'content': system},
            {'role': 'user', 'content': message},
          ],
          'stream': false,
        }),
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(utf8.decode(response.bodyBytes));
        return data['choices'][0]['message']['content'];
      }
      return "Erreur DeepSeek (${response.statusCode}): ${response.body}";
    } catch (e) {
      return "Erreur de connexion DeepSeek: $e";
    }
  }

  static Future<String> _chatGemini(String message, String system, String key) async {
    final String url = 'https://generativelanguage.googleapis.com/v1beta/models/gemini-3.5-flash:generateContent?key=$key';
    try {
      debugPrint("[AI_SERVICE] calling Gemini URL: https://generativelanguage.googleapis.com/v1beta/models/gemini-3.5-flash:generateContent");
      final response = await http.post(
        Uri.parse(url),
        headers: {
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'systemInstruction': {
            'parts': [
              {'text': system}
            ]
          },
          'contents': [
            {
              'role': 'user',
              'parts': [
                {'text': message}
              ]
            }
          ]
        }),
      );
      debugPrint("[AI_SERVICE] Gemini status code: ${response.statusCode}");
      debugPrint("[AI_SERVICE] Gemini response: ${response.body}");
      if (response.statusCode == 200) {
        final data = jsonDecode(utf8.decode(response.bodyBytes));
        return data['candidates'][0]['content']['parts'][0]['text'];
      }
      return "Erreur Gemini (${response.statusCode}): ${response.body}";
    } catch (e) {
      debugPrint("[AI_SERVICE] Gemini connection error: $e");
      return "Erreur de connexion Gemini: $e";
    }
  }

  static Future<String> _buildFinancialContext() async {
    final txBox = Hive.box<Transaction>('transactions');
    final balanceBox = Hive.box<WalletBalance>('balances');
    final catBox = Hive.box<Category>('categories');

    final now = DateTime.now();
    final thirtyDaysAgo = now.subtract(const Duration(days: 30));

    final recentTxs = txBox.values
        .where((t) => t.date.isAfter(thirtyDaysAgo))
        .toList()
      ..sort((a, b) => b.date.compareTo(a.date));

    final orange = balanceBox.get('orange');
    final moov = balanceBox.get('moov');

    String context = "SOLDES ACTUELS :\n";
    context += "- Orange Money: ${Formatters.formatCents(orange?.normalBalance ?? 0)}\n";
    if (orange?.coffreBalance != null) context += "  (Coffre Fort: ${Formatters.formatCents(orange!.coffreBalance!)})\n";
    context += "- Moov Money: ${Formatters.formatCents(moov?.normalBalance ?? 0)}\n\n";

    int income = recentTxs.where((t) => t.type == 'income').fold(0, (s, t) => s + t.amount);
    int expense = recentTxs.where((t) => t.type == 'expense').fold(0, (s, t) => s + t.amount);

    context += "DERNIERS 30 JOURS :\n";
    context += "- Revenus totaux: ${Formatters.formatCents(income)}\n";
    context += "- Dépenses totales: ${Formatters.formatCents(expense)}\n\n";

    final catMap = <String, int>{};
    for (var t in recentTxs.where((t) => t.type == 'expense')) {
      catMap[t.categoryId] = (catMap[t.categoryId] ?? 0) + t.amount;
    }

    if (catMap.isNotEmpty) {
      context += "DÉPENSES PAR CATÉGORIE :\n";
      final sortedCats = catMap.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
      for (var entry in sortedCats.take(3)) {
        final cat = catBox.get(entry.key);
        context += "- ${cat?.name ?? 'Autre'}: ${Formatters.formatCents(entry.value)}\n";
      }
      context += "\n";
    }

    if (recentTxs.isNotEmpty) {
      context += "DERNIÈRES TRANSACTIONS :\n";
      for (var t in recentTxs.take(5)) {
        final date = DateFormat('dd/MM').format(t.date);
        context += "- $date: ${t.description} (${Formatters.formatCents(t.amount)})\n";
      }
    }

    return context;
  }
}
