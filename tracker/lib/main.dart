import 'package:flutter/material.dart';

import 'package:provider/provider.dart';
import 'package:tracker/database/habit_database.dart';

import 'pages/home_page.dart';
import 'theme/dark_mode.dart';
import 'theme/light_mode.dart';
import 'theme/theme_provider.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // initilize db
  await HabitDatabase.initDb();
  await HabitDatabase().saveFirstLaunchDate();

  runApp(
    ChangeNotifierProvider(
      create: (context) => ThemeProvider(),
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  // This widget is the root of your application.
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: const HomePage(),
      theme: Provider.of<ThemeProvider>(context).isDarkMode
          ? darkMode
          : lightMode,
    ); // MaterialApp
  }
}
