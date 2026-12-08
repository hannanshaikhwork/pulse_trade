import 'package:flutter/material.dart';
import 'app/app.dart';
import 'core/storage/app_storage.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final storage = await SharedPrefsAppStorage.create();
  runApp(PulseTradeApp(storage: storage));
}
