import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import '../models/nutrition.dart';

class MealEditor extends StatefulWidget {
  final MealEntry? initialMeal;
  const MealEditor({super.key, this.initialMeal});

  @override
  State<MealEditor> createState() => _MealEditorState();
}

class _MealEditorState extends State<MealEditor> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _mealName;
  late MealType _selectedType;
  String? _mealPhotoPath;
  List<_FoodRow> rows = [];
  List<FoodItem> _globalIngredients = [];

  @override
  void initState() {
    super.initState();
    _mealName = TextEditingController(text: widget.initialMeal?.name ?? 'Comida');
    _selectedType = widget.initialMeal?.type ?? MealType.desayuno;
    _mealPhotoPath = widget.initialMeal?.photoPath;
    if (widget.initialMeal != null) {
      rows = widget.initialMeal!.items.map((it) => _FoodRow(it)).toList();
    } else {
      rows = [ _FoodRow() ];
    }
    _loadIngredients();
  }

  Future<void> _loadIngredients() async {
    final prefs = await SharedPreferences.getInstance();
    final list = prefs.getStringList('global_ingredients') ?? [];
    setState(() {
      _globalIngredients = list.map((s) => FoodItem.fromJson(jsonDecode(s))).toList();
    });
  }

  @override
  void dispose() {
    _mealName.dispose();
    for (final r in rows) {
      r.dispose();
    }
    super.dispose();
  }

  void _addRow() => setState(() => rows.add(_FoodRow()));

  void _removeRow(int i) {
    setState(() {
      rows[i].dispose();
      rows.removeAt(i);
    });
  }

  Future<void> _pickMealPhoto() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery);
    if (picked != null) {
      final appDir = await getApplicationDocumentsDirectory();
      final fileName = 'meal_${DateTime.now().millisecondsSinceEpoch}.jpg';
      final saved = await File(picked.path).copy('${appDir.path}/$fileName');
      setState(() => _mealPhotoPath = saved.path);
    }
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    final items = rows.where((r) => r.name.text.isNotEmpty).map((r) => FoodItem(
          name: r.name.text,
          kcal: double.tryParse(r.kcal.text) ?? 0.0,
          protein: double.tryParse(r.protein.text) ?? 0.0,
          carbs: double.tryParse(r.carbs.text) ?? 0.0,
          fat: double.tryParse(r.fat.text) ?? 0.0,
        )).toList();
    if (items.isEmpty) return;
    final meal = MealEntry(
      name: _mealName.text, 
      items: items,
      type: _selectedType,
      photoPath: _mealPhotoPath,
      timestamp: widget.initialMeal?.timestamp ?? DateTime.now(),
    );
    Navigator.of(context).pop(meal);
  }

  Future<void> _addNewIngredient(BuildContext context, _FoodRow row) async {
    final n = TextEditingController();
    final k = TextEditingController(text: '');
    final p = TextEditingController(text: '');
    final c = TextEditingController(text: '');
    final f = TextEditingController(text: '');

    final res = await showDialog<bool>(context: context, builder: (ctx) {
      return AlertDialog(
        title: const Text('Nuevo ingrediente'),
        content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: n, decoration: const InputDecoration(labelText: 'Nombre')),
          TextField(controller: k, decoration: const InputDecoration(labelText: 'kcal (por 100g)', hintText: '0'), keyboardType: TextInputType.number),
          TextField(controller: p, decoration: const InputDecoration(labelText: 'Proteína (g)', hintText: '0'), keyboardType: TextInputType.number),
          TextField(controller: c, decoration: const InputDecoration(labelText: 'Carbs (g)', hintText: '0'), keyboardType: TextInputType.number),
          TextField(controller: f, decoration: const InputDecoration(labelText: 'Grasa (g)', hintText: '0'), keyboardType: TextInputType.number),
        ])),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Guardar'))
        ],
      );
    });

    if (res == true && n.text.isNotEmpty) {
      final item = FoodItem(
        name: n.text,
        kcal: double.tryParse(k.text) ?? 0.0,
        protein: double.tryParse(p.text) ?? 0.0,
        carbs: double.tryParse(c.text) ?? 0.0,
        fat: double.tryParse(f.text) ?? 0.0,
      );
      final prefs = await SharedPreferences.getInstance();
      final list = prefs.getStringList('global_ingredients') ?? [];
      list.add(jsonEncode(item.toJson()));
      await prefs.setStringList('global_ingredients', list);
      await _loadIngredients();
      _fillRow(row, item);
    }
  }

  void _fillRow(_FoodRow row, FoodItem item) {
    setState(() {
      row.name.text = item.name;
      row.kcal.text = item.kcal.toStringAsFixed(1);
      row.protein.text = item.protein.toStringAsFixed(1);
      row.carbs.text = item.carbs.toStringAsFixed(1);
      row.fat.text = item.fat.toStringAsFixed(1);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.initialMeal == null ? 'Añadir comida' : 'Editar comida')),
      body: Form(
        key: _formKey,
        child: ListView(padding: const EdgeInsets.all(12), children: [
          Row(
            children: [
              Expanded(child: TextFormField(controller: _mealName, decoration: const InputDecoration(labelText: 'Nombre de la comida'))),
              const SizedBox(width: 8),
              _mealPhotoPath != null 
                ? ClipRRect(borderRadius: BorderRadius.circular(8), child: Image.file(File(_mealPhotoPath!), width: 50, height: 50, fit: BoxFit.cover))
                : IconButton(icon: const Icon(Icons.add_a_photo, color: Color(0xFF4FC3F7)), onPressed: _pickMealPhoto),
            ],
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<MealType>(
            value: _selectedType,
            decoration: const InputDecoration(labelText: 'Tipo de comida'),
            items: MealType.values.map((t) => DropdownMenuItem(value: t, child: Text(t.name.toUpperCase()))).toList(),
            onChanged: (v) => setState(() => _selectedType = v ?? MealType.desayuno),
          ),
          const SizedBox(height: 12),
          ...List.generate(rows.length, (i) {
            final r = rows[i];
            return Card(
              color: Theme.of(context).cardColor,
              margin: const EdgeInsets.symmetric(vertical: 8),
              child: Padding(
                padding: const EdgeInsets.all(8.0),
                child: Column(children: [
                   Row(children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        value: _globalIngredients.any((it) => it.name == r.name.text) ? r.name.text : (r.name.text.isEmpty ? null : null),
                        decoration: const InputDecoration(labelText: 'Ingrediente'),
                        hint: Text(r.name.text.isEmpty ? 'Seleccionar' : r.name.text),
                        items: [
                          ..._globalIngredients.map((it) => DropdownMenuItem(value: it.name, child: Text(it.name))),
                          const DropdownMenuItem(value: '__new__', child: Text('+ Nuevo ingrediente', style: TextStyle(color: Colors.blue))),
                        ],
                        onChanged: (v) {
                          if (v == '__new__') {
                            _addNewIngredient(context, r);
                          } else if (v != null) {
                            final item = _globalIngredients.firstWhere((it) => it.name == v);
                            _fillRow(r, item);
                          }
                        },
                      ),
                    ),
                    IconButton(icon: const Icon(Icons.delete), onPressed: rows.length > 1 ? () => _removeRow(i) : null)
                  ]),
                   Row(children: [
                    Expanded(child: TextFormField(controller: r.kcal, decoration: const InputDecoration(labelText: 'kcal', hintText: '0'), keyboardType: TextInputType.number)),
                    const SizedBox(width: 8),
                    Expanded(child: TextFormField(controller: r.protein, decoration: const InputDecoration(labelText: 'Protein (g)', hintText: '0'), keyboardType: TextInputType.number)),
                  ]),
                  Row(children: [
                    Expanded(child: TextFormField(controller: r.carbs, decoration: const InputDecoration(labelText: 'Carbs (g)', hintText: '0'), keyboardType: TextInputType.number)),
                    const SizedBox(width: 8),
                    Expanded(child: TextFormField(controller: r.fat, decoration: const InputDecoration(labelText: 'Fat (g)', hintText: '0'), keyboardType: TextInputType.number)),
                  ])
                ]),
              ),
            );
          }),
          Row(children: [
            ElevatedButton.icon(onPressed: _addRow, icon: const Icon(Icons.add), label: const Text('Añadir')),
            const SizedBox(width: 8),
            Expanded(child: ElevatedButton(onPressed: _save, child: const Text('Guardar')))
          ]),
        ]),
      ),
    );
  }
}

class _FoodRow {
  final TextEditingController name;
  final TextEditingController kcal;
  final TextEditingController protein;
  final TextEditingController carbs;
  final TextEditingController fat;

  _FoodRow([FoodItem? initial]) 
    : name = TextEditingController(text: initial?.name ?? ''),
      kcal = TextEditingController(text: initial?.kcal.toString() ?? ''),
      protein = TextEditingController(text: initial?.protein.toString() ?? ''),
      carbs = TextEditingController(text: initial?.carbs.toString() ?? ''),
      fat = TextEditingController(text: initial?.fat.toString() ?? '');

  void dispose() {
    name.dispose();
    kcal.dispose();
    protein.dispose();
    carbs.dispose();
    fat.dispose();
  }
}
