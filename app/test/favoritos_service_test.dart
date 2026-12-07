import 'package:cartelera_cinemex/services/favoritos_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('limpiar borra la copia local y avisa a la pantalla', () async {
    SharedPreferences.setMockInitialValues({
      FavoritosService.claveLocal: ['4650', '4700'],
      FavoritosService.claveDueno: 'usuario-a',
    });
    var avisos = 0;
    final favoritos = FavoritosService.instancia;
    void escuchar() => avisos++;
    favoritos.addListener(escuchar);

    await favoritos.limpiar();

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getStringList(FavoritosService.claveLocal), isNull);
    expect(prefs.getString(FavoritosService.claveDueno), isNull);
    expect(favoritos.ids, isEmpty);
    expect(avisos, 1);
    favoritos.removeListener(escuchar);
  });
}
