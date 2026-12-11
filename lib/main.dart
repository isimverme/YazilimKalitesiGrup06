import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';

import 'data/db/database_helper.dart';
import 'features/products/providers/product_provider.dart';
import 'features/products/presentation/screens/product_list_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  DatabaseHelper.initDatabaseFactory();
  runApp(const StokTakipApp());
}

/// Stok Takip Uygulaması kök widget'ı.
///
/// Kişi 4 kimlik doğrulama ve rota yapısını entegre edene kadar geçici olarak
/// doğrudan [ProductListScreen] ekranını admin modunda açar.
class StokTakipApp extends StatelessWidget {
  const StokTakipApp({super.key, this.isAdmin = true});

  final bool isAdmin;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: <SingleChildWidget>[
        ChangeNotifierProvider<ProductProvider>(
          create: (_) => ProductProvider(),
        ),
      ],
      child: MaterialApp(
        title: 'Stok Takip',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
          useMaterial3: true,
        ),
        home: ProductListScreen(isAdmin: isAdmin),
      ),
    );
  }
}
