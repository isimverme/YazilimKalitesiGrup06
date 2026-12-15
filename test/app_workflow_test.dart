import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:stok_takip/core/constants/app_keys.dart';
import 'package:stok_takip/data/db/database_helper.dart';
import 'package:stok_takip/features/auth_master_data/providers/auth_provider.dart';
import 'package:stok_takip/main.dart';

void main() {
  testWidgets(
    'Yönetici demo yükleyebilir ve personel ürün detayından stok çıkışı yapabilir',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(960, 1060);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);

      final database = DatabaseHelper.inMemory();
      addTearDown(database.close);
      await tester.pumpWidget(StokTakipApp(database: database));

      Future<void> signIn(String username, String password) async {
        final submit = find.byKey(AppKeys.loginSubmit);
        await tester.enterText(find.byKey(AppKeys.loginUsername), username);
        await tester.enterText(find.byKey(AppKeys.loginPassword), password);
        final auth = tester.element(submit).read<AuthProvider>();
        await tester.runAsync(() async {
          await tester.tap(submit);
          final timeout = Stopwatch()..start();
          while (auth.busy && timeout.elapsed < const Duration(seconds: 12)) {
            await Future<void>.delayed(const Duration(milliseconds: 20));
          }
        });
        await _waitFor(tester, find.text('Envanter özeti'));
      }

      await signIn('admin', 'Admin123!');
      await tester.tap(find.text('Ayarlar'));
      await tester.pumpAndSettle();
      final load = find.text('Örnek (Demo) Veri Yükle');
      expect(load, findsOneWidget);
      await tester.runAsync(() async {
        await tester.tap(load);
      });
      await _waitFor(tester, find.text('15 örnek ürün yüklendi.'));
      await tester.binding.handlePopRoute();
      await _waitFor(tester, find.text('15'));

      await tester.tap(find.byTooltip('Çıkış yap'));
      await tester.pumpAndSettle();
      await signIn('staff', 'Staff123!');
      expect(find.text('Ayarlar'), findsNothing);
      await tester.tap(find.text('Ürünler'));
      await _waitFor(tester, find.text('A4 Fotokopi Kâğıdı'));
      expect(find.byKey(AppKeys.addProductFab), findsNothing);
      await tester.tap(find.text('A4 Fotokopi Kâğıdı'));
      await _waitFor(tester, find.text('Stok işlemi'));
      await tester.tap(find.text('Stok işlemi'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(AppKeys.movementType));
      await tester.pumpAndSettle();
      expect(find.text('Sayım düzeltmesi'), findsNothing);
      await tester.tap(find.text('Stok çıkışı').last);
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(AppKeys.movementQuantity), '1');
      await tester.runAsync(
        () => tester.tap(find.byKey(AppKeys.movementSubmit)),
      );
      await _waitFor(tester, find.text('Stok hareketi kaydedildi.'));
      await tester.tap(find.text('Hareket geçmişi'));
      await _waitFor(tester, find.textContaining('62 → 61 adet'));
      expect(tester.takeException(), isNull);
    },
  );
}

Future<void> _waitFor(WidgetTester tester, Finder target) async {
  for (var attempt = 0; attempt < 120; attempt++) {
    await tester.pump(const Duration(milliseconds: 16));
    if (target.evaluate().isNotEmpty) {
      await tester.pumpAndSettle();
      return;
    }
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 25)),
    );
  }
  expect(target, findsOneWidget);
}
