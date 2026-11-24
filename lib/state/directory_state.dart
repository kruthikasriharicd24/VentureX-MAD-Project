import 'package:flutter/foundation.dart';

import 'package:venturex/data/models.dart';

/// UI state for the company directory (kept alive across tab switches).
class DirectoryState extends ChangeNotifier {
  String query = '';
  String category = 'All';
  CompanySort sort = CompanySort.rating;

  void setQuery(String value) {
    if (query == value) return;
    query = value;
    notifyListeners();
  }

  void setCategory(String value) {
    if (category == value) return;
    category = value;
    notifyListeners();
  }

  void setSort(CompanySort value) {
    if (sort == value) return;
    sort = value;
    notifyListeners();
  }

  void clear() {
    query = '';
    category = 'All';
    sort = CompanySort.rating;
    notifyListeners();
  }
}
