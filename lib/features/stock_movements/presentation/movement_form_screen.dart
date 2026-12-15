import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_keys.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/validators/app_validators.dart';
import '../../../data/models/product_model.dart';
import '../../../data/models/stock_movement_model.dart';
import '../../../data/models/user_model.dart';
import '../data/stock_repository.dart';
import 'movement_history_screen.dart';

class MovementFormScreen extends StatefulWidget {
  const MovementFormScreen({
    super.key,
    required this.product,
    required this.user,
  });

  final ProductModel product;
  final UserModel user;

  @override
  State<MovementFormScreen> createState() => _MovementFormScreenState();
}

class _MovementFormScreenState extends State<MovementFormScreen> {
  final _form = GlobalKey<FormState>();
  final _quantity = TextEditingController();
  final _note = TextEditingController();
  String _type = StockMovementModel.typeIn;
  String? _error;
  bool _saving = false;

  bool get _isAdjustment => _type == StockMovementModel.typeAdjust;

  @override
  void dispose() {
    _quantity.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || !_form.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await context.read<StockRepository>().recordMovement(
        userId: widget.user.id!,
        productId: widget.product.id!,
        type: _type,
        amount: int.parse(_quantity.text.trim()),
        note: _note.text,
      );
      if (mounted) Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = error is AppException
            ? error.message
            : 'Stok hareketi kaydedilemedi.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_saving,
      child: Scaffold(
        appBar: AppBar(title: const Text('Stok işlemi')),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: Form(
                  key: _form,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        widget.product.name,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      Text('Mevcut stok: ${widget.product.currentStock} adet'),
                      const SizedBox(height: 20),
                      DropdownButtonFormField<String>(
                        key: AppKeys.movementType,
                        initialValue: _type,
                        decoration: const InputDecoration(
                          labelText: 'İşlem türü',
                        ),
                        items: [
                          for (final entry in movementLabels.entries)
                            if (entry.key != StockMovementModel.typeAdjust ||
                                widget.user.isAdmin)
                              DropdownMenuItem(
                                value: entry.key,
                                child: Text(entry.value),
                              ),
                        ],
                        onChanged: _saving
                            ? null
                            : (type) => setState(() {
                                _type = type!;
                                _error = null;
                              }),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        key: AppKeys.movementQuantity,
                        controller: _quantity,
                        enabled: !_saving,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: _isAdjustment
                              ? 'Sayım sonucu (yeni stok)'
                              : 'Miktar',
                        ),
                        validator: _isAdjustment
                            ? AppValidators.validateStock
                            : AppValidators.validateStockMovementQuantity,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        key: AppKeys.movementNote,
                        controller: _note,
                        enabled: !_saving,
                        maxLines: 3,
                        decoration: InputDecoration(
                          labelText: _isAdjustment
                              ? 'Açıklama (zorunlu)'
                              : 'Açıklama (isteğe bağlı)',
                        ),
                        validator: (value) =>
                            _isAdjustment && value!.trim().isEmpty
                            ? 'Sayım düzeltmesi için açıklama girin.'
                            : null,
                      ),
                      if (_error case final String error) ...[
                        const SizedBox(height: 12),
                        Text(
                          error,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                          ),
                        ),
                      ],
                      const SizedBox(height: 20),
                      FilledButton(
                        key: AppKeys.movementSubmit,
                        onPressed: _saving ? null : _save,
                        child: Text(
                          _saving ? 'Kaydediliyor…' : 'Hareketi kaydet',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
