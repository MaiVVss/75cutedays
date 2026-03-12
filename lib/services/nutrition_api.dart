import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/nutrition.dart';

class NutritionApi {
  // Search OpenFoodFacts for a query and return a list of FoodItem (per 100g)
  static Future<List<FoodItem>> searchFoods(String query, {int pageSize = 10}) async {
    final url = Uri.parse('https://world.openfoodfacts.org/cgi/search.pl?search_terms=${Uri.encodeComponent(query)}&search_simple=1&action=process&json=1&page_size=$pageSize');
    try {
      final res = await http.get(url, headers: {'User-Agent': 'CinnamonRoll75/1.0 (flutter_app)'});
      if (res.statusCode != 200) return [];
      final Map<String, dynamic> j = jsonDecode(res.body) as Map<String, dynamic>;
      final List<dynamic> products = j['products'] as List<dynamic>? ?? [];
      final List<FoodItem> out = [];
      for (final p in products) {
        try {
          final Map<String, dynamic> prod = Map<String, dynamic>.from(p as Map);
          final name = (prod['product_name'] as String?) ?? (prod['generic_name'] as String?) ?? (prod['brands'] as String?) ?? '';
          if (name.isEmpty) continue;
          final nutriments = prod['nutriments'] as Map<String, dynamic>? ?? {};
          double kcal = 0.0;
          // prefer energy-kcal_100g
          if (nutriments.containsKey('energy-kcal_100g')) {
            kcal = (nutriments['energy-kcal_100g'] as num).toDouble();
          } else if (nutriments.containsKey('energy_100g')) {
            // energy_100g may be in kJ — convert if seems like kJ
            final val = (nutriments['energy_100g'] as num).toDouble();
            if (val > 900) {
              kcal = val / 4.184;
            } else {
              kcal = val;
            }
          }

          double protein = (nutriments['proteins_100g'] as num?)?.toDouble() ?? (nutriments['protein_100g'] as num?)?.toDouble() ?? 0.0;
          double carbs = (nutriments['carbohydrates_100g'] as num?)?.toDouble() ?? (nutriments['carbohydrates_value'] as num?)?.toDouble() ?? 0.0;
          double fat = (nutriments['fat_100g'] as num?)?.toDouble() ?? 0.0;

          out.add(FoodItem(name: name, kcal: kcal, protein: protein, carbs: carbs, fat: fat));
        } catch (_) {
          // skip malformed product
        }
      }
      return out;
    } catch (e) {
      return [];
    }
  }
}
