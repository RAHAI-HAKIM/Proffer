import 'package:material_ui/material_ui.dart';

import '../../../core/ids.dart';
import '../../../core/money.dart';
import '../../../domain/models.dart';
import '../../../l10n/l10n.dart';
import '../../../shared/widgets/widgets.dart';

Future<LineItem?> showLineItemSheet(BuildContext context, {LineItem? item}) =>
    showAppSheet<LineItem>(
      context,
      title: item == null
          ? context.l10n.quotesLineItemAddTitle
          : context.l10n.quotesLineItemEditTitle,
      subtitle: context.l10n.quotesLineItemSubtitle,
      builder: (sheetContext) => _LineItemSheet(item: item),
    );

class _LineItemSheet extends StatefulWidget {
  const _LineItemSheet({this.item});

  final LineItem? item;

  @override
  State<_LineItemSheet> createState() => _LineItemSheetState();
}

class _LineItemSheetState extends State<_LineItemSheet> {
  final _nameController = TextEditingController();
  final _quantityController = TextEditingController();
  final _priceController = TextEditingController();
  String _quickSelect = '';

  @override
  void initState() {
    super.initState();
    final item = widget.item;
    _nameController.text = item?.name ?? '';
    _quantityController.text = item?.quantity.toString() ?? '1';
    _priceController.text = item == null
        ? ''
        : formatMoney(item.unitPriceCents, decimals: true).replaceAll(r'$', '');
  }

  @override
  void dispose() {
    _nameController.dispose();
    _quantityController.dispose();
    _priceController.dispose();
    super.dispose();
  }

  int get _quantity => int.tryParse(_quantityController.text.trim()) ?? 0;
  int? get _unitPriceCents => parseCents(_priceController.text);
  int get _lineTotalCents =>
      (_quantity > 0 ? _quantity : 0) *
      ((_unitPriceCents != null && _unitPriceCents! > 0)
          ? _unitPriceCents!
          : 0);
  bool get _isValid =>
      _nameController.text.trim().isNotEmpty &&
      _quantity >= 1 &&
      _unitPriceCents != null &&
      _unitPriceCents! > 0;

  void _chooseQuickSelect(BuildContext context, String value) {
    setState(() {
      _quickSelect = value;
      switch (value) {
        case 'Design':
          _nameController.text = context.l10n.quotesQuickDesignName;
          _priceController.text = '';
        case 'Development':
          _nameController.text = context.l10n.quotesQuickDevelopmentName;
          _priceController.text = '500';
        case 'Consulting':
          _nameController.text = context.l10n.quotesQuickConsultingName;
          _priceController.text = '';
      }
    });
  }

  void _submit(BuildContext context) {
    final name = _nameController.text.trim();
    final quantity = _quantity;
    final unitPriceCents = _unitPriceCents;
    if (name.isEmpty) return;
    if (quantity < 1) return;
    if (unitPriceCents == null || unitPriceCents <= 0) return;

    Navigator.of(context).pop(
      LineItem(
        id: widget.item?.id ?? newId(),
        name: name,
        quantity: quantity,
        unitPriceCents: unitPriceCents,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FieldLabel(context.l10n.quotesQuickSelect),
        ChoiceChipsRow<String>(
          options: const ['Design', 'Development', 'Consulting'],
          value: _quickSelect.isEmpty ? null : _quickSelect,
          display: (value) => switch (value) {
            'Design' => context.l10n.quotesQuickDesign,
            'Development' => context.l10n.quotesQuickDevelopment,
            'Consulting' => context.l10n.quotesQuickConsulting,
            _ => value,
          },
          onChanged: (value) => _chooseQuickSelect(context, value),
          selectedTone: ChipTone.success,
        ),
        const SizedBox(height: 16),
        LabeledField(
          label: context.l10n.quotesItemName,
          controller: _nameController,
          hint: context.l10n.quotesServiceHint,
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: LabeledField(
                label: context.l10n.quotesQuantity,
                controller: _quantityController,
                hint: '1',
                keyboardType: TextInputType.number,
                onChanged: (_) => setState(() {}),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: LabeledField(
                label: context.l10n.quotesUnitPrice,
                controller: _priceController,
                hint: '500',
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                onChanged: (_) => setState(() {}),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        SummaryRow(
          label: context.l10n.quotesLineTotal,
          value: formatMoney(_lineTotalCents, decimals: true),
        ),
        const SizedBox(height: 16),
        AccentButton(
          label: item == null
              ? context.l10n.quotesAddToQuote
              : context.l10n.quotesSaveItem,
          onPressed: _isValid ? () => _submit(context) : null,
        ),
      ],
    );
  }
}
