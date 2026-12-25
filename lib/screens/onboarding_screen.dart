import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/expense.dart';
import '../services/storage_service.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key, required this.store});

  final MasroofiStore store;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _formKey = GlobalKey<FormState>();
  final _salaryCtrl = TextEditingController();
  String _currency = 'ج.م';
  bool _withSampleData = false;
  bool _saving = false;

  @override
  void dispose() {
    _salaryCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _saving = true);
    final raw = _salaryCtrl.text.trim().replaceAll(',', '');
    final salary = double.parse(raw);
    await widget.store.completeOnboarding(
      salary: salary,
      currency: _currency,
      withSampleData: _withSampleData,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Brand mark
                      Center(
                        child: Container(
                          width: 80,
                          height: 80,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [cs.primary, cs.tertiary],
                              begin: Alignment.topRight,
                              end: Alignment.bottomLeft,
                            ),
                            borderRadius: BorderRadius.circular(24),
                            boxShadow: [
                              BoxShadow(
                                color: cs.primary.withValues(alpha: 0.28),
                                blurRadius: 20,
                                offset: const Offset(0, 8),
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.account_balance_wallet_rounded,
                            color: Colors.white,
                            size: 40,
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),

                      Text(
                        'أهلاً بيك في مصروفي',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.headlineMedium?.copyWith(
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'حط مرتبك الشهري وسجّل مصاريفك اليومية بكل سهولة، وهيخصمها تلقائي ويعملك مراجعة كاملة آخر كل أسبوع.',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: cs.onSurfaceVariant,
                          height: 1.5,
                        ),
                      ),
                      const SizedBox(height: 32),

                      // Salary input
                      Text(
                        'مرتبك الشهري كام؟',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: _salaryCtrl,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                        ],
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: cs.primary,
                        ),
                        decoration: InputDecoration(
                          hintText: 'مثلاً: 10000',
                          suffixText: _currency,
                          prefixIcon: const Icon(Icons.payments_rounded),
                          filled: true,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(18),
                          ),
                        ),
                        validator: (val) {
                          if (val == null || val.trim().isEmpty) {
                            return 'اكتب المرتب الشهري عشان نبدأ نحسب صح';
                          }
                          final parsed = double.tryParse(val.trim().replaceAll(',', ''));
                          if (parsed == null || parsed <= 0) {
                            return 'اكتب رقم صحيح أكبر من صفر';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 20),

                      // Currency picker
                      Text(
                        'العملة',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: kCurrencyOptions.map((opt) {
                          final selected = opt.code == _currency;
                          return ChoiceChip(
                            label: Text(opt.label),
                            selected: selected,
                            onSelected: (_) => setState(() => _currency = opt.code),
                            showCheckmark: false,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 20),

                      // Optional demo switch
                      SwitchListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                          side: BorderSide(color: cs.outlineVariant),
                        ),
                        title: const Text(
                          'ابدأ بأمثلة مصاريف تجريبية',
                          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                        ),
                        subtitle: const Text(
                          'تقدر تمسحها في أي وقت من صفحة الشهر',
                          style: TextStyle(fontSize: 12),
                        ),
                        value: _withSampleData,
                        onChanged: (v) => setState(() => _withSampleData = v),
                      ),
                      const SizedBox(height: 28),

                      FilledButton.icon(
                        onPressed: _saving ? null : _submit,
                        icon: _saving
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.arrow_back_rounded),
                        label: const Text(
                          'ابدأ تتبع مصاريفك',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                        ),
                        style: FilledButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(18),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
