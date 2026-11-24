import 'package:flutter/foundation.dart';

import 'package:venturex/core/validator.dart';
import 'package:venturex/data/models.dart';

/// Form + validation state for the Idea Evaluator, mirroring the Compose
/// EvaluatorViewModel so inline errors appear only after a field is touched.
class EvaluationState extends ChangeNotifier {
  IdeaFormState form = const IdeaFormState();
  final Set<String> touched = {};
  Map<String, String?> errors = {};
  bool isLoading = false;
  String? submitError;

  static const List<String> categories = [
    'EdTech',
    'FinTech',
    'Food Delivery',
    'HealthTech',
    'E-commerce',
    'Mobility',
    'SaaS',
  ];

  void onField(String field, String value) {
    form = switch (field) {
      'ideaName' => form.copyWith(ideaName: value),
      'category' => form.copyWith(category: value),
      'problemStatement' => form.copyWith(problemStatement: value),
      'targetAudience' => form.copyWith(targetAudience: value),
      'revenueModel' => form.copyWith(revenueModel: value),
      'budget' => form.copyWith(budget: value),
      'teamSize' => form.copyWith(teamSize: value),
      _ => form,
    };
    touched.add(field);
    _revalidate();
  }

  void markTouched(String field) {
    touched.add(field);
    _revalidate();
  }

  void _revalidate() {
    errors = validate(form);
    notifyListeners();
  }

  Map<String, String?> validate([IdeaFormState? state]) {
    final value = state ?? form;
    return {
      'ideaName': Validator.companyName(value.ideaName),
      'problemStatement': Validator.problemStatement(value.problemStatement),
      'targetAudience': Validator.shortField(
        value.targetAudience,
        'Target audience',
        min: 4,
        max: 120,
      ),
      'revenueModel': Validator.shortField(
        value.revenueModel,
        'Revenue model',
        min: 3,
        max: 120,
      ),
      'budget': Validator.budget(value.budget),
      'teamSize': Validator.teamSize(value.teamSize),
    };
  }

  bool get isValid => validate().values.every((error) => error == null);

  String? visibleError(String field) => touched.contains(field) ? errors[field] : null;

  void loadDemoIdea() {
    form = IdeaFormState.demo;
    touched.clear();
    errors = validate(form);
    submitError = null;
    notifyListeners();
  }

  void reset() {
    form = const IdeaFormState();
    touched.clear();
    errors = {};
    submitError = null;
    notifyListeners();
  }

  void revealAllErrors() {
    touched.addAll(const [
      'ideaName',
      'problemStatement',
      'targetAudience',
      'revenueModel',
      'budget',
      'teamSize'
    ]);
    errors = validate(form);
    notifyListeners();
  }

  void setLoading(bool value) {
    isLoading = value;
    notifyListeners();
  }

  void setSubmitError(String? value) {
    submitError = value;
    notifyListeners();
  }
}
