import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'state/vehicle_provider.dart';
import 'ui/home_screen.dart';
import 'ui/theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const BusCardBookApp());
}

class BusCardBookApp extends StatelessWidget {
  const BusCardBookApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => VehicleProvider(),
      child: MaterialApp(
        title: '车迷牌簿',
        debugShowCheckedModeBanner: false,
        theme: buildAppTheme(Brightness.light),
        darkTheme: buildAppTheme(Brightness.dark),
        themeMode: ThemeMode.system,
        home: const HomeScreen(),
      ),
    );
  }
}
