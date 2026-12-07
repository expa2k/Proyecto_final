import 'package:flutter/material.dart';

import '../services/sesion_service.dart';
import '../services/validacion_acceso.dart';
import '../theme/app_theme.dart';

enum ModoAcceso { entrar, crearCuenta }

/// Función que envía correo y contraseña; se puede reemplazar en las pruebas.
typedef EnviarAcceso = Future<void> Function(String correo, String contrasena);

/// Pantalla de acceso: Entrar o Crear cuenta con correo y contraseña.
///
/// No navega por su cuenta: al abrirse la sesión, `PuertaSesion` cambia
/// sola a la cartelera.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, this.entrar, this.crearCuenta});

  final EnviarAcceso? entrar;
  final EnviarAcceso? crearCuenta;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _correo = TextEditingController();
  final _contrasena = TextEditingController();

  ModoAcceso _modo = ModoAcceso.entrar;
  bool _enviando = false;
  bool _verContrasena = false;
  String? _error;

  bool get _creandoCuenta => _modo == ModoAcceso.crearCuenta;

  @override
  void dispose() {
    _correo.dispose();
    _contrasena.dispose();
    super.dispose();
  }

  /// Cambia de modo: borra los mensajes de error pero conserva lo escrito.
  void _cambiarModo(ModoAcceso modo) {
    final correo = _correo.text;
    final contrasena = _contrasena.text;
    _form.currentState?.reset(); // reset() también vacía los campos
    _correo.text = correo;
    _contrasena.text = contrasena;
    setState(() {
      _modo = modo;
      _error = null;
    });
  }

  Future<void> _enviar() async {
    if (_enviando || !_form.currentState!.validate()) return;
    setState(() {
      _enviando = true;
      _error = null;
    });
    final correo = normalizarCorreo(_correo.text);
    final contrasena = _contrasena.text;
    try {
      final enviar = _creandoCuenta
          ? (widget.crearCuenta ?? SesionService.crearCuenta)
          : (widget.entrar ?? SesionService.entrar);
      await enviar(correo, contrasena);
    } on SesionException catch (e) {
      if (mounted) setState(() => _error = e.mensaje);
    } catch (e) {
      if (mounted) {
        setState(
          () => _error = SesionService.mensajeError(
            e,
            creandoCuenta: _creandoCuenta,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Form(
                key: _form,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Icon(
                      Icons.local_movies,
                      color: AppTheme.rojo,
                      size: 56,
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Cartelera Cinemex',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _creandoCuenta
                          ? 'Crea tu cuenta para comprar boletos y recibir avisos'
                          : 'Entra para ver tus boletos y avisos',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: AppTheme.textoSuave),
                    ),
                    const SizedBox(height: 28),
                    SegmentedButton<ModoAcceso>(
                      segments: const [
                        ButtonSegment(
                          value: ModoAcceso.entrar,
                          label: Text('Entrar'),
                          icon: Icon(Icons.login),
                        ),
                        ButtonSegment(
                          value: ModoAcceso.crearCuenta,
                          label: Text('Crear cuenta'),
                          icon: Icon(Icons.person_add_alt),
                        ),
                      ],
                      selected: {_modo},
                      showSelectedIcon: false,
                      // El botón elegido usa el mismo rojo del ícono
                      style: SegmentedButton.styleFrom(
                        selectedBackgroundColor: AppTheme.rojo,
                        selectedForegroundColor: Colors.white,
                      ),
                      onSelectionChanged: _enviando
                          ? null
                          : (s) => _cambiarModo(s.first),
                    ),
                    const SizedBox(height: 24),
                    TextFormField(
                      controller: _correo,
                      enabled: !_enviando,
                      keyboardType: TextInputType.emailAddress,
                      autofillHints: const [AutofillHints.email],
                      textInputAction: TextInputAction.next,
                      autocorrect: false,
                      decoration: const InputDecoration(
                        labelText: 'Correo',
                        prefixIcon: Icon(Icons.mail_outline),
                        border: OutlineInputBorder(),
                      ),
                      validator: validarCorreo,
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _contrasena,
                      enabled: !_enviando,
                      obscureText: !_verContrasena,
                      autofillHints: [
                        _creandoCuenta
                            ? AutofillHints.newPassword
                            : AutofillHints.password,
                      ],
                      textInputAction: TextInputAction.done,
                      onFieldSubmitted: (_) => _enviar(),
                      decoration: InputDecoration(
                        labelText: 'Contraseña',
                        helperText: _creandoCuenta
                            ? 'Al menos $largoMinimoContrasena caracteres'
                            : null,
                        prefixIcon: const Icon(Icons.lock_outline),
                        border: const OutlineInputBorder(),
                        suffixIcon: IconButton(
                          tooltip: _verContrasena
                              ? 'Ocultar contraseña'
                              : 'Mostrar contraseña',
                          icon: Icon(
                            _verContrasena
                                ? Icons.visibility_off
                                : Icons.visibility,
                          ),
                          onPressed: () =>
                              setState(() => _verContrasena = !_verContrasena),
                        ),
                      ),
                      validator: (v) =>
                          validarContrasena(v, creandoCuenta: _creandoCuenta),
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 16),
                      Text(
                        _error!,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ],
                    const SizedBox(height: 24),
                    FilledButton(
                      onPressed: _enviando ? null : _enviar,
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(52),
                      ),
                      child: _enviando
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(strokeWidth: 2.5),
                            )
                          : Text(_creandoCuenta ? 'Crear cuenta' : 'Entrar'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
