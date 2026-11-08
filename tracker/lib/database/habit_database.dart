import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:isar/isar.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:tracker/models/app_settings.dart';
import 'package:tracker/models/habit.dart';

class HabitDatabase extends ChangeNotifier {
  static late Isar isar;
  static SharedPreferences? _preferences;

  /*

  S E T U P

  */

  //I N I T I L I Z E - D A T A B A S E
  static Future<void> initDb() async {
    if (kIsWeb) {
      _preferences = await SharedPreferences.getInstance();
      return;
    }
    final dir = await getApplicationDocumentsDirectory();
    isar = Isar.openSync([HabitSchema, AppSettingsSchema], directory: dir.path);
  }

  // Save first date of app startup (for heatmap)
  Future<void> saveFirstLaunchDate() async {
    if (kIsWeb) {
      await _preferences!.setString(
        'firstLaunchDate',
        _preferences!.getString('firstLaunchDate') ??
            DateTime.now().toIso8601String(),
      );
      return;
    }
    final existingSettings = await isar.appSettings.where().findFirst();
    if (existingSettings == null) {
      final settings = AppSettings()..firstLaunchDate = DateTime.now();
      await isar.writeTxn(() => isar.appSettings.put(settings));
    }
  }

  // Get first date of app startup (for heatmap)
  Future<DateTime?> getFirstLaunchDate() async {
    if (kIsWeb) {
      final date = _preferences!.getString('firstLaunchDate');
      return date == null ? null : DateTime.parse(date);
    }
    final settings = await isar.appSettings.where().findFirst();
    return settings?.firstLaunchDate;
  }
  /*

  C R U D X O P E R A T I O N S

  */

  // LIST OF HABITS
  final List<Habit> currentHabits = [];

  // C R E A T E - add a new habit
  Future<void> addHabit(String habitName) async {
    if (kIsWeb) {
      final habits = _readWebHabits();
      habits.add({
        'id': habits.isEmpty ? 1 : (habits.last['id'] as int) + 1,
        'name': habitName,
        'completedDays': <String>[],
      });
      await _saveWebHabits(habits);
      await readHabits();
      return;
    }
    // create a new habit
    final newHabit = Habit()..name = habitName;

    //save to db
    await isar.writeTxn(() => isar.habits.put(newHabit));

    //re-read from db
    readHabits();
  }

  // R E A D - read saved habits from db
  Future<void> readHabits() async {
    if (kIsWeb) {
      final fetchedHabits = _readWebHabits().map((data) {
        return Habit()
          ..id = data['id'] as int
          ..name = data['name'] as String
          ..completedDays = (data['completedDays'] as List<dynamic>)
              .map((date) => DateTime.parse(date as String))
              .toList();
      }).toList();
      currentHabits
        ..clear()
        ..addAll(fetchedHabits);
      notifyListeners();
      return;
    }
    // fetch all habits frm db
    List<Habit> fetchedHabits = await isar.habits.where().findAll();

    // give to current habits
    currentHabits.clear();
    currentHabits.addAll(fetchedHabits);

    // update UI
    notifyListeners();
  }

  // U P D A T E - check habit on and off
  Future<void> updateHabitCompletion(int id, bool isCompleted) async {
    if (kIsWeb) {
      final habits = _readWebHabits();
      final index = habits.indexWhere((habit) => habit['id'] == id);
      if (index == -1) return;
      final habit = habits[index];
      final completedDays = (habit['completedDays'] as List<dynamic>)
          .cast<String>();
      final today = DateTime.now();
      final todayKey = DateTime(
        today.year,
        today.month,
        today.day,
      ).toIso8601String();
      if (isCompleted && !completedDays.contains(todayKey)) {
        completedDays.add(todayKey);
      } else {
        completedDays.removeWhere(
          (date) => DateTime.parse(date)
              .isAtSameMomentAs(DateTime(today.year, today.month, today.day)),
        );
      }
      await _saveWebHabits(habits);
      await readHabits();
      return;
    }
    // find the specific habit
    final habit = await isar.habits.get(id);

    // update completion status
    if (habit != null) {
      await isar.writeTxn(() async {
        // if habit os completed -> add the current date to the completedDays list
        if (isCompleted && !habit.completedDays.contains(DateTime.now())) {
          // today
          final today = DateTime.now();

          // add the current date if it's not already in the list
          habit.completedDays.add(DateTime(today.year, today.month, today.day));
        }
        // if habit is completed -> remove the current date from the list
        else {
          // remove the current date if habbit is marked as not completed
          habit.completedDays.removeWhere(
            (date) =>
                date.year == DateTime.now().year &&
                date.month == DateTime.now().month &&
                date.day == DateTime.now().day,
          );
        }
        // save the updated habits back to the db
        await isar.habits.put(habit);
      });
    }

    //re-read from db
    readHabits();
  }

  // U P D A T E - update habit name
  Future<void> updateHabitName(int id, String newName) async {
    if (kIsWeb) {
      final habits = _readWebHabits();
      final index = habits.indexWhere((habit) => habit['id'] == id);
      if (index == -1) return;
      final habit = habits[index];
      habit['name'] = newName;
      await _saveWebHabits(habits);
      await readHabits();
      return;
    }
    // find the specific habit
    final habit = await isar.habits.get(id);

    // update name
    if (habit != null) {
      // update name
      habit.name = newName;
      await isar.writeTxn(() async {
        habit.name = newName;
        //save updated anme back to db
        await isar.habits.put(habit);
      });
    }

    //re-read from db
    readHabits();
  }

  // D E L E T E - delete habit
  Future<void> deleteHabit(int id) async {
    if (kIsWeb) {
      final habits = _readWebHabits()
        ..removeWhere((habit) => habit['id'] == id);
      await _saveWebHabits(habits);
      await readHabits();
      return;
    }
    // delete habit from db
    await isar.writeTxn(() async {
      isar.habits.delete(id);
    });

    //re-read from db
    readHabits();
  }

  List<Map<String, dynamic>> _readWebHabits() {
    final json = _preferences!.getString('habits');
    if (json == null) return [];
    return (jsonDecode(json) as List<dynamic>).cast<Map<String, dynamic>>();
  }

  Future<void> _saveWebHabits(List<Map<String, dynamic>> habits) async {
    await _preferences!.setString('habits', jsonEncode(habits));
  }
}
