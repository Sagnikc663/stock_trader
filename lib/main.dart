import 'package:flutter/material.dart';
import 'package:stock_trader/app/app.dart';
import 'package:stock_trader/app/di.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await setupDependencies();
  runApp(const StockTraderApp());
}
