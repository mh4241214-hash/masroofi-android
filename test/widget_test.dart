import 'package:flutter_test/flutter_test.dart';
import 'package:masroofi/main.dart';
import 'package:masroofi/models/expense.dart';
import 'package:masroofi/services/storage_service.dart';
import 'package:masroofi/utils/formatters.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Formatters & Week Calculation', () {
    test('weekStartSaturday returns Saturday for any day of the Arab week', () {
      // Dec 25, 2026 is Friday -> week starts Saturday Dec 19, 2026
      final friday = DateTime(2026, 12, 25);
      expect(weekStartSaturday(friday), DateTime(2026, 12, 19));

      // Dec 19, 2026 is Saturday -> stays Dec 19, 2026
      final saturday = DateTime(2026, 12, 19);
      expect(weekStartSaturday(saturday), DateTime(2026, 12, 19));

      // Dec 20, 2026 is Sunday -> Saturday Dec 19, 2026
      final sunday = DateTime(2026, 12, 20);
      expect(weekStartSaturday(sunday), DateTime(2026, 12, 19));
    });

    test('formatNumber formats thousands and strips trailing decimals', () {
      expect(formatNumber(12000), '12,000');
      expect(formatNumber(150.5), '150.5');
      expect(formatNumber(-350), '-350');
    });
  });

  group('MasroofiStore', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    test('deducts daily expenses from monthly salary accurately', () async {
      final store = MasroofiStore();
      await store.init();
      await store.completeOnboarding(salary: 10000, currency: 'ج.م');

      final day = DateTime(2026, 12, 20, 12, 0);
      await store.addExpense(
        Expense(
          id: '1',
          title: 'فطار',
          amount: 120,
          category: ExpenseCategory.food,
          dateTime: day,
        ),
      );
      await store.addExpense(
        Expense(
          id: '2',
          title: 'مواصلات',
          amount: 80,
          category: ExpenseCategory.transport,
          dateTime: day,
        ),
      );

      expect(store.totalForDay(day), 200);
      expect(store.totalForMonth(day), 200);
      expect(store.remainingForMonth(day), 9800);

      // Delete & restore
      final removed = await store.deleteExpense('1');
      expect(removed?.id, '1');
      expect(store.remainingForMonth(day), 9920);

      await store.restoreExpense(removed!);
      expect(store.remainingForMonth(day), 9800);
    });

    test('builds Arabic weekly summary report with grouped days', () async {
      final store = MasroofiStore();
      await store.init();
      await store.completeOnboarding(salary: 8000, currency: 'ج.م');

      final sat = DateTime(2026, 12, 19, 10, 0);
      final mon = DateTime(2026, 12, 21, 14, 0);
      await store.addExpense(
        Expense(
          id: 'w1',
          title: 'سوبرماركت',
          amount: 500,
          category: ExpenseCategory.family,
          dateTime: sat,
        ),
      );
      await store.addExpense(
        Expense(
          id: 'w2',
          title: 'بنزين',
          amount: 300,
          category: ExpenseCategory.transport,
          dateTime: mon,
        ),
      );

      expect(store.totalForWeek(sat), 800);
      final report = store.buildWeeklySummaryText(sat);
      expect(report, contains('800 ج.م'));
      expect(report, contains('سوبرماركت'));
      expect(report, contains('بنزين'));
    });

    testWidgets('shows onboarding when not onboarded yet', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final store = MasroofiStore();
      await store.init();

      await tester.pumpWidget(MasroofiApp(store: store));
      await tester.pumpAndSettle();

      expect(find.text('أهلاً بيك في مصروفي'), findsOneWidget);
      expect(find.text('مرتبك الشهري كام؟'), findsOneWidget);
    });

    testWidgets('navigates between Today, Weekly, and Month tabs after onboarding', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final store = MasroofiStore();
      await store.init();
      await store.completeOnboarding(
        salary: 12000,
        currency: 'ج.م',
        withSampleData: true,
      );

      await tester.pumpWidget(MasroofiApp(store: store));
      await tester.pumpAndSettle();

      expect(find.text('مصروفي'), findsOneWidget);
      expect(find.text('إضافة مصروف'), findsOneWidget);

      await tester.tap(find.text('الأسبوع'));
      await tester.pumpAndSettle();
      expect(find.text('مراجعة الأسبوع'), findsOneWidget);
      expect(find.text('إجمالي مصاريف الأسبوع'), findsOneWidget);

      await tester.tap(find.text('الشهر'));
      await tester.pumpAndSettle();
      expect(find.text('ملخص الشهر والإعدادات'), findsOneWidget);
      expect(find.text('ملخص المرتب والمصاريف'), findsOneWidget);
    });
  });
}
