import 'package:flutter/material.dart';
import '../models/nutrition.dart';
import '../services/nutrition_api.dart';

class MealEditor extends StatefulWidget {
  const MealEditor({super.key});

  @override
  State<MealEditor> createState() => _MealEditorState();
}

class _MealEditorState extends State<MealEditor> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _mealName = TextEditingController(text: 'Comida');
  final List<_FoodRow> rows = [ _FoodRow() ];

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

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    final items = rows.map((r) => FoodItem(
          name: r.name.text,
          kcal: double.tryParse(r.kcal.text) ?? 0.0,
          protein: double.tryParse(r.protein.text) ?? 0.0,
          carbs: double.tryParse(r.carbs.text) ?? 0.0,
          fat: double.tryParse(r.fat.text) ?? 0.0,
        )).toList();
    final meal = MealEntry(name: _mealName.text, items: items);
    Navigator.of(context).pop(meal);
  }

  Future<void> _searchAndFill(BuildContext context, _FoodRow row) async {
    final qCtrl = TextEditingController(text: row.name.text);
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
                        final ok = await showDialog<bool>(context: ctx2, builder: (gctx) {
                          return AlertDialog(
                            title: const Text('Cantidad (gramos)'),
                             content: TextField(controller: gramsCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Gramos', hintText: '0')),
                            actions: [
                              TextButton(onPressed: () => Navigator.of(gctx).pop(false), child: const Text('Cancelar')),
                              ElevatedButton(onPressed: () => Navigator.of(gctx).pop(true), child: const Text('Usar')),
                            ],
                          );
                        });
                          if (ok == true) {
                          final grams = double.tryParse(gramsCtrl.text) ?? 100.0;
                          final scale = grams / 100.0;
                          // fill row with scaled values
                          row.name.text = '${it.name} (${grams.round()}g)';
                          row.kcal.text = (it.kcal * scale).toStringAsFixed(1);
                          row.protein.text = (it.protein * scale).toStringAsFixed(1);
                          row.carbs.text = (it.carbs * scale).toStringAsFixed(1);
                          row.fat.text = (it.fat * scale).toStringAsFixed(1);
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Añadir comida')),
      body: Form(
        key: _formKey,
        child: ListView(padding: const EdgeInsets.all(12), children: [
          TextFormField(controller: _mealName, decoration: const InputDecoration(labelText: 'Nombre de la comida')),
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
                    Expanded(child: TextFormField(controller: r.name, decoration: const InputDecoration(labelText: 'Alimento'))),
                    IconButton(icon: const Icon(Icons.search), onPressed: () => _searchAndFill(context, r)),
                    IconButton(icon: const Icon(Icons.delete), onPressed: rows.length > 1 ? () => _removeRow(i) : null)
                  ]),
                   Row(children: [
                    Expanded(child: TextFormField(controller: r.kcal, decoration: const InputDecoration(labelText: 'kcal', hintText: '0'), keyboardType: TextInputType.number)),
                    const SizedBox(width: 8),
                    Expanded(child: TextFormField(controller: r.protein, decoration: const InputDecoration(labelText: 'Protein (g)', hintText: '0'), keyboardType: TextInputType.number)),
                  ]),
                  const SizedBox(height: 8),
                  Row(children: [
                    Expanded(child: TextFormField(controller: r.carbs, decoration: const InputDecoration(labelText: 'Carbs (g)', hintText: '0'), keyboardType: TextInputType.number)),
                    const SizedBox(width: 8),
                    Expanded(child: TextFormField(controller: r.fat, decoration: const InputDecoration(labelText: 'Fat (g)', hintText: '0'), keyboardType: TextInputType.number)),
                  ])
                ]),
              ),
            );
          }),
          const SizedBox(height: 8),
          Row(children: [ElevatedButton.icon(onPressed: _addRow, icon: const Icon(Icons.add), label: const Text('Añadir alimento')), const SizedBox(width: 12), Expanded(child: ElevatedButton(onPressed: _save, child: const Text('Guardar')))]),
          const SizedBox(height: 32),
        ]),
      ),
    );
  }
}

class _FoodRow {
  final TextEditingController name = TextEditingController(text: '');
  final TextEditingController kcal = TextEditingController(text: '');
  final TextEditingController protein = TextEditingController(text: '');
  final TextEditingController carbs = TextEditingController(text: '');
  final TextEditingController fat = TextEditingController(text: '');

  void dispose() {
    name.dispose();
    kcal.dispose();
    protein.dispose();
    carbs.dispose();
    fat.dispose();
  }
}
