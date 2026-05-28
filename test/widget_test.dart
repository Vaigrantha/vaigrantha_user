import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vaigrantha_user/main.dart';
import 'package:vaigrantha_user/providers/theme_provider.dart';
import 'package:vaigrantha_user/providers/navigation_provider.dart';
import 'package:vaigrantha_user/providers/library_provider.dart';
import 'package:vaigrantha_user/providers/reader_provider.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('App launches and shows Library tab', (WidgetTester tester) async {
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => ThemeProvider()),
          ChangeNotifierProvider(create: (_) => NavigationProvider()),
          ChangeNotifierProvider(create: (_) => LibraryProvider()),
          ChangeNotifierProvider(create: (_) => ReaderProvider()),
        ],
        child: const VaiGranthaApp(),
      ),
    );
    // Pump once to let synchronous build complete
    await tester.pump();
    // Library label should appear in the navigation bar
    expect(find.text('Library'), findsWidgets);
  });
}
