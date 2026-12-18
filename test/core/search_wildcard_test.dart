import 'package:drop/core/utils/sql_like_escape.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('buildLikeSearchPattern', () {
    test('leaves ordinary terms as a substring pattern', () {
      expect(buildLikeSearchPattern('hello'), '%hello%');
    });

    test('escapes SQL LIKE wildcards literally', () {
      expect(buildLikeSearchPattern('50%'), '%50!%%');
      expect(buildLikeSearchPattern('a_b'), '%a!_b%');
      expect(buildLikeSearchPattern('%_'), '%!%!_%');
    });

    test('escapes the escape character itself first', () {
      expect(buildLikeSearchPattern('a!b'), '%a!!b%');
      expect(buildLikeSearchPattern('100%_x!'), '%100!%!_x!!%');
    });
  });
}
