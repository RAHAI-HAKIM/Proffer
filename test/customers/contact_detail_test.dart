import 'package:flutter_test/flutter_test.dart';
import 'package:proffer/app/app.dart';
import 'package:proffer/app/app_services.dart';
import 'package:proffer/data/app_repositories.dart';
import 'package:proffer/features/customers/cubit/contact_detail_cubit.dart';
import 'package:proffer/features/customers/screens/contact_detail_screen.dart';

import '../support/test_support.dart';

void main() {
  setUpAll(loadFonts);

  group('ContactDetailCubit', () {
    late AppRepositories repos;

    Future<ContactDetailCubit> open(String id) async {
      final cubit = ContactDetailCubit(contactId: id, repositories: repos);
      addTearDown(cubit.close);
      await cubit.load();
      return cubit;
    }

    setUp(() => repos = AppServices.fake().repositories);

    test('loads the contact, its follow-ups, quotes and projects', () async {
      final maya = await open('l01');
      expect(maya.state.contact?.name, 'Maya Chen');
      expect(maya.state.followUps.map((f) => f.id), ['f01']);
      expect(maya.state.projects.map((p) => p.id), ['p01']);
      expect(maya.state.openFollowUps, 1);

      final jonas = await open('l02');
      expect(jonas.state.quotes.map((q) => q.id), ['q01']);
    });
  });

  group('detail screen', () {
    Future<void> openMaya(WidgetTester tester) async {
      usePhone(tester);
      await tester.pumpWidget(const ProfferApp(signedInAs: 'demo'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Customers').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Maya Chen'));
      await tester.pumpAndSettle();
      expect(find.byType(ContactDetailScreen), findsOneWidget);
    }

    testWidgets('a card opens the detail screen', (tester) async {
      await openMaya(tester);
      expect(find.text('Northstar Studio'), findsOneWidget);
      expect(find.text('Website redesign'), findsWidgets);
      expect(tester.takeException(), isNull);
    });
  });
}
