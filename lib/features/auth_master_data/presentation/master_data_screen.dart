import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_keys.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/widgets/async_content.dart';
import '../../../data/models/user_model.dart';
import '../data/master_data_repository.dart';

class MasterDataScreen extends StatefulWidget {
  const MasterDataScreen({super.key, required this.kind, required this.user});

  final MasterDataKind kind;
  final UserModel user;

  @override
  State<MasterDataScreen> createState() => _MasterDataScreenState();
}

class _MasterDataScreenState extends State<MasterDataScreen> {
  late var _entries = _load();

  Future<List<MasterDataEntry>> _load() =>
      context.read<MasterDataRepository>().getEntries(widget.kind);

  void _refresh() => setState(() {
    _entries = _load();
  });

  Future<void> _edit([MasterDataEntry? entry]) async {
    final repository = context.read<MasterDataRepository>();
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => _MasterDataEditor(
        entry: entry,
        kind: widget.kind,
        onSave: (value) => repository.save(widget.user.id!, widget.kind, value),
      ),
    );
    if (saved == true && mounted) _refresh();
  }

  Future<void> _delete(MasterDataEntry entry) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Kaydı sil'),
        content: Text('“${entry.name}” silinsin mi?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Vazgeç'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Sil'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await context.read<MasterDataRepository>().delete(
        widget.user.id!,
        widget.kind,
        entry.id!,
      );
      if (mounted) _refresh();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error is AppException ? error.message : 'Kayıt silinemedi.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.kind.title)),
      floatingActionButton: widget.user.isAdmin
          ? FloatingActionButton.extended(
              onPressed: _edit,
              icon: const Icon(Icons.add),
              label: const Text('Yeni kayıt'),
            )
          : null,
      body: AsyncContent(
        future: _entries,
        onRetry: _refresh,
        builder: (entries) => entries.isEmpty
            ? const Center(child: Text('Henüz kayıt yok.'))
            : ListView.builder(
                padding: const EdgeInsets.only(bottom: 88),
                itemCount: entries.length,
                itemBuilder: (context, index) {
                  final entry = entries[index];
                  final details = [
                    entry.description,
                    entry.phone,
                    entry.email,
                  ].nonNulls.join(' · ');
                  return ListTile(
                    title: Text(entry.name),
                    subtitle: details.isEmpty ? null : Text(details),
                    trailing: widget.user.isAdmin
                        ? Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                tooltip: 'Düzenle',
                                onPressed: () => _edit(entry),
                                icon: const Icon(Icons.edit_outlined),
                              ),
                              IconButton(
                                tooltip: 'Sil',
                                onPressed: () => _delete(entry),
                                icon: const Icon(Icons.delete_outline),
                              ),
                            ],
                          )
                        : null,
                  );
                },
              ),
      ),
    );
  }
}

class _MasterDataEditor extends StatefulWidget {
  const _MasterDataEditor({
    required this.entry,
    required this.kind,
    required this.onSave,
  });

  final MasterDataEntry? entry;
  final MasterDataKind kind;
  final Future<void> Function(MasterDataEntry) onSave;

  @override
  State<_MasterDataEditor> createState() => _MasterDataEditorState();
}

class _MasterDataEditorState extends State<_MasterDataEditor> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.entry?.name);
  late final _description = TextEditingController(
    text: widget.entry?.description,
  );
  late final _phone = TextEditingController(text: widget.entry?.phone);
  late final _email = TextEditingController(text: widget.entry?.email);
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    _phone.dispose();
    _email.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || !_form.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.onSave(
        MasterDataEntry(
          id: widget.entry?.id,
          name: _name.text,
          description: _description.text,
          phone: _phone.text,
          email: _email.text,
        ),
      );
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = error is AppException ? error.message : 'Kayıt kaydedilemedi.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_saving,
      child: AlertDialog(
        scrollable: true,
        title: Text(widget.entry == null ? 'Yeni kayıt' : 'Kaydı düzenle'),
        content: Form(
          key: _form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                key: AppKeys.masterDataName,
                controller: _name,
                enabled: !_saving,
                decoration: const InputDecoration(labelText: 'Ad'),
                validator: (value) =>
                    value!.trim().isEmpty ? 'Adı girin.' : null,
              ),
              if (widget.kind == MasterDataKind.category)
                TextFormField(
                  key: AppKeys.masterDataDescription,
                  controller: _description,
                  enabled: !_saving,
                  decoration: const InputDecoration(labelText: 'Açıklama'),
                )
              else ...[
                TextFormField(
                  key: AppKeys.masterDataPhone,
                  controller: _phone,
                  enabled: !_saving,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(labelText: 'Telefon'),
                ),
                TextFormField(
                  key: AppKeys.masterDataEmail,
                  controller: _email,
                  enabled: !_saving,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(labelText: 'E-posta'),
                ),
              ],
              if (_error case final String error)
                Text(
                  error,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: _saving ? null : () => Navigator.pop(context),
            child: const Text('Vazgeç'),
          ),
          FilledButton(
            onPressed: _saving ? null : _save,
            child: Text(_saving ? 'Kaydediliyor…' : 'Kaydet'),
          ),
        ],
      ),
    );
  }
}
