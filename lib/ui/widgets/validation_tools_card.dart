import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import 'package:venturex/data/models.dart';
import 'package:venturex/core/designsystem/components.dart';
import 'package:venturex/logic/validation_tools.dart';
import 'package:venturex/state/app_state.dart';
import 'package:venturex/ui/widgets/design.dart';

class ValidationToolsCard extends StatefulWidget {
  const ValidationToolsCard({super.key, required this.evaluation});

  final EvaluationEntity evaluation;

  @override
  State<ValidationToolsCard> createState() => _ValidationToolsCardState();
}

class _ValidationToolsCardState extends State<ValidationToolsCard> {
  static final _currency =
      NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 0);

  late TextEditingController _users;
  late TextEditingController _annualPrice;
  late TextEditingController _serviceable;
  late TextEditingController _adoption;
  late TextEditingController _monthlyPrice;
  late TextEditingController _variableCost;
  late TextEditingController _fixedCost;
  late TextEditingController _acquisitionCost;
  late TextEditingController _newCustomers;
  late TextEditingController _yesCount;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _setControllers(_data);
  }

  ValidationToolsData get _data =>
      ValidationToolsData.fromJson(widget.evaluation.validationData);

  void _setControllers(ValidationToolsData data) {
    _users = _controller(data.totalPotentialUsers);
    _annualPrice = _controller(data.annualPricePerUser);
    _serviceable = _controller(data.serviceableMarketPercent);
    _adoption = _controller(data.targetAdoptionPercent);
    _monthlyPrice = _controller(data.monthlyPrice);
    _variableCost = _controller(data.variableCostPerCustomer);
    _fixedCost = _controller(data.monthlyFixedCost);
    _acquisitionCost = _controller(data.customerAcquisitionCost);
    _newCustomers = _controller(data.newCustomersPerMonth);
    _yesCount = _controller(data.customerValidationYesCount);
  }

  TextEditingController _controller(num value) => TextEditingController(
        text: value == 0 ? '' : value.toString(),
      );

  @override
  void didUpdateWidget(covariant ValidationToolsCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.evaluation.validationData !=
        widget.evaluation.validationData) {
      _disposeControllers();
      _setControllers(_data);
    }
  }

  @override
  void dispose() {
    _disposeControllers();
    super.dispose();
  }

  void _disposeControllers() {
    _users.dispose();
    _annualPrice.dispose();
    _serviceable.dispose();
    _adoption.dispose();
    _monthlyPrice.dispose();
    _variableCost.dispose();
    _fixedCost.dispose();
    _acquisitionCost.dispose();
    _newCustomers.dispose();
    _yesCount.dispose();
  }

  double _value(TextEditingController controller) =>
      double.tryParse(controller.text.trim()) ?? 0;

  int _count(TextEditingController controller) =>
      int.tryParse(controller.text.trim()) ?? 0;

  ValidationToolsData _currentData() => ValidationToolsData(
        totalPotentialUsers: _count(_users),
        annualPricePerUser: _value(_annualPrice),
        serviceableMarketPercent: _value(_serviceable),
        targetAdoptionPercent: _value(_adoption),
        monthlyPrice: _value(_monthlyPrice),
        variableCostPerCustomer: _value(_variableCost),
        monthlyFixedCost: _value(_fixedCost),
        customerAcquisitionCost: _value(_acquisitionCost),
        newCustomersPerMonth: _count(_newCustomers),
        customerValidationYesCount: _count(_yesCount),
      );

  String? _inputError(ValidationToolsData data) {
    final controllers = [
      _users,
      _annualPrice,
      _serviceable,
      _adoption,
      _monthlyPrice,
      _variableCost,
      _fixedCost,
      _acquisitionCost,
      _newCustomers,
      _yesCount,
    ];
    if (controllers.any((controller) {
      if (controller.text.trim().isEmpty) return false;
      final parsed = double.tryParse(controller.text.trim());
      return parsed == null || !parsed.isFinite;
    })) {
      return 'Use numbers only; leave an assumption blank if it is unknown.';
    }
    if (controllers.any((controller) => _value(controller) < 0)) {
      return 'Assumptions cannot be negative.';
    }
    if (data.serviceableMarketPercent > 100 ||
        data.targetAdoptionPercent > 100) {
      return 'Percentages must be between 0 and 100.';
    }
    if (_count(_users) != _value(_users) ||
        _count(_newCustomers) != _value(_newCustomers) ||
        _count(_yesCount) != _value(_yesCount)) {
      return 'User, customer, and yes counts must be whole numbers.';
    }
    return null;
  }

  Future<void> _copySurvey() async {
    final survey = ValidationToolsData.surveyQuestions
        .asMap()
        .entries
        .map((entry) => '${entry.key + 1}. ${entry.value}')
        .join('\n');
    try {
      await Clipboard.setData(ClipboardData(text: survey));
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Survey copied to clipboard.')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not copy the survey: $error')),
      );
    }
  }

  Future<void> _save() async {
    final data = _currentData();
    final inputError = _inputError(data);
    if (inputError != null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(inputError)));
      return;
    }
    setState(() => _saving = true);
    try {
      await context
          .read<AppState>()
          .saveValidationTools(widget.evaluation.id, data);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Validation assumptions saved.')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not save assumptions: $error')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _field(
    String label,
    TextEditingController controller, {
    bool wholeNumber = false,
  }) =>
      VxTextField(
        label: label,
        controller: controller,
        keyboardType: TextInputType.numberWithOptions(decimal: !wholeNumber),
        onChanged: (_) => setState(() {}),
      );

  Widget _pair(
    String firstLabel,
    TextEditingController first,
    String secondLabel,
    TextEditingController second, {
    bool firstWhole = false,
    bool secondWhole = false,
  }) =>
      LayoutBuilder(
        builder: (context, constraints) {
          final firstField = _field(firstLabel, first, wholeNumber: firstWhole);
          final secondField =
              _field(secondLabel, second, wholeNumber: secondWhole);
          if (constraints.maxWidth < 480) {
            return Column(
              children: [
                firstField,
                const SizedBox(height: 8),
                secondField,
              ],
            );
          }
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: firstField),
              const SizedBox(width: 12),
              Expanded(child: secondField),
            ],
          );
        },
      );

  Widget _formula(String title, String value, String formula) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
            Text(formula, style: Theme.of(context).textTheme.bodySmall),
            Text(value,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: VxColors.primary,
                      fontWeight: FontWeight.w800,
                    )),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    final data = _currentData();
    final inputError = _inputError(data);
    final hasError = inputError != null;
    final breakEven = data.customersToBreakEven;

    return VxTonalCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          VxSectionHeader(
            title: 'Validation tools',
            subtitle:
                'Edit your assumptions; these estimates are not forecasts.',
          ),
          const SizedBox(height: 12),
          Text('TAM / SAM / SOM',
              style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 8),
          _pair(
            'Potential users',
            _users,
            'Annual price per user (₹)',
            _annualPrice,
            firstWhole: true,
          ),
          const SizedBox(height: 8),
          _pair(
            'Serviceable market (%)',
            _serviceable,
            'Target adoption (%)',
            _adoption,
          ),
          const SizedBox(height: 8),
          _formula('TAM', _currency.format(data.tam),
              'Potential users × annual price per user'),
          _formula('SAM', _currency.format(data.sam),
              'TAM × serviceable market percentage'),
          _formula('SOM', _currency.format(data.som),
              'SAM × target adoption percentage'),
          const Divider(height: 20),
          Text('Unit economics', style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 8),
          _pair(
            'Monthly price (₹)',
            _monthlyPrice,
            'Variable cost/customer (₹)',
            _variableCost,
          ),
          const SizedBox(height: 8),
          _pair(
            'Monthly fixed costs (₹)',
            _fixedCost,
            'Acquisition cost/customer (₹)',
            _acquisitionCost,
          ),
          const SizedBox(height: 8),
          _field('New customers per month', _newCustomers, wholeNumber: true),
          const SizedBox(height: 8),
          _formula(
            'Customers to break even',
            breakEven == null
                ? 'Not reached with these assumptions'
                : '$breakEven',
            'Fixed costs ÷ (monthly price − variable cost − acquisition cost)',
          ),
          _formula(
            data.monthlyBurnLabel,
            _currency.format(data.monthlyBurnOrSurplus),
            'Fixed costs − (price − variable cost − acquisition cost) × new customers',
          ),
          Text(
            'Monthly estimate assumes each new customer pays for one month; it does not model churn or payment timing.',
            style: Theme.of(context)
                .textTheme
                .bodySmall
                ?.copyWith(color: VxColors.muted),
          ),
          const Divider(height: 20),
          Text('Customer validation',
              style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 8),
          for (var index = 0;
              index < ValidationToolsData.surveyQuestions.length;
              index++)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text(
                  '${index + 1}. ${ValidationToolsData.surveyQuestions[index]}'),
            ),
          OutlinedButton.icon(
            onPressed: _copySurvey,
            icon: const Icon(Icons.copy_outlined),
            label: const Text('Copy survey'),
          ),
          const SizedBox(height: 8),
          _field('People who said yes', _yesCount, wholeNumber: true),
          if (data.customerValidationYesCount > 0) ...[
            const SizedBox(height: 6),
            Text(
              'Your reported yes-count adds a small readiness signal and confidence evidence; it is not proof of demand.',
              style: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(color: VxColors.muted),
            ),
          ],
          if (hasError) ...[
            const SizedBox(height: 8),
            Text(inputError,
                style: const TextStyle(color: VxColors.negative, fontSize: 12)),
          ],
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: _saving ? null : _save,
              icon: _saving
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.save_outlined),
              label: Text(_saving ? 'Saving...' : 'Save validation tools'),
            ),
          ),
        ],
      ),
    );
  }
}
