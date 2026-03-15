import 'package:flutter/material.dart';
import '../models/workout.dart';

class WorkoutEditor extends StatefulWidget {
  final Workout? initial;
  const WorkoutEditor({super.key, this.initial});

  @override
  State<WorkoutEditor> createState() => _WorkoutEditorState();
}

class _WorkoutEditorState extends State<WorkoutEditor> {
  late TextEditingController _name;
  List<_ExerciseRow> _rows = [];

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.initial?.name ?? '');
    final list = widget.initial?.exercises ?? [];
    _rows = list.map((ex) => _ExerciseRow(
      name: TextEditingController(text: ex.name),
      time: TextEditingController(text: ex.time),
      intensity: TextEditingController(text: ex.intensity),
    )).toList();
    if (_rows.isEmpty) _rows.add(_ExerciseRow());
  }

  @override
  void dispose() {
    _name.dispose();
    for (final r in _rows) {
      r.dispose();
    }
    super.dispose();
  }

  void _addExercise() => setState(() => _rows.add(_ExerciseRow()));

  void _removeExercise(int i) {
    setState(() {
      _rows[i].dispose();
      _rows.removeAt(i);
      if (_rows.isEmpty) _rows.add(_ExerciseRow());
    });
  }

  void _save() {
    final name = _name.text.trim();
    if (name.isEmpty) return;
    final exs = _rows
        .where((r) => r.name.text.trim().isNotEmpty)
        .map((r) => ExerciseStep(
              name: r.name.text.trim(),
              time: r.time.text.trim(),
              intensity: r.intensity.text.trim(),
            ))
        .toList();
    final w = Workout(name: name, exercises: exs);
    Navigator.of(context).pop(w);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Editor de rutina')),
      body: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(children: [
          TextField(controller: _name, decoration: const InputDecoration(labelText: 'Nombre de la rutina')),
          const SizedBox(height: 12),
          Expanded(
            child: ListView.builder(
              itemCount: _rows.length,
              itemBuilder: (ctx, i) {
                final r = _rows[i];
                return Card(
                  margin: const EdgeInsets.symmetric(vertical: 8),
                  child: Padding(
                    padding: const EdgeInsets.all(8.0),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Expanded(child: TextField(controller: r.name, decoration: InputDecoration(labelText: 'Ejercicio ${i + 1}'))),
                            IconButton(icon: const Icon(Icons.delete), onPressed: () => _removeExercise(i)),
                          ],
                        ),
                        Row(
                          children: [
                            Expanded(child: TextField(controller: r.time, decoration: const InputDecoration(labelText: 'Tiempo/Reps', hintText: '0'))),
                            const SizedBox(width: 8),
                            Expanded(child: TextField(controller: r.intensity, decoration: const InputDecoration(labelText: 'Intensidad', hintText: '0'))),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          Row(children: [
            ElevatedButton.icon(onPressed: _addExercise, icon: const Icon(Icons.add), label: const Text('Añadir ejercicio')),
            const Spacer(),
            ElevatedButton(onPressed: _save, child: const Text('Guardar')),
          ])
        ]),
      ),
    );
  }
}

class _ExerciseRow {
  final TextEditingController name;
  final TextEditingController time;
  final TextEditingController intensity;

  _ExerciseRow({TextEditingController? name, TextEditingController? time, TextEditingController? intensity})
      : name = name ?? TextEditingController(),
        time = time ?? TextEditingController(),
        intensity = intensity ?? TextEditingController();

  void dispose() {
    name.dispose();
    time.dispose();
    intensity.dispose();
  }
}
