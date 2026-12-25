import 'package:flutter_test/flutter_test.dart';
import 'package:mercachonda/logica/interpretar.dart';

void main() {
  void caso(
    String frase,
    List<String> esperado, {
    List<String> con = const [],
  }) {
    test(frase, () {
      expect(
        interpretar(frase, conocidos: con).map((d) => '$d').toList(),
        esperado,
      );
    });
  }

  group('separar productos', () {
    caso('dos leches, un kilo de tomates y pan', [
      'Leche|2.0|ud', 'Tomates|1.0|kg', 'Pan|null|null', //
    ]);
    caso('dos leches un kilo de tomates y pan', [
      'Leche|2.0|ud', 'Tomates|1.0|kg', 'Pan|null|null', //
    ]);
    caso('pan leche huevos papel higiénico', [
      'Pan|null|null', 'Leche|null|null', //
      'Huevos|null|null', 'Papel higiénico|null|null',
    ]);
    caso('leche dos panes', ['Leche|null|null', 'Pan|2.0|ud']);
    caso('dos leches pan', ['Leche|2.0|ud', 'Pan|null|null']);
    caso('Leche. Pan.', ['Leche|null|null', 'Pan|null|null']);
  });

  group('nombres', () {
    caso('pan integral', ['Pan integral|null|null']);
    caso('pan de siete cereales', ['Pan de siete cereales|null|null']);
    caso('dos latas de atún', ['Latas de atún|2.0|ud']);
    caso('tres coca colas', ['Coca-Cola|3.0|ud']);
    caso('jamón york y queso', ['Jamón york|null|null', 'Queso|null|null']);
    caso('dos nueces', ['Nueces|2.0|ud']);
    caso('dos kéfires', ['Kéfir|2.0|ud'], con: ['Kéfir']);
    caso('pan kéfir', ['Pan|null|null', 'Kéfir|null|null'], con: ['Kéfir']);
    caso('dos tomates', ['Tomate|2.0|ud'], con: ['Tomate']);
  });

  group('cantidades', () {
    caso('2 leches', ['Leche|2.0|ud']);
    caso('500 g de carne picada', ['Carne picada|500.0|g']);
    caso('500g de queso', ['Queso|500.0|g']);
    caso('1,5 l de agua', ['Agua|1.5|l']);
    caso('medio kilo de fresas', ['Fresas|0.5|kg']);
    caso('kilo y medio de patatas', ['Patatas|1.5|kg']);
    caso('dos kilos y medio de patatas', ['Patatas|2.5|kg']);
    caso('un cuarto de jamón', ['Jamón|0.25|kg']);
    caso('tres cuartos de kilo de ternera', ['Ternera|0.75|kg']);
    caso('cuarto y mitad de chorizo', ['Chorizo|0.375|kg']);
    caso('½ kilo de uvas', ['Uvas|0.5|kg']);
    caso('una docena de huevos', ['Huevos|12.0|ud']);
    caso('media docena de huevos', ['Huevos|6.0|ud']);
    caso('un par de limones', ['Limones|2.0|ud']);
    caso('dos paquetes de arroz', ['Arroz|2.0|paquete']);
    caso('doscientos cincuenta gramos de queso', ['Queso|250.0|g']);
    caso('treinta y dos servilletas', ['Servilletas|32.0|ud']);
    caso('mil gramos de harina', ['Harina|1000.0|g']);
    caso('33 cl de cerveza', ['Cerveza|330.0|ml']);
  });

  group('cantidad detrás del nombre', () {
    caso('tomates dos kilos pan', ['Tomates|2.0|kg', 'Pan|null|null']);
    caso('leche 2', ['Leche|2.0|ud']);
    caso('leche dos y pan', ['Leche|2.0|ud', 'Pan|null|null']);
  });

  group('relleno', () {
    caso('quiero comprar la leche y también dos panes por favor', [
      'Leche|null|null', 'Pan|2.0|ud', //
    ]);
    caso('añade tomates', ['Tomates|null|null']);
    for (final vacia in [
      '',
      '   ',
      'por favor',
      'dos',
      'y',
      ',,,',
      '0',
      '1/0',
    ]) {
      caso(vacia, []);
    }
  });
}
