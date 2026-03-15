import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:confetti/confetti.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as path;
import 'package:intl/intl.dart';
import 'screens/nutrition_home.dart';
import 'screens/training_home.dart';

void main() {
  runApp(const MainApp());
}

enum Plan { hard, medium, soft }

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _selectedIndex = 0;
  final GlobalKey<_ProgressPageState> _progressKey = GlobalKey<_ProgressPageState>();
  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(colors: [Color(0xFFE8F8FF), Color(0xFFFFFFFF)], begin: Alignment.topLeft, end: Alignment.bottomRight),
      ),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          title: Row(mainAxisSize: MainAxisSize.min, children: [
            SvgPicture.asset('assets/images/bow_celeste.svg', width: 28, height: 28),
            const SizedBox(width: 8),
            Text('Cinnamon Roll 75', style: GoogleFonts.pacifico(fontWeight: FontWeight.w600, color: Colors.black)),
            const SizedBox(width: 8),
            SvgPicture.asset('assets/images/bow_white.svg', width: 28, height: 28),
          ]),
        ),
        body: IndexedStack(
          index: _selectedIndex,
          children: [
            const DailyChecklistPage(),
            ProgressPage(key: _progressKey),
            const NutritionHome(),
            const TrainingHome(),
            UserPage(onGotoProgress: () {
              setState(() => _selectedIndex = 1);
              WidgetsBinding.instance.addPostFrameCallback((_) {
                _progressKey.currentState?._loadHistory();
              });
            }),
          ],
        ),
        bottomNavigationBar: BottomNavigationBar(
          currentIndex: _selectedIndex,
          selectedItemColor: const Color(0xFF4FC3F7),
          unselectedItemColor: const Color(0xFFB3E5FC),
          onTap: (i) {
            setState(() => _selectedIndex = i);
            if (i == 1) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                _progressKey.currentState?._loadHistory();
              });
            }
          },
          items: const [
            BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Inicio'),
            BottomNavigationBarItem(icon: Icon(Icons.calendar_today), label: 'Progreso'),
            BottomNavigationBarItem(icon: Icon(Icons.restaurant), label: 'Nutrición'),
            BottomNavigationBarItem(icon: Icon(Icons.fitness_center), label: 'Entreno'),
            BottomNavigationBarItem(icon: Icon(Icons.person), label: 'Usuario'),
          ],
        ),
      ),
    );
  }
}

class UserPage extends StatefulWidget {
  final VoidCallback? onGotoProgress;
  const UserPage({super.key, this.onGotoProgress});

  @override
  State<UserPage> createState() => _UserPageState();
}

class _UserPageState extends State<UserPage> {
  int kcalTarget = 0;
  int proteinTarget = 0;
  int carbsTarget = 0;
  int fatTarget = 0;

  @override
  void initState() {
    super.initState();
    _loadTargets();
  }

  Future<void> _loadTargets() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      kcalTarget = prefs.getInt('target_kcal') ?? 0;
      proteinTarget = prefs.getInt('target_protein') ?? 0;
      carbsTarget = prefs.getInt('target_carbs') ?? 0;
      fatTarget = prefs.getInt('target_fat') ?? 0;
    });
  }

  Future<void> _editTargets() async {
    double weight = 70.0;
    String activity = 'Media';
    String deficit = 'Medio';
    List<String> goals = [];

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx2, setState) => AlertDialog(
          title: const Text('Configurar Objetivos'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  initialValue: weight.toString(),
                  decoration: const InputDecoration(labelText: 'Peso actual (kg)', hintText: '0'),
                  keyboardType: TextInputType.number,
                  onChanged: (v) => weight = double.tryParse(v) ?? 70.0,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: activity,
                  decoration: const InputDecoration(labelText: 'Rutina semanal (Intensidad)'),
                  items: ['Baja', 'Media', 'Alta', 'Muy Alta'].map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
                  onChanged: (v) => setState(() => activity = v ?? 'Media'),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: deficit,
                  decoration: const InputDecoration(labelText: 'Déficit pretendido'),
                  items: ['Bajo', 'Medio', 'Alto'].map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
                  onChanged: (v) => setState(() => deficit = v ?? 'Medio'),
                ),
                const SizedBox(height: 12),
                const Text('Objetivos generales:', style: TextStyle(fontWeight: FontWeight.bold)),
                ...['Subir peso', 'Bajar peso', 'Comer saludable', 'Nuevos hábitos'].map((g) => CheckboxListTile(
                      title: Text(g),
                      value: goals.contains(g),
                      onChanged: (v) => setState(() {
                        if (v == true) goals.add(g); else goals.remove(g);
                      }),
                    )),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
            ElevatedButton(
              onPressed: () {
                // Calculation Logic (Simplified Mifflin-St Jeor + Adjustments)
                double bmr = 10 * weight + 6.25 * 170 - 5 * 25 + 5; // Placeholder defaults for height/age/gender
                double factor = activity == 'Baja' ? 1.2 : activity == 'Media' ? 1.5 : activity == 'Alta' ? 1.7 : 1.9;
                double tdee = bmr * factor;
                
                double adjust = 0;
                if (goals.contains('Bajar peso')) {
                   adjust = deficit == 'Bajo' ? -250 : deficit == 'Medio' ? -500 : -750;
                } else if (goals.contains('Subir peso')) {
                   adjust = 300;
                }
                
                int totalKcal = (tdee + adjust).round();
                int p = (weight * 2.0).round(); // 2g/kg
                int f = (weight * 0.8).round(); // 0.8g/kg
                int c = ((totalKcal - (p * 4) - (f * 9)) / 4).round();
                
                Navigator.pop(ctx, {'kcal': totalKcal, 'p': p, 'c': c, 'f': f});
              },
              child: const Text('Calcular y Guardar'),
            ),
          ],
        ),
      ),
    ).then((res) async {
      if (res != null) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setInt('target_kcal', res['kcal']);
        await prefs.setInt('target_protein', res['p']);
        await prefs.setInt('target_carbs', res['c']);
        await prefs.setInt('target_fat', res['f']);
        await _loadTargets();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 16),
          Row(
            children: [
              CircleAvatar(radius: 36, backgroundColor: const Color(0xFFFFFFFF), child: const Icon(Icons.person, size: 36, color: Color(0xFF4FC3F7))),
              const SizedBox(width: 16),
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: const [
                Text('Usuario', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black)),
                SizedBox(height: 4),
                Text('maia@example.com', style: TextStyle(color: Colors.black54)),
              ])
            ],
          ),
          const SizedBox(height: 24),
          Card(
            color: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10), side: const BorderSide(color: Color(0xFFBEEFFF))),
            child: ListTile(
              leading: const Icon(Icons.restaurant_menu, color: Color(0xFF4FC3F7)),
              title: const Text('Objetivos nutricionales', style: TextStyle(color: Colors.black)),
              subtitle: Text('Cal: $kcalTarget kcal · P: ${proteinTarget}g · C: ${carbsTarget}g · F: ${fatTarget}g', style: const TextStyle(color: Colors.black54)),
              onTap: _editTargets,
            ),
          ),
          const SizedBox(height: 24),
          Card(
            color: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10), side: const BorderSide(color: Color(0xFFBEEFFF))),
            child: ListTile(
              leading: const Icon(Icons.settings, color: Color(0xFF4FC3F7)),
              title: const Text('Ajustes', style: TextStyle(color: Colors.black)),
              subtitle: const Text('Opciones de la app', style: TextStyle(color: Colors.black54)),
              onTap: () {},
            ),
          ),
        ],
      ),
    );
  }
}

class ProgressPage extends StatefulWidget {
  const ProgressPage({super.key});

  @override
  State<ProgressPage> createState() => _ProgressPageState();
}

class _ProgressPageState extends State<ProgressPage> {
  Map<DateTime, double> history = {};
  bool loading = true;

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final keys = prefs.getKeys();
    final Map<DateTime, double> map = {};
    for (final k in keys) {
      if (!k.startsWith('checklist_')) continue;
      final datePart = k.substring('checklist_'.length);
      try {
        final date = DateTime.parse(datePart);
        final raw = prefs.getString(k);
        if (raw == null) continue;
        final List<dynamic> data = jsonDecode(raw);
        if (data.isEmpty) {
          map[DateTime(date.year, date.month, date.day)] = 0.0;
        } else {
          final ok = data.where((e) => e == true).length;
          map[DateTime(date.year, date.month, date.day)] = ok / data.length;
        }
      } catch (_) {
        // ignore malformed
      }
    }
    setState(() {
      history = map;
      loading = false;
    });
  }

  double _percentFor(DateTime d) {
    final key = DateTime(d.year, d.month, d.day);
    return history[key] ?? 0.0;
  }

  int _currentStreak() {
    int streak = 0;
    var day = DateTime.now();
    while (true) {
      final p = _percentFor(day);
      if (p >= 1.0) {
        streak++;
        day = day.subtract(const Duration(days: 1));
      } else {
        break;
      }
    }
    return streak;
  }

  int _bestStreak({int days = 365}) {
    final today = DateTime.now();
    int best = 0, cur = 0;
    for (int i = days - 1; i >= 0; i--) {
      final d = DateTime(today.year, today.month, today.day).subtract(Duration(days: i));
      if (_percentFor(d) >= 1.0) {
        cur++;
        if (cur > best) best = cur;
      } else {
        cur = 0;
      }
    }
    return best;
  }

  @override
  Widget build(BuildContext context) {
    final today = DateTime.now();
    final days = List.generate(75, (i) => DateTime(today.year, today.month, today.day).add(Duration(days: i)));
    final completed = days.where((d) => _percentFor(d) >= 1.0).length;
    final current = _currentStreak();
    final best = _bestStreak(days: 365);

    return Scaffold(
      appBar: AppBar(title: const Text('Progreso — Calendario')),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.all(12.0),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  Text('Completados: $completed/75', style: Theme.of(context).textTheme.titleMedium),
                  Column(crossAxisAlignment: CrossAxisAlignment.end, children: [Text('Racha actual: $current'), Text('Mejor racha: $best')])
                ]),
                const SizedBox(height: 12),
                Row(children: [
                  _legend(const Color(0xFF4FC3F7), 'Completado'),
                  const SizedBox(width: 8),
                  _legend(const Color(0xFFB3E5FC), 'Parcial'),
                  const SizedBox(width: 8),
                  _legend(const Color(0xFFFFFFFF), 'Nada'),
                ]),
                const SizedBox(height: 12),
                Expanded(
                  child: GridView.count(
                    crossAxisCount: 7,
                    mainAxisSpacing: 6,
                    crossAxisSpacing: 6,
                    children: days.map((d) {
                      final p = _percentFor(d);
                      final color = p >= 1.0 ? const Color(0xFF4FC3F7) : (p > 0.0 ? const Color(0xFFB3E5FC) : const Color(0xFFF5F7FA));
                      return Tooltip(
                        message: '${d.toIso8601String().split('T').first} — ${(p * 100).round()}%',
                        child: InkWell(
                          onTap: () => _showDayDetails(d),
                          child: Container(
                            decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(6)),
                            alignment: Alignment.center,
                            child: Text('${d.day}', style: const TextStyle(color: Colors.black, fontSize: 12)),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                )
              ]),
            ),
    );
  }

  Future<void> _showDayDetails(DateTime date) async {
    final prefs = await SharedPreferences.getInstance();
    final dayKey = DateFormat('yyyy-MM-dd').format(date);
    final detailsKey = 'details_$dayKey';
    final raw = prefs.getString(detailsKey);
    Map<String, dynamic> details = raw != null ? jsonDecode(raw) : {};

    final noteCtrl = TextEditingController(text: details['note'] ?? '');
    final weightCtrl = TextEditingController(text: details['weight'] ?? '');
    String? photoPath = details['photo'];

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx2, setState) => AlertDialog(
          title: Text('Detalles: ${DateFormat('dd/MM/yyyy').format(date)}'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (photoPath != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8.0),
                    child: Image.file(File(photoPath!), height: 150, fit: BoxFit.cover),
                  ),
                ElevatedButton.icon(
                  onPressed: () async {
                    final picker = ImagePicker();
                    final picked = await picker.pickImage(source: ImageSource.gallery);
                    if (picked != null) {
                      final appDir = await getApplicationDocumentsDirectory();
                      final fileName = path.basename(picked.path);
                      final savedImage = await File(picked.path).copy('${appDir.path}/$fileName');
                      setState(() => photoPath = savedImage.path);
                    }
                  },
                  icon: const Icon(Icons.photo_camera),
                  label: const Text('Foto de progreso'),
                ),
                TextField(controller: noteCtrl, decoration: const InputDecoration(labelText: 'Nota')),
                TextField(controller: weightCtrl, decoration: const InputDecoration(labelText: 'Peso (kg)', hintText: '0'), keyboardType: TextInputType.number),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
            ElevatedButton(
              onPressed: () async {
                details['note'] = noteCtrl.text;
                details['weight'] = weightCtrl.text;
                details['photo'] = photoPath;
                await prefs.setString(detailsKey, jsonEncode(details));
                Navigator.pop(ctx);
              },
              child: const Text('Guardar'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _legend(Color color, String label) => Row(children: [Container(width: 18, height: 12, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3))), const SizedBox(width: 6), Text(label, style: const TextStyle(color: Colors.black87))]);
}

class MainApp extends StatelessWidget {
  const MainApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Cinnamon Roll 75',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.light().copyWith(
        textTheme: GoogleFonts.quicksandTextTheme(ThemeData.light().textTheme).apply(bodyColor: Colors.black, displayColor: Colors.black),
        scaffoldBackgroundColor: const Color(0xFFFFFFFF),
        appBarTheme: const AppBarTheme(backgroundColor: Colors.transparent, centerTitle: true, foregroundColor: Colors.black),
        colorScheme: const ColorScheme.light(primary: Color(0xFF4FC3F7), secondary: Color(0xFFB3E5FC)),
        cardColor: const Color(0xFFFFFFFF),
        floatingActionButtonTheme: const FloatingActionButtonThemeData(backgroundColor: Color(0xFF4FC3F7), foregroundColor: Colors.white),
      ),
      home: const HomeShell(),
    );
  }
}

class DailyChecklistPage extends StatefulWidget {
  const DailyChecklistPage({super.key});

  @override
  State<DailyChecklistPage> createState() => _DailyChecklistPageState();
}

class _DailyChecklistPageState extends State<DailyChecklistPage> {
  late Plan selectedPlan;
  late List<String> items;
  late List<bool> checked;
  late String todayKey;
  int currentStreak = 0;
  int bestStreak = 0;
  late ConfettiController _confettiController;

  @override
  void initState() {
    super.initState();
    selectedPlan = Plan.hard;
    items = _itemsForPlan(selectedPlan);
    checked = List<bool>.filled(items.length, false);
    final now = DateTime.now();
    todayKey = 'checklist_${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    _confettiController = ConfettiController(duration: const Duration(seconds: 2));
    _loadPrefsAndChecklist();
  }

  @override
  void dispose() {
    _confettiController.dispose();
    super.dispose();
  }

  Future<void> _loadPrefsAndChecklist() async {
    final prefs = await SharedPreferences.getInstance();
    final planStr = prefs.getString('selected_plan');
    if (planStr != null) selectedPlan = _planFromString(planStr);
    items = _itemsForPlan(selectedPlan);
    checked = List<bool>.filled(items.length, false);

    final raw = prefs.getString(todayKey);
    if (raw != null) {
      try {
        final List<dynamic> data = jsonDecode(raw);
        setState(() {
          checked = data.map((e) => e == true).toList().cast<bool>();
          if (checked.length != items.length) checked = List<bool>.filled(items.length, false);
        });
      } catch (_) {
        // ignore
      }
    } else {
      setState(() {});
    }
    await _computeStreaks(prefs);
  }

  Future<void> _computeStreaks(SharedPreferences prefs) async {
    final Map<DateTime, double> map = {};
    for (final k in prefs.getKeys()) {
      if (!k.startsWith('checklist_')) continue;
      final datePart = k.substring('checklist_'.length);
      try {
        final date = DateTime.parse(datePart);
        final raw = prefs.getString(k);
        if (raw == null) continue;
        final List<dynamic> data = jsonDecode(raw);
        final ok = data.where((e) => e == true).length;
        map[DateTime(date.year, date.month, date.day)] = data.isEmpty ? 0.0 : ok / data.length;
      } catch (_) {}
    }

    // current streak
    int streak = 0;
    var day = DateTime.now();
    while (true) {
      final key = DateTime(day.year, day.month, day.day);
      final p = map[key] ?? 0.0;
      if (p >= 1.0) {
        streak++;
        day = day.subtract(const Duration(days: 1));
      } else {
        break;
      }
    }

    // best streak in last year
    final today = DateTime.now();
    int best = 0, cur = 0;
    for (int i = 0; i < 365; i++) {
      final d = DateTime(today.year, today.month, today.day).subtract(Duration(days: i));
      final p = map[DateTime(d.year, d.month, d.day)] ?? 0.0;
      if (p >= 1.0) {
        cur++;
        if (cur > best) best = cur;
      } else {
        cur = 0;
      }
    }

    setState(() {
      currentStreak = streak;
      bestStreak = best;
    });
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(todayKey, jsonEncode(checked));
  }

  void _toggle(int index, bool? value) {
    setState(() {
      checked[index] = value == true;
    });
    _save();
    // If all items are now completed, play confetti
    if (checked.every((c) => c)) {
      _confettiController.play();
    }
  }

  void _reset() {
    setState(() {
      checked = List<bool>.filled(items.length, false);
    });
    _save();
  }

  @override
  Widget build(BuildContext context) {
    final percent = items.isEmpty ? 0.0 : checked.where((c) => c).length / items.length;
    return Stack(
      children: [
        ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: const Color(0xFFF5F7FA),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFBEEFFF)),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              // circular percent
                  SizedBox(
                width: 96,
                height: 96,
                child: Stack(alignment: Alignment.center, children: [
                  CircularProgressIndicator(value: percent, strokeWidth: 8, backgroundColor: const Color(0xFFF0F4F8), valueColor: const AlwaysStoppedAnimation(Color(0xFF4FC3F7))),
                  Text('${(percent * 100).round()}%', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.black)),
                ]),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(_planToLabel(selectedPlan), style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold, color: Colors.black, fontSize: 20)),
                  const SizedBox(height: 6),
                  Text('Checklist diario', style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Colors.black54)),
                  const SizedBox(height: 12),
                  Row(children: [
                    ElevatedButton.icon(style: ElevatedButton.styleFrom(backgroundColor: Colors.transparent), onPressed: () async {
                      final result = await Navigator.of(context).push<Plan>(MaterialPageRoute(builder: (_) => PlanSelectionPage(current: selectedPlan)));
                      if (result != null && result != selectedPlan) {
                        setState(() {
                          selectedPlan = result;
                          items = _itemsForPlan(selectedPlan);
                          checked = List<bool>.filled(items.length, false);
                        });
                        final prefs = await SharedPreferences.getInstance();
                        await prefs.setString('selected_plan', _planToString(selectedPlan));
                        _save();
                      }
                    }, icon: const Icon(Icons.flag, color: Color(0xFF4FC3F7)), label: const Text('Plan', style: TextStyle(color: Colors.black87))),
                    const SizedBox(width: 8),
                    OutlinedButton(onPressed: _reset, style: OutlinedButton.styleFrom(foregroundColor: Colors.black87), child: const Text('Reset')),
                  ])
                ]),
              )
            ]),
          ]),
        ),

          ...List.generate(items.length, (index) {
          final title = items[index];
          return AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeOut,
            color: checked[index] ? const Color(0xFFB3E5FC) : Colors.transparent,
            child: Card(
              color: Colors.white,
              elevation: 2,
              margin: const EdgeInsets.symmetric(vertical: 8),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10), side: BorderSide(color: Colors.blue.shade50)),
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                leading: GestureDetector(
                  onTap: () => _toggle(index, !checked[index]),
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 300),
                    transitionBuilder: (child, anim) => ScaleTransition(scale: anim, child: child),
                    child: checked[index]
                        ? Container(key: ValueKey('checked_$index'), padding: const EdgeInsets.all(6), decoration: BoxDecoration(color: const Color(0xFF81D4FA), shape: BoxShape.circle), child: const Icon(Icons.check, color: Colors.white))
                        : Container(key: ValueKey('idle_$index'), padding: const EdgeInsets.all(6), decoration: BoxDecoration(color: Color.fromRGBO(255, 255, 255, 0.6), shape: BoxShape.circle), child: const Icon(Icons.fitness_center, color: Color(0xFF4FC3F7))),
                  ),
                ),
                title: Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Colors.black87)),
                subtitle: AnimatedOpacity(duration: const Duration(milliseconds: 200), opacity: checked[index] ? 0.6 : 1.0, child: const Text('Toca para completar', style: TextStyle(color: Colors.black54))),
                trailing: Text(checked[index] ? 'Hecho' : '', style: const TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
                onTap: () => _toggle(index, !checked[index]),
              ),
            ),
          );
        }),

        const SizedBox(height: 12),
        Row(children: [
          Expanded(child: OutlinedButton.icon(onPressed: _reset, icon: const Icon(Icons.refresh, color: Color(0xFF4FC3F7)), label: const Text('Reset', style: TextStyle(color: Colors.black87)))),
          const SizedBox(width: 12),
          Expanded(
              child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF4FC3F7), foregroundColor: Colors.black),
                  onPressed: () {
                    final allDone = checked.every((c) => c);
                    final snack = allDone ? '¡Completado por hoy!' : 'Aún faltan items.';
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(snack)));
                  },
                  icon: const Icon(Icons.check_circle_outline),
                  label: const Text('Revisar'))),
        ]),
        const SizedBox(height: 24),
      ],
        ),
        // confetti overlay
        Positioned.fill(
          child: IgnorePointer(
            ignoring: true,
            child: Align(
              alignment: Alignment.topCenter,
              child: ConfettiWidget(
                confettiController: _confettiController,
                blastDirectionality: BlastDirectionality.explosive,
                shouldLoop: false,
                emissionFrequency: 0.05,
                numberOfParticles: 30,
                maxBlastForce: 20,
                minBlastForce: 5,
                gravity: 0.3,
              ),
            ),
          ),
        ),
      ],
    );
  }

  List<String> _itemsForPlan(Plan p) {
    switch (p) {
      case Plan.hard:
        return ['Workout (45 min)', 'Second workout (45 min)', 'Follow diet / no alcohol', 'Drink 1 gallon water', 'Read 10 pages'];
      case Plan.medium:
        return ['Workout (45 min)', 'Second workout (optional)', 'Follow diet / no alcohol', 'Drink 1 gallon water', 'Read 10 pages'];
      case Plan.soft:
        return ['Workout (30 min)', 'Follow diet / moderate', 'Drink 0.5 gallon water', 'Read 10 pages'];
    }
  }

  String _planToString(Plan p) => p.toString().split('.').last;

  Plan _planFromString(String s) {
    switch (s) {
      case 'hard':
        return Plan.hard;
      case 'medium':
        return Plan.medium;
      case 'soft':
        return Plan.soft;
      default:
        return Plan.hard;
    }
  }

  String _planToLabel(Plan p) {
    switch (p) {
      case Plan.hard:
        return 'Hard';
      case Plan.medium:
        return 'Medium';
      case Plan.soft:
        return 'Soft';
    }
  }
}

class PlanSelectionPage extends StatefulWidget {
  final Plan current;
  const PlanSelectionPage({super.key, required this.current});

  @override
  State<PlanSelectionPage> createState() => _PlanSelectionPageState();
}

class _PlanSelectionPageState extends State<PlanSelectionPage> {
  late Plan selected;

  @override
  void initState() {
    super.initState();
    selected = widget.current;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Seleccionar plan')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            DropdownButtonFormField<Plan>(
              initialValue: selected,
              decoration: const InputDecoration(labelText: 'Plan'),
              items: Plan.values.map((p) {
                return DropdownMenuItem<Plan>(
                  value: p,
                  child: Text(p == Plan.hard
                      ? 'Hard'
                      : p == Plan.medium
                          ? 'Medium'
                          : 'Soft'),
                );
              }).toList(),
              onChanged: (v) => setState(() => selected = v ?? selected),
            ),
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: ElevatedButton(
                onPressed: () => Navigator.of(context).pop(selected),
                child: const Text('Guardar'),
              ),
            )
          ],
        ),
      ),
    );
  }
}
