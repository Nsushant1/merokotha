import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hamrokotha/features/chat/presentation/widgets/chat_input_bar.dart';
import 'package:hamrokotha/features/customer/presentation/widgets/inquiry_status_tracker.dart';
import 'package:hamrokotha/shared/widgets/login_sheet.dart';
import 'package:hamrokotha/shared/widgets/mk_button.dart';
import 'package:hamrokotha/shared/widgets/mk_map_button.dart';
import 'package:hamrokotha/shared/widgets/mk_search_field.dart';
import 'package:hamrokotha/shared/widgets/mk_section_title.dart';
import 'package:hamrokotha/shared/widgets/price_badge.dart';

Widget _wrap(Widget child) => MaterialApp(home: Scaffold(body: child));

void main() {
  testWidgets('map button exposes a labelled action', (tester) async {
    var tapped = false;
    await tester.pumpWidget(
      _wrap(
        MkMapButton(
          icon: Icons.my_location_rounded,
          tooltip: 'Go to my location',
          onTap: () => tapped = true,
        ),
      ),
    );
    expect(find.bySemanticsLabel('Go to my location'), findsOneWidget);
    await tester.tap(find.byType(MkMapButton));
    expect(tapped, isTrue);
  });

  testWidgets('price badge announces one combined label', (tester) async {
    await tester.pumpWidget(_wrap(const PriceBadge(amount: 25000)));
    expect(find.bySemanticsLabel('Rs. 25,000 per month'), findsOneWidget);
  });

  testWidgets('loading button announces its busy state', (tester) async {
    await tester.pumpWidget(
      _wrap(const MkButton(label: 'Send inquiry', isLoading: true)),
    );
    expect(find.bySemanticsLabel('Send inquiry, loading'), findsOneWidget);
  });

  testWidgets('search field is a labelled, activatable button', (tester) async {
    var opened = false;
    await tester.pumpWidget(
      _wrap(
        MkSearchField.readOnly(
          hint: 'Search rooms',
          onTap: () {
            opened = true;
          },
        ),
      ),
    );
    expect(find.bySemanticsLabel('Search rooms'), findsOneWidget);
    await tester.tap(find.byType(MkSearchField));
    expect(opened, isTrue);
  });

  testWidgets('chat send button is labelled when text is present', (
    tester,
  ) async {
    final ctrl = TextEditingController(text: 'hello');
    addTearDown(ctrl.dispose);
    await tester.pumpWidget(
      _wrap(ChatInputBar(controller: ctrl, onSend: () {}, onImage: () {})),
    );
    await tester.pump();
    expect(find.bySemanticsLabel('Send message'), findsOneWidget);
    expect(find.bySemanticsLabel('Attach photo'), findsOneWidget);
  });

  testWidgets('inquiry tracker announces one group label', (tester) async {
    await tester.pumpWidget(
      _wrap(const InquiryStatusTracker(status: 'pending')),
    );
    expect(find.bySemanticsLabel('Inquiry status: pending'), findsOneWidget);
  });

  testWidgets('login sheet dismiss is a real button', (tester) async {
    await tester.pumpWidget(_wrap(const LoginSheet()));
    expect(find.widgetWithText(TextButton, 'Maybe later'), findsOneWidget);
  });

  testWidgets('section title action is a 48px-minimum button', (tester) async {
    var acted = false;
    await tester.pumpWidget(
      _wrap(
        MkSectionTitle(
          'Explore',
          actionLabel: 'View all',
          onAction: () => acted = true,
        ),
      ),
    );
    final button = tester.widget<TextButton>(
      find.widgetWithText(TextButton, 'View all'),
    );
    expect(button.style?.minimumSize?.resolve({}), const Size(48, 48));
    await tester.tap(find.text('View all'));
    expect(acted, isTrue);
  });
}
