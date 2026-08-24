import 'package:flutter/material.dart';

// class TypingBubble extends StatelessWidget {
//   const TypingBubble({super.key});
//
//   @override
//   Widget build(BuildContext context) {
//     return Align(
//       alignment: Alignment.centerLeft,
//       child: Container(
//         margin: const EdgeInsets.all(12),
//         padding: const EdgeInsets.symmetric(
//           horizontal: 16,
//           vertical: 12,
//         ),
//         decoration: BoxDecoration(
//           color: Colors.grey.shade300,
//           borderRadius: BorderRadius.circular(18),
//         ),
//         child: const Text(
//           "AI is typing...",
//           style: TextStyle(fontSize: 14),
//         ),
//       ),
//     );
//   }
// }
import 'package:flutter/material.dart';

class TypingBubble extends StatelessWidget {
  const TypingBubble({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [

          CircleAvatar(
            radius: 18,
            backgroundColor: Colors.blue.shade100,
            child: const Icon(
              Icons.smart_toy,
              color: Colors.blue,
              size: 20,
            ),
          ),

          const SizedBox(width: 8),

          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 18,
              vertical: 14,
            ),
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [

                SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                  ),
                ),

                SizedBox(width: 10),

                Text("Thinking..."),
              ],
            ),
          ),
        ],
      ),
    );
  }
}