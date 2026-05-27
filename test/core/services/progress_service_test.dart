import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vaigrantha_user/core/services/progress_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('ProgressService', () {
    test('getProgress returns 0.0 when nothing saved', () async {
      final p = await ProgressService.getProgress('book123');
      expect(p, 0.0);
    });

    test('saveProgress then getProgress returns saved value', () async {
      await ProgressService.saveProgress('book123', 0.75);
      final p = await ProgressService.getProgress('book123');
      expect(p, 0.75);
    });

    test('getCfi returns null when nothing saved', () async {
      final cfi = await ProgressService.getCfi('book123');
      expect(cfi, isNull);
    });

    test('saveCfi then getCfi returns saved value', () async {
      await ProgressService.saveCfi('book123', 'epubcfi(/6/4[chap01]!/4/2/1:0)');
      final cfi = await ProgressService.getCfi('book123');
      expect(cfi, 'epubcfi(/6/4[chap01]!/4/2/1:0)');
    });

    test('different book IDs are isolated', () async {
      await ProgressService.saveProgress('bookA', 0.3);
      await ProgressService.saveProgress('bookB', 0.9);
      expect(await ProgressService.getProgress('bookA'), 0.3);
      expect(await ProgressService.getProgress('bookB'), 0.9);
    });
  });
}
