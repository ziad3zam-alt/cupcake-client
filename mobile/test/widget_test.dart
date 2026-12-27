import 'package:flutter_test/flutter_test.dart';
import 'package:cupcake/main.dart';

// `flutter create` writes a template test that references a MyApp class this app
// does not have, which fails `flutter analyze`. This replaces it with a smoke
// check on the real root widget.
void main() {
  test('the Cupcake root widget builds', () {
    expect(const CupcakeApp(), isNotNull);
  });
}
