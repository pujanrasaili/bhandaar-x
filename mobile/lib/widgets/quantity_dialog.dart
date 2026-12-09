import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../utils/format.dart';

Future<int?> showQuantityDialog(
  BuildContext context, {
  required String productName,
  required int current,
  required int maximum,
}) {
  return showDialog<int>(
    context: context,
    builder: (_) => _QuantityDialog(
      productName: productName,
      current: current,
      maximum: maximum > 1000000 ? 1000000 : maximum,
    ),
  );
}

class _QuantityDialog extends StatefulWidget {
  const _QuantityDialog({
    required this.productName,
    required this.current,
    required this.maximum,
  });

  final String productName;
  final int current;
  final int maximum;

  @override
  State<_QuantityDialog> createState() => _QuantityDialogState();
}

class _QuantityDialogState extends State<_QuantityDialog> {
  final _formKey = GlobalKey<FormState>();

  late final _controller = TextEditingController(
    text: widget.current.toString(),
  );

  @override
  void initState() {
    super.initState();

    _controller.selection = TextSelection(
      baseOffset: 0,
      extentOffset: _controller.text.length,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;

    Navigator.pop(context, parseWhole(_controller.text));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Enter quantity'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.productName),
            const SizedBox(height: 6),
            Text('Available: ${widget.maximum}'),
            const SizedBox(height: 16),
            TextFormField(
              controller: _controller,
              autofocus: true,
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.done,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(7),
              ],
              decoration: const InputDecoration(labelText: 'Quantity'),
              validator: (value) {
                final quantity = parseWhole(value ?? '');

                if (quantity == null || quantity < 1) {
                  return 'Enter at least 1';
                }

                if (quantity > widget.maximum) {
                  return 'Maximum ${widget.maximum}';
                }

                return null;
              },
              onFieldSubmitted: (_) => _submit(),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: _submit, child: const Text('Apply')),
      ],
    );
  }
}
