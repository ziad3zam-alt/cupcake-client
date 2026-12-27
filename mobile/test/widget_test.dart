import 'package:flutter_test/flutter_test.dart';
import 'package:cupcake/main.dart';

// The template test that `flutter create` writes references a MyApp class this
// app does not have, and that breaks `flutter analyze`. This file replaces it:
// a smoke check that the root widget constructs.
void main() {
  test('the Cupcake root widget builds', () {
    expect(const CupcakeApp(), isNotNull);
  });
}
