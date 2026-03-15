import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart';
import 'dart:io';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import '../models/nutrition.dart';
import '../services/nutrition_api.dart';
import 'meal_editor.dart';

class NutritionHome extends StatefulWidget {
  const NutritionHome({super.key});

  @override
  State<NutritionHome> createState() => _NutritionHomeState();
}

class _NutritionHomeState extends State<NutritionHome> {
  DailyNutrition today = DailyNutrition(meals: []);
  bool loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => loading = true);
    final prefs = await SharedPreferences.getInstance();
    final now = DateTime.now();
    final key = 'nutrition_${now.year}-${now.month.toString().padLeft(2,'0')}-${now.day.toString().padLeft(2,'0')}';
    final raw = prefs.getString(key);
    if (raw != null) {
      today = DailyNutrition.decode(raw);
    } else {
      today = DailyNutrition(meals: []);
    }
    // load recent foods
    await _loadRecent();
    setState(() => loading = false);
  }

  Future<bool> _save() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final now = DateTime.now();
      final key = 'nutrition_${now.year}-${now.month.toString().padLeft(2,'0')}-${now.day.toString().padLeft(2,'0')}';
      final ok = await prefs.setString(key, today.encode());
      if (!ok) debugPrint('Failed to save nutrition for $key');
      return ok;
    } catch (e) {
      debugPrint('Error saving nutrition: $e');
      return false;
    }
  }

  void _addMeal() async {
    final res = await Navigator.of(context).push<MealEntry>(MaterialPageRoute(builder: (_) => const MealEditor()));
    if (res != null) {
      setState(() => today.meals.add(res));
      await _save();
      for (final it in res.items) {
        await _saveRecentFood(it);
        await _saveGlobalIngredient(it);
      }
    }
  }

  void _editMeal(int index) async {
    final res = await Navigator.of(context).push<MealEntry>(MaterialPageRoute(builder: (_) => MealEditor(initialMeal: today.meals[index])));
    if (res != null) {
      setState(() => today.meals[index] = res);
      await _save();
      for (final it in res.items) {
        await _saveRecentFood(it);
        await _saveGlobalIngredient(it);
      }
    }
  }

  Future<void> _searchAndAddDialog() async {
    final qCtrl = TextEditingController();
    List<FoodItem> results = [];
    bool searching = false;

    await showDialog(context: context, builder: (ctx) {
      return StatefulBuilder(builder: (ctx2, setState) {
        return AlertDialog(
          title: const Text('Buscar alimento'),
          content: SizedBox(width: 400, child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: qCtrl, decoration: const InputDecoration(labelText: 'Buscar'), onSubmitted: (_) async {
              setState(() => searching = true);
              results = await NutritionApi.searchFoods(qCtrl.text);
              setState(() => searching = false);
            }),
            const SizedBox(height: 8),
            if (searching) const Center(child: CircularProgressIndicator()),
            if (!searching)
              SizedBox(
                height: 200,
                child: ListView.builder(
                  itemCount: results.length,
                  itemBuilder: (context, i) {
                    final it = results[i];
                    return ListTile(
                      title: Text(it.name),
                      subtitle: Text('${it.kcal.round()} kcal · P:${it.protein}g C:${it.carbs}g F:${it.fat}g'),
                      onTap: () async {
                        final gramsCtrl = TextEditingController(text: '100');
                        final outerNav = Navigator.of(ctx2);
                        final want = await showDialog<bool>(context: ctx2, builder: (gctx) {
                          return AlertDialog(
                            title: const Text('Cantidad (gramos)'),
                             content: TextField(controller: gramsCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Gramos', hintText: '0')),
                            actions: [
                              TextButton(onPressed: () => Navigator.of(gctx).pop(false), child: const Text('Cancelar')),
                              ElevatedButton(onPressed: () => Navigator.of(gctx).pop(true), child: const Text('Usar')),
                            ],
                          );
                        });
                          if (want == true) {
                          final grams = double.tryParse(gramsCtrl.text) ?? 100.0;
                          final scale = grams / 100.0;
                          final scaled = FoodItem(
                            name: '${it.name} (${grams.round()}g)',
                            kcal: it.kcal * scale,
                            protein: it.protein * scale,
                            carbs: it.carbs * scale,
                            fat: it.fat * scale,
                          );
                          final meal = MealEntry(name: scaled.name, items: [scaled]);
                          setState(() => today.meals.add(meal));
                          await _save();
                          await _saveRecentFood(scaled);
                          if (!mounted) return;
                          // close the search dialog
                          outerNav.pop();
                        }
                      },
                    );
                  },
                ),
              )
          ])),
          actions: [TextButton(onPressed: () => Navigator.of(ctx2).pop(), child: const Text('Cerrar'))],
        );
      });
    });
  }

  List<FoodItem> recent = [];

  Future<void> _loadRecent() async {
    final prefs = await SharedPreferences.getInstance();
    final list = prefs.getStringList('recent_foods') ?? [];
    recent = list.map((s) {
      try {
        return FoodItem.fromJson(Map<String, dynamic>.from(jsonDecode(s) as Map));
      } catch (_) {
        return FoodItem(name: '', kcal: 0, protein: 0, carbs: 0, fat: 0);
      }
    }).where((f) => f.name.isNotEmpty).toList();
  }

  Future<void> _saveRecentFood(FoodItem f) async {
    final prefs = await SharedPreferences.getInstance();
    final list = prefs.getStringList('recent_foods') ?? [];
    final encoded = jsonEncode(f.toJson());
    final filtered = [encoded, ...list.where((s) => s != encoded)];
    final trimmed = filtered.take(20).toList();
    await prefs.setStringList('recent_foods', trimmed);
    await _loadRecent();
  }

  Future<void> _saveGlobalIngredient(FoodItem f) async {
    final prefs = await SharedPreferences.getInstance();
    final list = prefs.getStringList('global_ingredients') ?? [];
    Map<String, FoodItem> library = { for (var s in list) FoodItem.fromJson(jsonDecode(s)).name: FoodItem.fromJson(jsonDecode(s)) };
    library[f.name] = f;
    await prefs.setStringList('global_ingredients', library.values.map((i) => jsonEncode(i.toJson())).toList());
  }

  Future<void> _quickAddDialog() async {
    final nameCtrl = TextEditingController();
    final kcalCtrl = TextEditingController(text: '0');
    final pCtrl = TextEditingController(text: '0');
    final cCtrl = TextEditingController(text: '0');
    final fCtrl = TextEditingController(text: '0');
    MealType qType = MealType.snack;
    String? qPhotoPath;

    final res = await showDialog<bool>(context: context, builder: (ctx) {
      return StatefulBuilder(builder: (ctx2, setState) {
        return AlertDialog(
          title: const Text('Entrada rápida'),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Row(
                children: [
                  Expanded(child: TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Nombre'))),
                  const SizedBox(width: 8),
                  qPhotoPath != null 
                    ? ClipRRect(borderRadius: BorderRadius.circular(4), child: Image.file(File(qPhotoPath!), width: 40, height: 40, fit: BoxFit.cover))
                    : IconButton(icon: const Icon(Icons.add_a_photo, size: 20), onPressed: () async {
                        final picker = ImagePicker();
                        final picked = await picker.pickImage(source: ImageSource.gallery);
                        if (picked != null) {
                          final appDir = await getApplicationDocumentsDirectory();
                          final fileName = 'quick_${DateTime.now().millisecondsSinceEpoch}.jpg';
                          final saved = await File(picked.path).copy('${appDir.path}/$fileName');
                          setState(() => qPhotoPath = saved.path);
                        }
                      }),
                ],
              ),
              DropdownButtonFormField<MealType>(
                value: qType,
                decoration: const InputDecoration(labelText: 'Tipo'),
                items: MealType.values.map((t) => DropdownMenuItem(value: t, child: Text(t.name.toUpperCase()))).toList(),
                onChanged: (v) => setState(() => qType = v ?? MealType.snack),
              ),
              TextField(controller: kcalCtrl, decoration: const InputDecoration(labelText: 'kcal', hintText: '0'), keyboardType: TextInputType.number),
              TextField(controller: pCtrl, decoration: const InputDecoration(labelText: 'Protein (g)', hintText: '0'), keyboardType: TextInputType.number),
              TextField(controller: cCtrl, decoration: const InputDecoration(labelText: 'Carbs (g)', hintText: '0'), keyboardType: TextInputType.number),
              TextField(controller: fCtrl, decoration: const InputDecoration(labelText: 'Fat (g)', hintText: '0'), keyboardType: TextInputType.number),
            ]),
          ),
          actions: [TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Cancelar')), ElevatedButton(onPressed: () => Navigator.of(ctx).pop(true), child: const Text('Añadir'))],
        );
      });
    });
    if (res == true) {
      final item = FoodItem(
        name: nameCtrl.text,
        kcal: double.tryParse(kcalCtrl.text) ?? 0.0,
        protein: double.tryParse(pCtrl.text) ?? 0.0,
        carbs: double.tryParse(cCtrl.text) ?? 0.0,
        fat: double.tryParse(fCtrl.text) ?? 0.0,
      );
      final meal = MealEntry(
        name: 'Quick: ${nameCtrl.text}', 
        items: [item],
        type: qType,
        photoPath: qPhotoPath,
        timestamp: DateTime.now(),
      );
      setState(() => today.meals.add(meal));
      final ok = await _save();
      await _saveRecentFood(item);
      if (!mounted) return;
      if (!ok) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('No se pudo guardar la comida')));
    }
  }

  void _removeMeal(int i) async {
    setState(() => today.meals.removeAt(i));
    final ok = await _save();
    if (!mounted) return;
    if (!ok) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('No se pudo actualizar')));
  }

  @override
  Widget build(BuildContext context) {
    final kcal = today.totalCalories();
    final protein = today.totalProtein();
    final carbs = today.totalCarbs();
    final fat = today.totalFat();

    return Scaffold(
      appBar: AppBar(title: const Text('Nutrición')),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.all(12.0),
              child: Column(children: [
                Card(
                  color: Theme.of(context).cardColor,
                  child: Padding(
                    padding: const EdgeInsets.all(12.0),
                          child: Row(children: [
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text('Calorías: ${kcal.round()}', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                          const SizedBox(height: 8),
                          Wrap(spacing: 12, runSpacing: 4, children: [
                            Text('Protein: ${protein.round()}g', style: Theme.of(context).textTheme.bodySmall),
                            Text('Carbs: ${carbs.round()}g', style: Theme.of(context).textTheme.bodySmall),
                            Text('Fat: ${fat.round()}g', style: Theme.of(context).textTheme.bodySmall)
                          ])
                        ]),
                      ),
                      Column(children: [
                        ElevatedButton.icon(onPressed: _quickAddDialog, icon: const Icon(Icons.flash_on), label: const Text('Quick add')),
                        const SizedBox(height: 8),
                        ElevatedButton.icon(onPressed: _searchAndAddDialog, icon: const Icon(Icons.add), label: const Text('Añadir comida')),
                      ])
                    ]),
                  ),
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: ListView.builder(
                    itemCount: today.meals.length,
                    itemBuilder: (context, i) {
                      final m = today.meals[i];
                      final sumK = m.items.fold(0.0, (s, it) => s + it.kcal);
                      return Card(
                        color: Theme.of(context).cardColor,
                        margin: const EdgeInsets.symmetric(vertical: 6),
                        child: ListTile(
                          leading: m.photoPath != null 
                              ? ClipRRect(borderRadius: BorderRadius.circular(4), child: Image.file(File(m.photoPath!), width: 40, height: 40, fit: BoxFit.cover))
                              : CircleAvatar(backgroundColor: const Color(0xFFB3E5FC), child: Icon(_typeIcon(m.type), size: 20, color: const Color(0xFF4FC3F7))),
                          title: Row(
                            children: [
                              Text(m.name, style: Theme.of(context).textTheme.bodyLarge),
                              const Spacer(),
                              Text(DateFormat('HH:mm').format(m.timestamp), style: const TextStyle(fontSize: 12, color: Colors.black54)),
                            ],
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('${m.type.name.toUpperCase()} • ${m.items.length} items — ${sumK.round()} kcal', style: Theme.of(context).textTheme.bodySmall?.copyWith(fontWeight: FontWeight.bold)),
                              ...m.items.map((it) => Text('• ${it.name}: ${it.kcal.round()}kcal (P:${it.protein}g C:${it.carbs}g F:${it.fat}g)', style: const TextStyle(fontSize: 10, color: Colors.black54))),
                            ],
                          ),
                          trailing: IconButton(icon: const Icon(Icons.delete), onPressed: () => _removeMeal(i)),
                          onTap: () => _editMeal(i),
                        ),
                      );
                    },
                  ),
                )
              ]),
            ),
      floatingActionButton: FloatingActionButton.extended(onPressed: _addMeal, label: const Text('Agregar comida'), icon: const Icon(Icons.restaurant)),
    );
  }

  IconData _typeIcon(MealType t) {
    switch (t) {
      case MealType.desayuno: return Icons.wb_sunny;
      case MealType.almuerzo: return Icons.lunch_dining;
      case MealType.snack: return Icons.apple;
      case MealType.cena: return Icons.nights_stay;
    }
  }
}
