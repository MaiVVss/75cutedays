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
  List<TextEditingController> _ex = [];

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.initial?.name ?? '');
    final list = widget.initial?.exercises ?? [];
    _ex = list.map((s) => TextEditingController(text: s)).toList();
    if (_ex.isEmpty) _ex.add(TextEditingController());
  }

  @override
  void dispose() {
    _name.dispose();
    for (final c in _ex) { c.dispose(); }
    super.dispose();
  }

  void _addExercise() => setState(() => _ex.add(TextEditingController()));

  void _removeExercise(int i) {
    setState(() {
      _ex[i].dispose();
      _ex.removeAt(i);
      if (_ex.isEmpty) _ex.add(TextEditingController());
    });
  }

  void _save() {
    final name = _name.text.trim();
    if (name.isEmpty) return;
    final exs = _ex.map((c) => c.text.trim()).where((s) => s.isNotEmpty).toList();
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
          TextField(controller: _name, decoration: const InputDecoration(labelText: 'Nombre')),
          const SizedBox(height: 12),
          Expanded(
              child: ListView.builder(
            itemCount: _ex.length,
            itemBuilder: (ctx, i) => Row(children: [
              Expanded(child: TextField(controller: _ex[i], decoration: InputDecoration(labelText: 'Ejercicio ${i + 1}'))),
              IconButton(icon: const Icon(Icons.delete), onPressed: () => _removeExercise(i))
            ]),
          )),
          Row(children: [ElevatedButton.icon(onPressed: _addExercise, icon: const Icon(Icons.add), label: const Text('Añadir ejercicio')), const Spacer(), ElevatedButton(onPressed: _save, child: const Text('Guardar'))])
        ]),
      ),
    );
  }
}
