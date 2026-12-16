import 'package:flutter_test/flutter_test.dart';
import 'package:diini_app/main.dart';
import 'package:diini_app/services/storage_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('JabraApp renders home screen', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    await StorageService.instance.init();

    await tester.pumpWidget(const JabraApp());
    await tester.pumpAndSettle();

    expect(find.text('JABRA'), findsOneWidget);
  });
}
