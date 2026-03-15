import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/workout.dart';
import 'workout_editor.dart';

class TrainingHome extends StatefulWidget {
  const TrainingHome({super.key});

  @override
  State<TrainingHome> createState() => _TrainingHomeState();
}

class _TrainingHomeState extends State<TrainingHome> {
  List<Workout> workouts = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => loading = true);
    final prefs = await SharedPreferences.getInstance();
    final list = prefs.getStringList('workouts') ?? [];
    workouts = list.map((s) {
      try {
        final Map<String, dynamic> j = jsonDecode(s);
        return Workout.fromJson(j);
      } catch (_) {
        // fallback: old plain-name format
        return Workout(name: s, exercises: []);
      }
    }).toList();
    setState(() => loading = false);
  }
  Future<void> _addWorkoutDialog() async {
    final res = await Navigator.of(context).push<Workout>(MaterialPageRoute(builder: (_) => const WorkoutEditor()));
    if (res != null) {
      workouts.add(res);
      final prefs = await SharedPreferences.getInstance();
      final encoded = workouts.map((w) => jsonEncode(w.toJson())).toList();
      await prefs.setStringList('workouts', encoded);
      setState(() {});
    }
  }

  Future<void> _remove(int i) async {
    final prefs = await SharedPreferences.getInstance();
    workouts.removeAt(i);
    final encoded = workouts.map((w) => jsonEncode(w.toJson())).toList();
    await prefs.setStringList('workouts', encoded);
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Entrenamiento 🎀')),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.all(12.0),
              child: Column(children: [
                Card(
                  color: Colors.white,
                  child: ListTile(title: const Text('Rutinas guardadas'), subtitle: Text('${workouts.length} elementos')),
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: ListView.builder(
                    itemCount: workouts.length,
                    itemBuilder: (context, i) => Card(
                      color: Colors.white,
                      margin: const EdgeInsets.symmetric(vertical: 6),
                      child: ListTile(
                        title: Text(workouts[i].name),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('${workouts[i].exercises.length} ejercicios'),
                            ...workouts[i].exercises.take(3).map((e) => Text('• ${e.name} (${e.time}${e.time.isNotEmpty && e.intensity.isNotEmpty ? ' | ' : ''}${e.intensity})', style: const TextStyle(fontSize: 10, color: Colors.black54))),
                            if (workouts[i].exercises.length > 3) const Text('...', style: TextStyle(fontSize: 10, color: Colors.black54)),
                          ],
                        ),
                        trailing: IconButton(icon: const Icon(Icons.delete), onPressed: () => _remove(i)),
                        onTap: () async {
                          final edited = await Navigator.of(context).push<Workout>(MaterialPageRoute(builder: (_) => WorkoutEditor(initial: workouts[i])));
                          if (edited != null) {
                            workouts[i] = edited;
                            final prefs = await SharedPreferences.getInstance();
                            final encoded = workouts.map((w) => jsonEncode(w.toJson())).toList();
                            await prefs.setStringList('workouts', encoded);
                            setState(() {});
                          }
                        },
                      ),
                    ),
                  ),
                ),
              ]),
            ),
      floatingActionButton: FloatingActionButton.extended(onPressed: _addWorkoutDialog, icon: const Icon(Icons.fitness_center), label: const Text('Agregar')), 
    );
  }
}
