import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/app_routes.dart';
import '../../../core/money.dart';
import '../../../domain/models.dart';
import '../../../domain/repository.dart';
import '../../../l10n/l10n.dart';
import '../../../shared/widgets/widgets.dart';
import '../cubit/quote_editor_cubit.dart';
import '../widgets/add_line_item_sheet.dart';

/// Placeholder: Agent C replaces the contents and keeps the name.
class QuoteEditorScreen extends StatefulWidget {
  const QuoteEditorScreen({super.key, this.quote});

  final Quote? quote;

  @override
  State<QuoteEditorScreen> createState() => _QuoteEditorScreenState();
}

class _QuoteEditorScreenState extends State<QuoteEditorScreen> {
  final _titleController = TextEditingController();
  List<Contact> _contacts = const [];
  bool _contactsLoaded = false;
  bool _titleInitialized = false;

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  Future<void> _loadContacts(BuildContext context) async {
    if (_contactsLoaded) return;
    _contactsLoaded = true;
    final contacts = await context.read<Repository<Contact>>().getAll();
    if (!mounted) return;
    setState(() => _contacts = contacts);
  }

  Future<void> _saveDraft(BuildContext context) async {
    await context.read<QuoteEditorCubit>().saveDraft();
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(context.l10n.quotesDraftSaved)));
  }

  Future<void> _preview(BuildContext context) async {
    final quote = await context.read<QuoteEditorCubit>().saveDraft();
    if (!context.mounted) return;
    await Navigator.of(context)
        .pushNamed(AppRoutes.quotePreview, arguments: quote);
  }

  @override
  Widget build(BuildContext context) {
    _loadContacts(context);
    final demoTitle = context.l10n.quotesDemoTitle;
    if (!_titleInitialized) {
      _titleController.text = widget.quote?.title ?? demoTitle;
      _titleInitialized = true;
    }
    return BlocProvider(
      create: (context) => QuoteEditorCubit(
        context.read<Repository<Quote>>(),
        quote: widget.quote,
        initialTitle: demoTitle,
      ),
      child: BlocBuilder<QuoteEditorCubit, QuoteEditorState>(
        builder: (context, state) => ListView(
          padding: const EdgeInsets.all(AppSizes.pagePadding),
          children: [
            PageHeader(
              eyebrow: 'QuickQuote',
              title: context.l10n.quotesNewQuotation,
              action: SecondaryButton(
                label: context.l10n.quotesSaveDraft,
                onPressed: () => _saveDraft(context),
              ),
            ),
            const SizedBox(height: 16),
            _Stepper(state: state),
            const SizedBox(height: 16),
            PrimaryButton(
              label: context.l10n.quotesPreview,
              onPressed: state.canPreview ? () => _preview(context) : null,
            ),
            const SizedBox(height: 16),
            _DetailsCard(
              state: state,
              contacts: _contacts,
              titleController: _titleController,
            ),
            const SizedBox(height: 12),
            _ItemsCard(state: state),
            const SizedBox(height: 12),
            AppCard(
              child: Column(
                children: [
                  SummaryRow(
                    label: context.l10n.quotesSubtotal,
                    value: formatMoney(state.subtotalCents),
                  ),
                  const SizedBox(height: 8),
                  SummaryRow(label: context.l10n.quotesDiscount, value: '—'),
                  const Divider(height: 24),
                  SummaryRow(
                    label: context.l10n.quotesTotal,
                    value: formatMoney(state.totalCents, decimals: true),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Stepper extends StatelessWidget {
  const _Stepper({required this.state});

  final QuoteEditorState state;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final detailsDone =
        state.contactId != null && state.title.trim().isNotEmpty;
    final itemsDone = state.items.isNotEmpty;
    return Row(
      children: [
        for (final (index, label, done) in [
          (0, context.l10n.quotesStepDetails, detailsDone),
          (1, context.l10n.quotesStepItems, itemsDone),
          (2, context.l10n.quotesStepPreview, false),
        ])
          Expanded(
            child: Row(
              children: [
                Container(
                  width: 28,
                  height: 28,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: done ? colors.accent : colors.surfaceSoft,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: done ? colors.accent : colors.border,
                    ),
                  ),
                  child: done
                      ? AppIcon(
                          AppIcons.check,
                          size: 16,
                          color: colors.onAccent,
                        )
                      : Text(
                          '${index + 1}',
                          style: textTheme.labelSmall?.copyWith(
                            color: colors.textMuted,
                            letterSpacing: 0,
                          ),
                        ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.labelMedium?.copyWith(
                      color: done ? colors.text : colors.textMuted,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _DetailsCard extends StatelessWidget {
  const _DetailsCard({
    required this.state,
    required this.contacts,
    required this.titleController,
  });

  final QuoteEditorState state;
  final List<Contact> contacts;
  final TextEditingController titleController;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<QuoteEditorCubit>();
    final selected = contacts.where((contact) => contact.id == state.contactId);
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            context.l10n.quotesClient,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 12),
          SelectField<Contact>(
            label: context.l10n.quotesClient,
            value: selected.isEmpty ? null : selected.first,
            options: contacts,
            display: (contact) => contact.company == null
                ? contact.name
                : '${contact.name} · ${contact.company}',
            onChanged: (contact) => cubit.setContact(contact.id),
          ),
          const SizedBox(height: 12),
          LabeledField(
            label: context.l10n.quotesTitle,
            controller: titleController,
            hint: context.l10n.quotesTitleHint,
            onChanged: cubit.setTitle,
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: DateField(
                  label: context.l10n.quotesIssueDate,
                  value: state.issueDate,
                  onChanged: cubit.setIssueDate,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: DateField(
                  label: context.l10n.quotesValidUntil,
                  value: state.validUntil,
                  onChanged: cubit.setValidUntil,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ItemsCard extends StatelessWidget {
  const _ItemsCard({required this.state});

  final QuoteEditorState state;

  Future<void> _openSheet(
    BuildContext context, {
    LineItem? item,
    int? index,
  }) async {
    final result = await showLineItemSheet(context, item: item);
    if (result == null || !context.mounted) return;
    final cubit = context.read<QuoteEditorCubit>();
    if (index == null) {
      cubit.addItem(result);
    } else {
      cubit.replaceItem(index, result);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final cubit = context.read<QuoteEditorCubit>();
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              Text(context.l10n.quotesLineItems, style: textTheme.titleMedium),
              Text(
                context.l10n.quotesItemCount(state.items.length),
                style: textTheme.bodySmall,
              ),
              AccentButton(
                label: context.l10n.quotesAddItem,
                onPressed: () => _openSheet(context),
              ),
            ],
          ),
          if (state.items.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 16),
              child: EmptyState(message: context.l10n.quotesAddItemEmpty),
            ),
          for (var index = 0; index < state.items.length; index++) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${index + 1}. ${state.items[index].name}',
                        style: textTheme.titleSmall,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${state.items[index].quantity} × ${formatMoney(state.items[index].unitPriceCents)}',
                        style: textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                Text(
                  formatMoney(state.items[index].totalCents),
                  style: textTheme.titleSmall?.copyWith(color: colors.text),
                ),
                const SizedBox(width: 4),
                PopupMenuButton<String>(
                  icon: AppIcon(AppIcons.more, size: 20),
                  onSelected: (value) {
                    if (value == 'edit') {
                      _openSheet(
                        context,
                        item: state.items[index],
                        index: index,
                      );
                    } else {
                      cubit.removeItem(index);
                    }
                  },
                  itemBuilder: (context) => [
                    PopupMenuItem(
                      value: 'edit',
                      child: Text(context.l10n.quotesEdit),
                    ),
                    PopupMenuItem(
                      value: 'remove',
                      child: Text(context.l10n.quotesRemove),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
