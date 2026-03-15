class ExerciseStep {
  String name;
  String time; // e.g. "45 min" or "3 sets x 10"
  String intensity; // e.g. "Alta", "Media", "60kg"

  ExerciseStep({required this.name, this.time = '', this.intensity = ''});

  Map<String, dynamic> toJson() => {
        'name': name,
        'time': time,
        'intensity': intensity,
      };

  factory ExerciseStep.fromJson(Map<String, dynamic> j) => ExerciseStep(
        name: j['name'] as String? ?? '',
        time: j['time'] as String? ?? '',
        intensity: j['intensity'] as String? ?? '',
      );
}

class Workout {
  String name;
  List<ExerciseStep> exercises;

  Workout({required this.name, required this.exercises});

  Map<String, dynamic> toJson() => {
        'name': name,
        'exercises': exercises.map((e) => e.toJson()).toList(),
      };

  factory Workout.fromJson(Map<String, dynamic> j) {
    var exRaw = j['exercises'] as List<dynamic>? ?? [];
    List<ExerciseStep> ex = [];
    for (var item in exRaw) {
      if (item is String) {
        ex.add(ExerciseStep(name: item));
      } else {
        ex.add(ExerciseStep.fromJson(Map<String, dynamic>.from(item as Map)));
      }
    }
    return Workout(
      name: j['name'] as String? ?? '',
      exercises: ex,
    );
  }
}
