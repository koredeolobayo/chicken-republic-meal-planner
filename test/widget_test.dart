import 'package:flutter_test/flutter_test.dart';
import 'package:chicken_republic/database_helper.dart';

void main() {
  test('Meal plan within budget is accepted', () {
    expect(
      () => DatabaseHelper.instance.validatePlan(5000, [
        {'food_name': 'Jollof Rice', 'price': 1500, 'quantity': 2},
      ]),
      returnsNormally,
    );
  });

  test('Meal plan exceeding budget is rejected', () {
    expect(
      () => DatabaseHelper.instance.validatePlan(2000, [
        {'food_name': 'Fried Chicken', 'price': 2500, 'quantity': 1},
      ]),
      throwsArgumentError,
    );
  });

  test('Empty meal plan is rejected', () {
    expect(
      () => DatabaseHelper.instance.validatePlan(5000, []),
      throwsArgumentError,
    );
  });
}
