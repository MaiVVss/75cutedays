class Workout {
  String name;
  List<String> exercises;

  Workout({required this.name, required this.exercises});

  Map<String, dynamic> toJson() => {
        'name': name,
        'exercises': exercises,
      };

  factory Workout.fromJson(Map<String, dynamic> j) => Workout(
        name: j['name'] as String? ?? '',
        exercises: (j['exercises'] as List<dynamic>?)?.map((e) => e as String).toList() ?? [],
      );
}
