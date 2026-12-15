import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';

import 'data/db/database_helper.dart';
import 'features/auth_master_data/data/auth_repository.dart';
import 'features/auth_master_data/data/master_data_repository.dart';
import 'features/auth_master_data/presentation/login_screen.dart';
import 'features/auth_master_data/providers/auth_provider.dart';
import 'features/dashboard_reports/data/dashboard_repository.dart';
import 'features/dashboard_reports/data/demo_repository.dart';
import 'features/dashboard_reports/data/report_repository.dart';
import 'features/dashboard_reports/presentation/dashboard_screen.dart';
import 'features/products/data/product_repository.dart';
import 'features/products/providers/product_provider.dart';
import 'features/stock_movements/data/stock_repository.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  DatabaseHelper.initDatabaseFactory();
  runApp(const StokTakipApp());
}

class StokTakipApp extends StatelessWidget {
  const StokTakipApp({super.key, this.database});

  final DatabaseHelper? database;

  @override
  Widget build(BuildContext context) {
    final db = database ?? DatabaseHelper.instance;
    return ChangeNotifierProvider(
      create: (_) => AuthProvider(AuthRepository(db)),
      child: _SessionApp(database: db),
    );
  }
}

class _SessionApp extends StatelessWidget {
  const _SessionApp({required this.database});

  final DatabaseHelper database;

  @override
  Widget build(BuildContext context) {
    final user = context.select((AuthProvider auth) => auth.user);
    final app = MaterialApp(
      title: 'Stok Takip',
      debugShowCheckedModeBanner: false,
      locale: const Locale('tr', 'TR'),
      supportedLocales: const [Locale('tr', 'TR')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xff176d61)),
        inputDecorationTheme: const InputDecorationTheme(
          border: OutlineInputBorder(),
        ),
      ),
      home: user == null ? const LoginScreen() : DashboardScreen(user: user),
    );
    if (user == null) return app;

    final products = ProductRepository(databaseHelper: database);
    final stock = StockRepository(database);
    return MultiProvider(
      key: ValueKey(user.id),
      providers: [
        Provider.value(value: products),
        Provider.value(value: stock),
        Provider(create: (_) => MasterDataRepository(database)),
        Provider(create: (_) => DemoRepository(database)),
        Provider(create: (_) => DashboardRepository(products, stock)),
        Provider(create: (_) => ReportRepository(products, stock)),
        ChangeNotifierProvider(
          create: (_) => ProductProvider(
            repository: products,
            canManageProducts: user.isAdmin,
          ),
        ),
      ],
      child: app,
    );
  }
}
