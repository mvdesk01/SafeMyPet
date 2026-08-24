// // service/pet_cache_manager.dart//akss
// import 'dart:convert';
// import 'package:shared_preferences/shared_preferences.dart';
//
// class PetCacheManager {
//   static const _petsKey = "cached_pets";
//
//   /// Save pets to cache
//   static Future<void> savePets(List<Map<String, dynamic>> pets) async {
//     final prefs = await SharedPreferences.getInstance();
//     final jsonString = jsonEncode(pets);
//     await prefs.setString(_petsKey, jsonString);
//   }
//
//   /// Load pets from cache
//   static Future<List<Map<String, dynamic>>?> loadPets() async {
//     final prefs = await SharedPreferences.getInstance();
//     final jsonString = prefs.getString(_petsKey);
//
//     if (jsonString == null || jsonString.isEmpty) return null;
//
//     final decoded = jsonDecode(jsonString) as List;
//     return decoded.cast<Map<String, dynamic>>();
//   }
//
//   /// Clear cache
//   static Future<void> clearPets() async {
//     final prefs = await SharedPreferences.getInstance();
//     await prefs.remove(_petsKey);
//   }
// }
