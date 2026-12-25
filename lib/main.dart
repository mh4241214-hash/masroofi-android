import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'models/expense.dart';
import 'screens/month_screen.dart';
import 'screens/onboarding_screen.dart';
import 'screens/today_screen.dart';
import 'screens/weekly_screen.dart';
import 'services/storage_service.dart';
import 'utils/formatters.dart';
import 'widgets/add_expense_sheet.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = MasroofiStore();
  await store.init();
  runApp(MasroofiApp(store: store));
}

class MasroofiApp extends StatelessWidget {
  const MasroofiApp({super.key, required this.store});

  final MasroofiStore store;

  static const _seed = Color(0xFF0F766E);

  @override
  Widget build(BuildContext context) {
    final lightScheme = ColorScheme.fromSeed(
      seedColor: _seed,
      brightness: Brightness.light,
    );
    final darkScheme = ColorScheme.fromSeed(
      seedColor: _seed,
      brightness: Brightness.dark,
    );

    return MaterialApp(
      title: 'مصروفي',
      debugShowCheckedModeBanner: false,
      themeMode: ThemeMode.system,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: lightScheme,
        scaffoldBackgroundColor: lightScheme.surface,
        appBarTheme: AppBarTheme(
          centerTitle: false,
          elevation: 0,
          scrolledUnderElevation: 0,
          backgroundColor: lightScheme.surface,
          foregroundColor: lightScheme.onSurface,
        ),
        cardTheme: CardThemeData(
          elevation: 0,
          color: lightScheme.surfaceContainerLow,
        ),
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        colorScheme: darkScheme,
        scaffoldBackgroundColor: darkScheme.surface,
        appBarTheme: AppBarTheme(
          centerTitle: false,
          elevation: 0,
          scrolledUnderElevation: 0,
          backgroundColor: darkScheme.surface,
          foregroundColor: darkScheme.onSurface,
        ),
        cardTheme: CardThemeData(
          elevation: 0,
          color: darkScheme.surfaceContainerLow,
        ),
      ),
      builder: (context, child) {
        return Directionality(
          textDirection: TextDirection.rtl,
          child: child ?? const SizedBox.shrink(),
        );
      },
      home: AnimatedBuilder(
        animation: store,
        builder: (context, _) {
          if (!store.isLoaded) {
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          }
          if (!store.isOnboarded) {
            return OnboardingScreen(store: store);
          }
          return MasroofiHomeShell(store: store);
        },
      ),
    );
  }
}

class MasroofiHomeShell extends StatefulWidget {
  const MasroofiHomeShell({super.key, required this.store});

  final MasroofiStore store;

  @override
  State<MasroofiHomeShell> createState() => _MasroofiHomeShellState();
}

class _MasroofiHomeShellState extends State<MasroofiHomeShell> {
  int _tabIndex = 0;
  late DateTime _selectedDay;

  @override
  void initState() {
    super.initState();
    _selectedDay = dateOnly(DateTime.now());
  }

  Future<void> _openAddExpense() async {
    final created = await showAddExpenseSheet(
      context: context,
      currency: widget.store.currency,
      initialDate: _selectedDay,
    );
    if (created != null) {
      await widget.store.addExpense(created);
      if (!mounted) return;
      setState(() => _selectedDay = dateOnly(created.dateTime));
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'تم خصم ${formatMoney(created.amount, widget.store.currency)} (${created.title})',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _openEditExpense(Expense existing) async {
    final updated = await showAddExpenseSheet(
      context: context,
      currency: widget.store.currency,
      existing: existing,
    );
    if (updated != null) {
      await widget.store.updateExpense(updated);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('تم تحديث المصروف'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _deleteExpense(Expense target) async {
    final removed = await widget.store.deleteExpense(target.id);
    if (!mounted || removed == null) return;
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('تم حذف «${removed.title}»'),
        behavior: SnackBarBehavior.floating,
        action: SnackBarAction(
          label: 'تراجع',
          onPressed: () => widget.store.restoreExpense(removed),
        ),
      ),
    );
  }

  Future<void> _editSalaryDialog(DateTime forMonth) async {
    final current = widget.store.salaryForMonth(forMonth);
    final ctrl = TextEditingController(
      text: current > 0
          ? (current == current.roundToDouble()
              ? current.round().toString()
              : current.toString())
          : '',
    );

    final newSalary = await showDialog<double>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: Text('تعديل مرتب ${monthName(forMonth)}'),
          content: TextField(
            controller: ctrl,
            autofocus: true,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
            ],
            decoration: InputDecoration(
              labelText: 'المرتب الشهري',
              suffixText: widget.store.currency,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('إلغاء'),
            ),
            FilledButton(
              onPressed: () {
                final parsed = double.tryParse(ctrl.text.trim().replaceAll(',', ''));
                if (parsed != null && parsed > 0) {
                  Navigator.pop(ctx, parsed);
                }
              },
              child: const Text('حفظ'),
            ),
          ],
        ),
      ),
    );

    ctrl.dispose();
    if (newSalary != null) {
      await widget.store.setSalary(newSalary, forMonth: forMonth);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'تم تحديث مرتب ${monthName(forMonth)} إلى ${formatMoney(newSalary, widget.store.currency)}',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  String get _appBarTitle {
    switch (_tabIndex) {
      case 1:
        return 'مراجعة الأسبوع';
      case 2:
        return 'ملخص الشهر والإعدادات';
      default:
        return 'مصروفي';
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            if (_tabIndex == 0) ...[
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: cs.primaryContainer,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  Icons.account_balance_wallet_rounded,
                  size: 20,
                  color: cs.onPrimaryContainer,
                ),
              ),
              const SizedBox(width: 10),
            ],
            Text(
              _appBarTitle,
              style: const TextStyle(fontWeight: FontWeight.w900),
            ),
          ],
        ),
        actions: [
          if (_tabIndex == 0 && !isSameDay(_selectedDay, DateTime.now()))
            TextButton.icon(
              onPressed: () => setState(() => _selectedDay = dateOnly(DateTime.now())),
              icon: const Icon(Icons.today_rounded, size: 18),
              label: const Text('اليوم'),
            ),
        ],
      ),
      body: IndexedStack(
        index: _tabIndex,
        children: [
          TodayScreen(
            store: widget.store,
            selectedDay: _selectedDay,
            onSelectDay: (d) => setState(() => _selectedDay = d),
            onAddExpense: _openAddExpense,
            onEditExpense: _openEditExpense,
            onDeleteExpense: _deleteExpense,
            onEditSalary: () => _editSalaryDialog(
              DateTime(_selectedDay.year, _selectedDay.month, 1),
            ),
          ),
          WeeklyScreen(
            store: widget.store,
            onEditExpense: _openEditExpense,
            onDeleteExpense: _deleteExpense,
          ),
          MonthScreen(
            store: widget.store,
            onEditSalary: _editSalaryDialog,
            onJumpToDay: (day) {
              setState(() {
                _selectedDay = dateOnly(day);
                _tabIndex = 0;
              });
            },
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openAddExpense,
        icon: const Icon(Icons.add_rounded),
        label: const Text(
          'إضافة مصروف',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        onDestinationSelected: (idx) => setState(() => _tabIndex = idx),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.today_outlined),
            selectedIcon: Icon(Icons.today_rounded),
            label: 'اليوم',
          ),
          NavigationDestination(
            icon: Icon(Icons.bar_chart_outlined),
            selectedIcon: Icon(Icons.bar_chart_rounded),
            label: 'الأسبوع',
          ),
          NavigationDestination(
            icon: Icon(Icons.calendar_month_outlined),
            selectedIcon: Icon(Icons.calendar_month_rounded),
            label: 'الشهر',
          ),
        ],
      ),
    );
  }
}
