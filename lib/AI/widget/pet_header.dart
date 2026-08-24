import 'package:flutter/material.dart';

class PetHeader extends StatelessWidget {
  final Map<String, dynamic> pet;
  final VoidCallback onChangePet;

  const PetHeader({
    super.key,
    required this.pet,
    required this.onChangePet,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
        onTap: onChangePet,
        borderRadius: BorderRadius.circular(18),
        child: Container(
      margin: const EdgeInsets.all(12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(.08),
            blurRadius: 10,
          ),
        ],
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: Image.network(
              pet["Photo"] ?? "",
              width: 70,
              height: 70,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) {
                return Container(
                  width: 70,
                  height: 70,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade200,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: const Icon(
                    Icons.pets,
                    size: 36,
                  ),
                );
              },
            ),
          ),

          const SizedBox(width: 15),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  pet["PetName"] ?? "",
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 4),

                Text(
                  "${pet["SpeciesName"]} • ${pet["BreedName"]}",
                ),

                Row(
                  children: [

                    Icon(
                      pet["Gender"] == "M"
                          ? Icons.male
                          : Icons.female,
                      color: pet["Gender"] == "M"
                          ? Colors.blue
                          : Colors.pink,
                      size: 18,
                    ),

                    const SizedBox(width: 4),

                    Text(
                      pet["Gender"] == "M"
                          ? "Male"
                          : "Female",
                    ),

                    const SizedBox(width: 15),

                    const Icon(
                      Icons.monitor_weight_outlined,
                      size: 18,
                    ),

                    const SizedBox(width: 4),

                    Text("${pet["Weight"]} Kg"),
                  ],
                ),
                const SizedBox(height: 10),

          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.green.shade50,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Row(
              children: [

                Icon(
                  Icons.auto_awesome,
                  color: Colors.green,
                  size: 18,
                ),

                SizedBox(width: 8),

                Expanded(
                  child: Text(
                    "AI is ready to answer questions about your pet.",
                    style: TextStyle(
                      fontSize: 13,
                    ),
                  ),
                ),

              ],
            ),
          ),
              ],
            ),
          ),

          const Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [

              Icon(Icons.keyboard_arrow_down_rounded),

              SizedBox(height: 2),

              Text(
                "Change",
                style: TextStyle(fontSize: 11),
              ),

            ],
          ),
        ],
      ),
    ));
  }
}