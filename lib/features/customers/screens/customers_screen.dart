import 'package:material_ui/material_ui.dart';

import '../../../shared/widgets/widgets.dart';
import '../widgets/add_contact_sheet.dart';

/// Placeholder: Agent B replaces the contents and keeps the name.
class CustomersScreen extends StatelessWidget {
  const CustomersScreen({super.key});

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(AppSizes.pagePadding),
    children: [
      PageHeader(
        eyebrow: 'Relationships',
        title: 'Customers',
        action: PrimaryButton(
          label: 'Add',
          icon: AppIcons.add,
          expand: false,
          onPressed: () => showAddContactSheet(context),
        ),
      ),
      const EmptyState(message: 'The customers list is built in task B1.'),
    ],
  );
}
