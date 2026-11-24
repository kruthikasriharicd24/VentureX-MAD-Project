import 'package:flutter/foundation.dart';

import 'package:venturex/core/validator.dart';
import 'package:venturex/data/models.dart';
import 'package:venturex/logic/aspects.dart';

/// Form + validation state for creating and editing a review.
class ReviewState extends ChangeNotifier {
  int reviewId = 0;
  int companyId = 0;
  int rating = 5;
  String title = '';
  String text = '';
  List<String> aspects = [];
  final Set<String> touched = {};
  bool isLoading = false;
  String? submitError;

  void load({required int companyId, ReviewEntity? review}) {
    this.companyId = companyId;
    reviewId = review?.id ?? 0;
    rating = review?.rating ?? 5;
    title = review?.title ?? '';
    text = review?.text ?? '';
    aspects = review?.aspectList ?? [];
    touched.clear();
    submitError = null;
    notifyListeners();
  }

  void setRating(int value) {
    rating = value;
    touched.add('rating');
    _revalidate();
  }

  void setTitle(String value) {
    title = value;
    touched.add('title');
    _revalidate();
  }

  void setText(String value) {
    text = value;
    touched.add('text');
    _revalidate();
  }

  void toggleAspect(String aspect) {
    if (aspects.contains(aspect)) {
      aspects = aspects.where((a) => a != aspect).toList();
    } else {
      aspects = [...aspects, aspect];
    }
    touched.add('aspects');
    notifyListeners();
  }

  void _revalidate() {
    errors = validate();
    notifyListeners();
  }

  Map<String, String?> errors = {};

  Map<String, String?> validate() => {
        'rating': Validator.rating(rating),
        'title': Validator.reviewTitle(title),
        'text': Validator.reviewText(text),
      };

  bool get isValid => validate().values.every((error) => error == null);

  String? visibleError(String field) => touched.contains(field) ? errors[field] : null;

  void revealAllErrors() {
    touched.addAll(['rating', 'title', 'text']);
    errors = validate();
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

  List<String> get detectedAspects {
    if (aspects.isNotEmpty) return aspects;
    return AspectExtractor.extract(text);
  }
}
