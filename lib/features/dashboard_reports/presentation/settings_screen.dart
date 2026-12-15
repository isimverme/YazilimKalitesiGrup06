import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/errors/app_exception.dart';
import '../../../data/models/user_model.dart';
import '../data/demo_repository.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key, required this.user});

  final UserModel user;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _busy = false;

  Future<void> _run(Future<String> Function(DemoRepository) operation) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final message = await operation(context.read<DemoRepository>());
      if (mounted) _showMessage(message);
    } catch (error) {
      if (mounted) {
        _showMessage(
          error is AppException ? error.message : 'İşlem tamamlanamadı.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _showMessage(String message) => ScaffoldMessenger.of(
    context,
  ).showSnackBar(SnackBar(content: Text(message)));

  Future<void> _confirmReset() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Veritabanını sıfırla'),
        content: const Text(
          'Ürünler, stok hareketleri, kategoriler ve tedarikçiler kalıcı olarak silinecek. Kullanıcı hesapları korunacak.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Vazgeç'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Sıfırla'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await _run((repository) async {
      await repository.resetInventory(widget.user.id!);
      return 'Envanter verileri sıfırlandı.';
    });
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_busy,
      child: Scaffold(
        appBar: AppBar(title: const Text('Ayarlar')),
        body: ListView(
          children: [
            if (_busy) const LinearProgressIndicator(),
            ListTile(
              enabled: !_busy && widget.user.isAdmin,
              leading: const Icon(Icons.download_for_offline_outlined),
              title: const Text('Örnek (Demo) Veri Yükle'),
              subtitle: const Text(
                '15 örnek ürün, kategoriler, tedarikçiler ve stok hareketleri.',
              ),
              onTap: () => _run((repository) async {
                final count = await repository.loadDemo(widget.user.id!);
                return count == 0
                    ? 'Örnek kayıtlar zaten yüklü.'
                    : '$count örnek ürün yüklendi.';
              }),
            ),
            ListTile(
              enabled: !_busy && widget.user.isAdmin,
              leading: const Icon(Icons.delete_forever_outlined),
              title: const Text('Veritabanını Sıfırla'),
              onTap: _confirmReset,
            ),
          ],
        ),
      ),
    );
  }
}
