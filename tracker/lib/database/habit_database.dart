import 'package:flutter/cupertino.dart';
import 'package:isar/isar.dart';
import 'package:path_provider/path_provider.dart';

import 'package:tracker/models/app_settings.dart';
import 'package:tracker/models/habit.dart';

class HabitDatabase extends ChangeNotifier {
  static late Isar isar;

  /*

  S E T U P

  */

  //I N I T I L I Z E - D A T A B A S E
  static Future<void> initDb() async {
    final dir = await getApplicationDocumentsDirectory();
    isar = await Isar.openSync([
      HabitSchema,
      AppSettingsSchema,
    ], directory: dir.path);
  }

  // Save first date of app startup (for heatmap)
  Future<void> saveFirstLaunchDate() async {
    final existingSettings = await isar.appSettings.get(0);
    if (firstDate == null) {
      final newFirstDate = AppSettings()
        ..id = 0
        ..firstDate = DateTime.now();
      await isar.writeTxn(() async {
        await isar.appSettings.put(newFirstDate);
      });
    }
  }

  // Get first date of app startup (for heatmap)

  /*

  C R U D X O P E R A T I O N S

  */

  // LIST OF HABITS

  // C R E A T E - add a new habit

  // R E A D - read saved habits from db

  // U P D A T E - check habit on and off

  // U P D A T E - update habit name

  // D E L E T E - delete habit
}
