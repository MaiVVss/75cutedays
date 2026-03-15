import 'dart:convert';

class FoodItem {
  String name;
  double kcal;
  double protein;
  double carbs;
  double fat;

  FoodItem({required this.name, required this.kcal, required this.protein, required this.carbs, required this.fat});

  Map<String, dynamic> toJson() => {
        'name': name,
        'kcal': kcal,
        'protein': protein,
        'carbs': carbs,
        'fat': fat,
      };

  factory FoodItem.fromJson(Map<String, dynamic> j) => FoodItem(
        name: j['name'] as String? ?? '',
        kcal: (j['kcal'] as num?)?.toDouble() ?? 0.0,
        protein: (j['protein'] as num?)?.toDouble() ?? 0.0,
        carbs: (j['carbs'] as num?)?.toDouble() ?? 0.0,
        fat: (j['fat'] as num?)?.toDouble() ?? 0.0,
      );
}

enum MealType { desayuno, almuerzo, snack, cena }

class MealEntry {
  String name;
  List<FoodItem> items;
  MealType type;
  String? photoPath;
  DateTime timestamp;

  MealEntry({
    required this.name,
    required this.items,
    this.type = MealType.snack,
    this.photoPath,
    DateTime? timestamp,
  }) : timestamp = timestamp ?? DateTime.now();

  Map<String, dynamic> toJson() => {
        'name': name,
        'items': items.map((i) => i.toJson()).toList(),
        'type': type.index,
        'photoPath': photoPath,
        'timestamp': timestamp.toIso8601String(),
      };

  factory MealEntry.fromJson(Map<String, dynamic> j) => MealEntry(
        name: j['name'] as String? ?? '',
        items: (j['items'] as List<dynamic>?)?.map((e) => FoodItem.fromJson(Map<String, dynamic>.from(e as Map))).toList() ?? [],
        type: MealType.values[j['type'] as int? ?? MealType.snack.index],
        photoPath: j['photoPath'] as String?,
        timestamp: DateTime.tryParse(j['timestamp'] as String? ?? '') ?? DateTime.now(),
      );
}

class DailyNutrition {
  List<MealEntry> meals;

  DailyNutrition({required this.meals});

  Map<String, dynamic> toJson() => {'meals': meals.map((m) => m.toJson()).toList()};

  factory DailyNutrition.fromJson(Map<String, dynamic> j) => DailyNutrition(
        meals: (j['meals'] as List<dynamic>?)?.map((e) => MealEntry.fromJson(Map<String, dynamic>.from(e as Map))).toList() ?? [],
      );

  String encode() => jsonEncode(toJson());

  static DailyNutrition decode(String raw) {
    try {
      final Map<String, dynamic> j = jsonDecode(raw);
      return DailyNutrition.fromJson(j);
    } catch (_) {
      return DailyNutrition(meals: []);
    }
  }

  double totalCalories() => meals.fold(0.0, (sum, m) => sum + m.items.fold(0.0, (s, it) => s + it.kcal));
  double totalProtein() => meals.fold(0.0, (sum, m) => sum + m.items.fold(0.0, (s, it) => s + it.protein));
  double totalCarbs() => meals.fold(0.0, (sum, m) => sum + m.items.fold(0.0, (s, it) => s + it.carbs));
  double totalFat() => meals.fold(0.0, (sum, m) => sum + m.items.fold(0.0, (s, it) => s + it.fat));
}
