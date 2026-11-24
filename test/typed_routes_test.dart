import 'package:flutter_test/flutter_test.dart';
import 'package:venturex/core/routes.dart';
import 'package:venturex/core/typed_routes.dart';

void main() {
  group('typed routes', () {
    test('parameterised routes build canonical locations', () {
      expect(const VxCompanyDetailRoute(7).location, '/companies/7');
      expect(const VxReviewEditorRoute(7, 3).location, '/companies/7/reviews/3');
      expect(const VxResultRoute(12).location, '/result/12');
      expect(const VxIdeaDetailRoute(12).location, '/idea/12');
      expect(const VxCompareRoute(12, 13).location, '/compare/12/13');
    });

    test('legacy path helpers delegate to typed routes', () {
      expect(VxRoutes.companyDetail(9), const VxCompanyDetailRoute(9).location);
      expect(VxRoutes.ideaResult(9), const VxResultRoute(9).location);
      expect(VxRoutes.compare(2, 3), const VxCompareRoute(2, 3).location);
      expect(VxRoutes.topLevel.length, 5);
    });
  });
}
