class AIConstants {
  AIConstants._();

  static const String model = "gpt-4.1-mini";

  static const String baseUrl =
      "https://api.openai.com/v1/chat/completions";

  static const Duration timeout = Duration(seconds: 60);

  static const int maxHistoryMessages = 10;
}