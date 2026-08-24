/*import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:pet_alert/AI/screen/typingbubble.dart';

import '../../session_manager.dart';
import '../ai_model.dart';
import '../prompt_builder.dart';
import '../widget/ai_conversation.dart';
import '../widget/pet_header.dart';
import '../widget/quick_action.dart';
import 'chatbubble.dart';

class AIPetAssistantScreen extends StatefulWidget {
  final List<Map<String, dynamic>> pets;
  final Map<String, dynamic> selectedPet;

  const AIPetAssistantScreen({
    super.key,
    required this.pets,
    required this.selectedPet,
  });

  @override
  State<AIPetAssistantScreen> createState() =>
      _AIPetAssistantScreenState();
}

class _AIPetAssistantScreenState
    extends State<AIPetAssistantScreen> {

  late Map<String, dynamic> currentPet;

  final TextEditingController controller = TextEditingController();

  final ScrollController scrollController = ScrollController();

  final List<AIChatMessage> messages = [];
  final List<AIConversationMessage> conversation = [];

  bool isTyping = false;
  String? sessionId;
  String? ownerId;


  @override
  @override
  void initState() {
    super.initState();

    currentPet = widget.selectedPet;

    _loadOwnerId();

    conversation.add(
      AIConversationMessage(
        role: "system",
        content: AIPromptBuilder.build(
          pet: currentPet,
          userQuestion: "",
        ),
      ),
    );

    messages.add(
      AIChatMessage(
        message:
        "👋 Hi! I'm SafeMyPet AI Assistant.\n\n"
            "I can help you with:\n\n"
            "• Pet details\n"
            "• Vaccination\n"
            "• Appointments\n"
            "• Diet\n"
            "• Grooming\n"
            "• Training\n"
            "• General pet care\n\n"
            "How can I help you today?",
        isUser: false,
      ),
    );
  }
  @override
  void dispose() {
    controller.dispose();
    scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadOwnerId() async {
    try {
      final savedOwnerId = await SessionManager.getOwnerId();

      if (savedOwnerId == null || savedOwnerId.trim().isEmpty) {
        debugPrint("❌ Owner ID not found");
        return;
      }

      if (!mounted) return;

      setState(() {
        ownerId = savedOwnerId;
      });

      debugPrint("🤖 AI Owner ID: $ownerId");
    } catch (e) {
      debugPrint("❌ Failed to load owner ID: $e");
    }
  }
  Future<String> _askAI(String question) async {
    try {
      final uri = Uri.parse(
        "https://chatbot.m-techinnovations.com:8060/ask?project=petcare",
      );

      final Map<String, dynamic> requestBody = {
        "question": question,
        "owner_id": int.tryParse(ownerId ?? "0") ?? 0,
      };

      // 🔥 IMPORTANT:
      // Only send session_id after backend has generated one.
      if (sessionId != null && sessionId!.trim().isNotEmpty) {
        requestBody["session_id"] = sessionId;
      }

      debugPrint("========== AI REQUEST ==========");
      debugPrint("URL: $uri");
      debugPrint("Request: ${jsonEncode(requestBody)}");
      debugPrint("================================");

      final response = await http.post(
        uri,
        headers: {
          "Content-Type": "application/json",
          "Accept": "application/json",
        },
        body: jsonEncode(requestBody),
      );

      debugPrint("========== AI RESPONSE ==========");
      debugPrint("Status: ${response.statusCode}");
      debugPrint("Body: ${response.body}");
      debugPrint("=================================");

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw Exception(
          "AI server returned ${response.statusCode}",
        );
      }

      final Map<String, dynamic> data =
      jsonDecode(response.body) as Map<String, dynamic>;

      // 🔥 Backend generates session ID.
      final returnedSessionId =
      data["session_id"]?.toString();

      if (returnedSessionId != null &&
          returnedSessionId.trim().isNotEmpty) {
        sessionId = returnedSessionId;

        debugPrint(
          "🤖 AI SESSION ID: $sessionId",
        );
      }

      final answer =
      data["answer"]?.toString().trim();

      if (answer == null || answer.isEmpty) {
        return "Sorry, I couldn't find an answer to that.";
      }

      return answer;
    } catch (e) {
      debugPrint("❌ AI API Error: $e");

      rethrow;
    }
  }
  @override
  Widget build(BuildContext context) {

    return Scaffold(
      appBar: AppBar(
        elevation: 0,
        centerTitle: false,
        titleSpacing: 0,
        title: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.smart_toy_outlined,
                color: Colors.blue,
              ),
            ),

            const SizedBox(width: 12),

            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  "SafeMyPet AI",
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                  ),
                ),

                Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: Colors.green,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      "Online",
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
      body: Column(
        children: [

          const Divider(),

          Expanded(
            child: ListView.builder(
              controller: scrollController,
              padding: const EdgeInsets.only(top: 10, bottom: 10),
              itemCount: messages.length + (isTyping ? 1 : 0),
              itemBuilder: (context, index) {
                if (isTyping && index == messages.length) {
                  return const TypingBubble();
                }

                return ChatBubble(
                  message: messages[index],
                );
              },
            ),
          ),

          _buildMessageBox(),
        ],
      ),
    );
  }
  void _showPetSelector() {
    showModalBottomSheet(
      context: context,
      builder: (context) {
        return ListView.builder(
          itemCount: widget.pets.length,
          itemBuilder: (context, index) {
            final pet = widget.pets[index];

            return ListTile(
              leading: CircleAvatar(
                backgroundImage: NetworkImage(
                  pet["Photo"] ?? "",
                ),
              ),
              title: Text(pet["PetName"] ?? ""),
              subtitle: Text(
                pet["BreedName"] ?? "",
              ),
              onTap: () {
                Navigator.pop(context);

                setState(() {
                  currentPet = pet;

                  // 🔥 New pet = new AI conversation
                  sessionId = null;

                  messages.clear();
                  conversation.clear();

                  messages.add(
                    AIChatMessage(
                      message:
                      "👋 Hi! I'm ${currentPet["PetName"]}'s AI Assistant.\n\n"
                          "How can I help you today?",
                      isUser: false,
                    ),
                  );
                });
              },
            );
          },
        );
      },
    );
  }

  Widget _buildMessageBox() {
    return SafeArea(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: const BoxDecoration(
          color: Colors.white,
        ),
        child: Row(
          children: [

            Expanded(
              child: TextField(
                controller: controller,
                decoration: InputDecoration(
                  hintText: "Ask anything about your pet...",
                  filled: true,
                  fillColor: Colors.grey.shade100,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(30),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding:
                  const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 14,
                  ),
                ),
                onSubmitted: (_) => sendMessage(),
              ),
            ),

            const SizedBox(width: 10),

            CircleAvatar(
              radius: 24,
              backgroundColor: Colors.blue,
              child: IconButton(
                icon: const Icon(
                  Icons.send,
                  color: Colors.white,
                ),
                onPressed: sendMessage,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> sendMessage([String? quickPrompt]) async {
    final text = quickPrompt ?? controller.text.trim();

    if (text.isEmpty) {
      return;
    }

    // Don't allow another request while AI is responding
    if (isTyping) {
      return;
    }

    if (ownerId == null || ownerId!.trim().isEmpty) {
      _showErrorMessage(
        "Unable to identify your account. Please try again.",
      );
      return;
    }

    if (quickPrompt == null) {
      controller.clear();
    }

    // Add user message
    setState(() {
      messages.add(
        AIChatMessage(
          message: text,
          isUser: true,
        ),
      );

      isTyping = true;
    });

    scrollToBottom();

    try {
      debugPrint("🤖 Sending question: $text");

      final aiResponse = await _askAI(text);

      if (!mounted) return;

      setState(() {
        isTyping = false;

        messages.add(
          AIChatMessage(
            message: aiResponse,
            isUser: false,
          ),
        );
      });

      debugPrint("🤖 AI Answer: $aiResponse");

      scrollToBottom();
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isTyping = false;

        messages.add(
          AIChatMessage(
            message:
            "Sorry, I couldn't connect to the AI assistant right now. "
                "Please check your internet connection and try again.",
            isUser: false,
          ),
        );
      });

      scrollToBottom();
    }
  }
  void _showErrorMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
  void scrollToBottom() {

    Future.delayed(
      const Duration(milliseconds: 100),
          () {

        if (!scrollController.hasClients) return;

        scrollController.animateTo(
          scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );

      },
    );

  }
  void trimConversation() {
    if (conversation.length <= 20) return;

    final systemMessage = conversation.first;

    final recent = conversation.sublist(
      conversation.length - 19,
    );

    conversation
      ..clear()
      ..add(systemMessage)
      ..addAll(recent);
  }
}*/

import 'dart:convert';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';

import '../../session_manager.dart';
import '../ai_model.dart';
import '../prompt_builder.dart';
import '../widget/ai_conversation.dart';

class AIPetAssistantScreen extends StatefulWidget {
  final Map<String, dynamic> selectedPet;
  final List<Map<String, dynamic>> pets;

  const AIPetAssistantScreen({
    super.key,
    required this.selectedPet,
    required this.pets,
  });

  @override
  State<AIPetAssistantScreen> createState() => _AIPetAssistantScreenState();
}

class _AIPetAssistantScreenState extends State<AIPetAssistantScreen> {
  late Map<String, dynamic> currentPet;

  final TextEditingController controller = TextEditingController();
  final ScrollController scrollController = ScrollController();

  final List<AIChatMessage> messages = [];
  final List<AIConversationMessage> conversation = [];

  bool isTyping = false;
  String? sessionId;
  String? ownerId;

  // Gradient Brand Accents (Works dynamically on both Light & Dark themes)
  static const Color accentStart = Color(0xFF6366F1); // Indigo
  static const Color accentEnd = Color(0xFF8B5CF6); // Purple

  @override
  void initState() {
    super.initState();
    currentPet = widget.selectedPet;
    _loadOwnerId();

    conversation.add(
      AIConversationMessage(
        role: "system",
        content: AIPromptBuilder.build(
          pet: currentPet,
          userQuestion: "",
        ),
      ),
    );

    // Simulate initial AI greeting typing on initial frame render
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _simulateInitialGreeting();
    });
  }

  void _simulateInitialGreeting() async {
    setState(() {
      isTyping = true;
    });

    await Future.delayed(const Duration(milliseconds: 1400));
    if (!mounted) return;

    setState(() {
      isTyping = false;
      messages.add(
        AIChatMessage(
          message: "👋 Hi! I'm SafeMyPet AI Assistant for ${currentPet['PetName'] ?? 'your pet'}.\n\n"
              "I can assist you with vaccinations, diet advice, appointments, grooming tips, and training guidance.\n\n"
              "How can I help you today?",
          isUser: false,
        ),
      );
    });

    scrollToBottom();
  }

  @override
  void dispose() {
    controller.dispose();
    scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadOwnerId() async {
    try {
      final savedOwnerId = await SessionManager.getOwnerId();
      if (savedOwnerId == null || savedOwnerId.trim().isEmpty) {
        debugPrint("❌ Owner ID not found");
        return;
      }
      if (!mounted) return;
      setState(() {
        ownerId = savedOwnerId;
      });
    } catch (e) {
      debugPrint("❌ Failed to load owner ID: $e");
    }
  }

  Future<String> _askAI(String question) async {
    try {
      final uri = Uri.parse(
        "https://chatbot.m-techinnovations.com:8060/ask?project=petcare",
      );

      final Map<String, dynamic> requestBody = {
        "question": question,
        "owner_id": int.tryParse(ownerId ?? "0") ?? 0,
      };

      if (sessionId != null && sessionId!.trim().isNotEmpty) {
        requestBody["session_id"] = sessionId;
      }

      final response = await http.post(
        uri,
        headers: {
          "Content-Type": "application/json",
          "Accept": "application/json",
        },
        body: jsonEncode(requestBody),
      );

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw Exception("AI server returned ${response.statusCode}");
      }

      final Map<String, dynamic> data = jsonDecode(response.body);
      final returnedSessionId = data["session_id"]?.toString();

      if (returnedSessionId != null && returnedSessionId.trim().isNotEmpty) {
        sessionId = returnedSessionId;
      }

      final answer = data["answer"]?.toString().trim();
      if (answer == null || answer.isEmpty) {
        return "Sorry, I couldn't find an answer to that.";
      }

      return answer;
    } catch (e) {
      debugPrint("❌ AI API Error: $e");
      rethrow;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final backgroundColor = isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC);

    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: _buildAppBar(isDark),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView.builder(
                controller: scrollController,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                itemCount: messages.length + (isTyping ? 1 : 0),
                itemBuilder: (context, index) {
                  if (isTyping && index == messages.length) {
                    return DynamicTypingBubble(isDark: isDark);
                  }
                  return ChatBubble(
                    message: messages[index],
                    isDark: isDark,
                  );
                },
              ),
            ),
            _buildMessageBox(isDark),
          ],
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(bool isDark) {
    return AppBar(
      backgroundColor: isDark
          ? const Color(0xFF1E293B).withOpacity(0.8)
          : Colors.white.withOpacity(0.9),
      elevation: 0,
      surfaceTintColor: Colors.transparent,
      titleSpacing: 16,
      title: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [accentStart, accentEnd],
              ),
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: accentStart.withOpacity(0.3),
                  blurRadius: 8,
                  spreadRadius: 1,
                )
              ],
            ),
            child: Container(
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF0F172A) : Colors.white,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.auto_awesome_rounded,
                color: accentStart,
                size: 20,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "SafeMyPet's AI Assistant",
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white : const Color(0xFF0F172A),
                ),
              ),
              const SizedBox(height: 2),
              Row(
                children: [
                  Container(
                    width: 7,
                    height: 7,
                    decoration: BoxDecoration(
                      color: const Color(0xFF10B981),
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF10B981).withOpacity(0.5),
                          blurRadius: 4,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    "Always Active",
                    style: TextStyle(
                      fontSize: 11,
                      color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMessageBox(bool isDark) {
    final containerBg = isDark
        ? const Color(0xFF1E293B).withOpacity(0.9)
        : Colors.white;
    final borderColor = isDark
        ? const Color(0xFF334155)
        : const Color(0xFFE2E8F0);
    final hintTextColor = isDark
        ? const Color(0xFF64748B)
        : const Color(0xFF94A3B8);

    return Container(
      margin: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: containerBg,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: borderColor, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(isDark ? 0.3 : 0.05),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: controller,
                    style: TextStyle(
                      color: isDark ? Colors.white : const Color(0xFF0F172A),
                      fontSize: 14,
                    ),
                    decoration: InputDecoration(
                      hintText: "Ask about ${currentPet["PetName"] ?? "your pet"}...",
                      hintStyle: TextStyle(color: hintTextColor, fontSize: 14),
                      filled: false,
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                    ),
                    onSubmitted: (_) => sendMessage(),
                  ),
                ),
                const SizedBox(width: 6),
                GestureDetector(
                  onTap: isTyping ? null : () => sendMessage(),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      gradient: isTyping
                          ? null
                          : const LinearGradient(
                        colors: [accentStart, accentEnd],
                      ),
                      color: isTyping
                          ? (isDark ? Colors.white12 : const Color(0xFFE2E8F0))
                          : null,
                      shape: BoxShape.circle,
                      boxShadow: isTyping
                          ? null
                          : [
                        BoxShadow(
                          color: accentEnd.withOpacity(0.4),
                          blurRadius: 10,
                          offset: const Offset(0, 2),
                        )
                      ],
                    ),
                    child: Icon(
                      Icons.arrow_upward_rounded,
                      color: isTyping
                          ? (isDark ? Colors.white38 : const Color(0xFF94A3B8))
                          : Colors.white,
                      size: 20,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> sendMessage() async {
    final text = controller.text.trim();
    if (text.isEmpty || isTyping) return;

    if (ownerId == null || ownerId!.trim().isEmpty) {
      _showErrorMessage("Unable to identify your account. Please try again.");
      return;
    }

    controller.clear();

    setState(() {
      messages.add(AIChatMessage(message: text, isUser: true));
      isTyping = true;
    });

    scrollToBottom();

    try {
      final aiResponse = await _askAI(text);
      if (!mounted) return;

      setState(() {
        isTyping = false;
        messages.add(AIChatMessage(message: aiResponse, isUser: false));
      });

      scrollToBottom();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        isTyping = false;
        messages.add(
          AIChatMessage(
            message: "Sorry, I couldn't connect right now. Please check your internet connection.",
            isUser: false,
          ),
        );
      });
      scrollToBottom();
    }
  }

  void _showErrorMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        backgroundColor: const Color(0xFFEF4444),
      ),
    );
  }

  void scrollToBottom() {
    Future.delayed(const Duration(milliseconds: 100), () {
      if (!scrollController.hasClients) return;
      scrollController.animateTo(
        scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
      );
    });
  }
}

class ChatBubble extends StatelessWidget {
  final AIChatMessage message;
  final bool isDark;

  const ChatBubble({
    super.key,
    required this.message,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final isUser = message.isUser;

    final botBubbleBg = isDark ? const Color(0xFF1E293B) : Colors.white;
    final botBorderColor = isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0);
    final botTextColor = isDark ? const Color(0xFFF1F5F9) : const Color(0xFF1E293B);

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment:
        isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
        children: [
          if (!isUser) ...[
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [_AIPetAssistantScreenState.accentStart, _AIPetAssistantScreenState.accentEnd],
                ),
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: _AIPetAssistantScreenState.accentStart.withOpacity(0.3),
                    blurRadius: 6,
                  ),
                ],
              ),
              child: const Icon(
                Icons.auto_awesome_rounded,
                size: 16,
                color: Colors.white,
              ),
            ),
            const SizedBox(width: 10),
          ],
          Flexible(
            child: Column(
              crossAxisAlignment:
              isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    gradient: isUser
                        ? const LinearGradient(
                      colors: [_AIPetAssistantScreenState.accentStart, _AIPetAssistantScreenState.accentEnd],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    )
                        : null,
                    color: isUser ? null : botBubbleBg,
                    border: Border.all(
                      color: isUser ? Colors.transparent : botBorderColor,
                    ),
                    borderRadius: BorderRadius.only(
                      topLeft: const Radius.circular(20),
                      topRight: const Radius.circular(20),
                      bottomLeft: Radius.circular(isUser ? 20 : 4),
                      bottomRight: Radius.circular(isUser ? 4 : 20),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(isDark ? 0.2 : 0.04),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Text(
                    message.message,
                    style: TextStyle(
                      color: isUser ? Colors.white : botTextColor,
                      fontSize: 14.5,
                      height: 1.45,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Text(
                    DateFormat("hh:mm a").format(message.createdAt),
                    style: TextStyle(
                      color: isDark ? const Color(0xFF64748B) : const Color(0xFF94A3B8),
                      fontSize: 10,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (isUser) ...[
            const SizedBox(width: 10),
            Container(
              width: 32,
              height: 32,
              decoration: const BoxDecoration(
                color: Color(0xFF10B981),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.person_rounded,
                size: 18,
                color: Colors.white,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class DynamicTypingBubble extends StatefulWidget {
  final bool isDark;

  const DynamicTypingBubble({super.key, required this.isDark});

  @override
  State<DynamicTypingBubble> createState() => _DynamicTypingBubbleState();
}

class _DynamicTypingBubbleState extends State<DynamicTypingBubble>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final botBubbleBg = widget.isDark ? const Color(0xFF1E293B) : Colors.white;
    final botBorderColor = widget.isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0);

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [_AIPetAssistantScreenState.accentStart, _AIPetAssistantScreenState.accentEnd],
              ),
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: _AIPetAssistantScreenState.accentStart.withOpacity(0.3),
                  blurRadius: 6,
                ),
              ],
            ),
            child: const Icon(
              Icons.auto_awesome_rounded,
              size: 16,
              color: Colors.white,
            ),
          ),
          const SizedBox(width: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: botBubbleBg,
              border: Border.all(color: botBorderColor),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(20),
                topRight: Radius.circular(20),
                bottomLeft: Radius.circular(4),
                bottomRight: Radius.circular(20),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: List.generate(3, (index) {
                return AnimatedBuilder(
                  animation: _controller,
                  builder: (context, child) {
                    final delay = index * 0.2;
                    final value =
                    ((_controller.value - delay) % 1.0).clamp(0.0, 1.0);
                    final scale = 0.5 + (0.5 * (1 - (value - 0.5).abs() * 2));

                    return Transform.scale(
                      scale: scale,
                      child: Container(
                        margin: const EdgeInsets.symmetric(horizontal: 2.5),
                        width: 7,
                        height: 7,
                        decoration: const BoxDecoration(
                          color: _AIPetAssistantScreenState.accentStart,
                          shape: BoxShape.circle,
                        ),
                      ),
                    );
                  },
                );
              }),
            ),
          ),
        ],
      ),
    );
  }
}
