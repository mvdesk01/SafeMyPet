import 'package:flutter/material.dart';

class AIAssistantBubble extends StatefulWidget {
  final VoidCallback onTap;

  const AIAssistantBubble({
    super.key,
    required this.onTap,
  });

  @override
  State<AIAssistantBubble> createState() =>
      _AIAssistantBubbleState();
}

class _AIAssistantBubbleState
    extends State<AIAssistantBubble>
    with SingleTickerProviderStateMixin {

  late AnimationController controller;

  @override
  void initState() {
    super.initState();

    controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
      lowerBound: 0.95,
      upperBound: 1.05,
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {

    return ScaleTransition(

      scale: controller,

      child: GestureDetector(

        onTap: widget.onTap,

        child: Material(

          elevation: 10,

          borderRadius: BorderRadius.circular(100),

          child: Container(

            width: 72,
            height: 72,

            decoration: BoxDecoration(

              color: Colors.white,

              borderRadius: BorderRadius.circular(100),

              border: Border.all(
                color: Colors.blue,
                width: 2,
              ),

            ),

            child: const Center(

              child: Text(
                "🐶",
                style: TextStyle(fontSize: 34),
              ),

            ),

          ),

        ),

      ),

    );
  }
}