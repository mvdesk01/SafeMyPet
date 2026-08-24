import 'package:flutter_dotenv/flutter_dotenv.dart';

class AIService {

  final String apiKey = dotenv.env['OPENAI_API_KEY'] ?? '';

}