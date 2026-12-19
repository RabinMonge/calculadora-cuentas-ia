import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'agente_cuentas.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const CalculadoraApp());
}

class CalculadoraApp extends StatelessWidget {
  const CalculadoraApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Calculadora de cuentas IA',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
        useMaterial3: true,
      ),
      home: const PaginaChat(),
    );
  }
}

class PaginaChat extends StatefulWidget {
  const PaginaChat({super.key});

  @override
  State<PaginaChat> createState() => _PaginaChatState();
}

class _PaginaChatState extends State<PaginaChat> {
  final List<MensajeChat> _mensajes = [];
  final TextEditingController _controlador = TextEditingController();
  final ScrollController _scroll = ScrollController();
  late final AgenteCuentas _agente;
  bool _procesando = false;

  static const List<String> _sugerencias = [
    'Divide una cuenta de \$100 entre 4 personas con una propina del 10%',
    'Hola, ¿qué puedes hacer?',
    'Divide \$80 entre 0 personas con 10% de propina',
  ];

  @override
  void initState() {
    super.initState();
    _agente = AgenteCuentas(alEvento: _agregarMensaje);
  }

  @override
  void dispose() {
    _controlador.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _agregarMensaje(MensajeChat mensaje) {
    if (!mounted) return;
    setState(() => _mensajes.add(mensaje));
    _irAlFinal();
  }

  void _irAlFinal() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _enviar() async {
    final texto = _controlador.text.trim();
    if (texto.isEmpty || _procesando) return;
    _controlador.clear();
    _agregarMensaje(MensajeChat(tipo: TipoMensaje.usuario, texto: texto));
    setState(() => _procesando = true);
    await _agente.enviar(texto);
    if (!mounted) return;
    setState(() => _procesando = false);
    _irAlFinal();
  }

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: esquema.primaryContainer,
        title: const Text(
          'Calculadora de cuentas',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Chip(
              avatar: Icon(Icons.auto_awesome, size: 18, color: esquema.primary),
              label: const Text('Gemini'),
              visualDensity: VisualDensity.compact,
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: _mensajes.isEmpty
                  ? _vistaVacia()
                  : ListView.builder(
                      controller: _scroll,
                      padding: const EdgeInsets.all(12),
                      itemCount: _mensajes.length,
                      itemBuilder: (context, indice) {
                        final mensaje = _mensajes[indice];
                        if (mensaje.tipo == TipoMensaje.herramienta) {
                          return _TarjetaHerramienta(mensaje: mensaje);
                        }
                        return _Burbuja(mensaje: mensaje);
                      },
                    ),
            ),
            if (_procesando)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                child: Row(
                  children: [
                    const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      'Gemini está pensando...',
                      style: TextStyle(color: esquema.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
            _barraEntrada(),
          ],
        ),
      ),
    );
  }

  Widget _vistaVacia() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.calculate_outlined,
              size: 64,
              color: Theme.of(context).colorScheme.primary,
            ),
            const SizedBox(height: 12),
            const Text(
              'Pídeme dividir una cuenta o hazme una pregunta.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: [
                for (final sugerencia in _sugerencias)
                  ActionChip(
                    label: Text(sugerencia),
                    onPressed: () => _controlador.text = sugerencia,
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _barraEntrada() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _controlador,
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => _enviar(),
              decoration: InputDecoration(
                hintText: 'Escribe tu mensaje...',
                filled: true,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 12,
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          IconButton.filled(
            onPressed: _procesando ? null : _enviar,
            icon: const Icon(Icons.send),
            tooltip: 'Enviar',
          ),
        ],
      ),
    );
  }
}

/// Burbuja de mensaje: usuario, asistente o sistema.
class _Burbuja extends StatelessWidget {
  const _Burbuja({required this.mensaje});

  final MensajeChat mensaje;

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;
    final esUsuario = mensaje.tipo == TipoMensaje.usuario;
    final esSistema = mensaje.tipo == TipoMensaje.sistema;

    final Color fondo = esUsuario
        ? esquema.primaryContainer
        : esSistema
            ? esquema.errorContainer
            : esquema.surfaceContainerHighest;
    final Color colorTexto = esUsuario
        ? esquema.onPrimaryContainer
        : esSistema
            ? esquema.onErrorContainer
            : esquema.onSurface;

    return Align(
      alignment: esUsuario ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.8,
        ),
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 4),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: fondo,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (!esUsuario)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text(
                    esSistema ? 'Sistema' : 'Gemini',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: colorTexto,
                    ),
                  ),
                ),
              Text(mensaje.texto, style: TextStyle(color: colorTexto)),
            ],
          ),
        ),
      ),
    );
  }
}

/// Tarjeta que muestra la llamada a la herramienta: nombre, argumentos y
/// resultado calculado por el código Dart.
class _TarjetaHerramienta extends StatelessWidget {
  const _TarjetaHerramienta({required this.mensaje});

  final MensajeChat mensaje;

  String _formatear(Map<String, Object?>? datos) {
    if (datos == null || datos.isEmpty) return '(sin datos)';
    return datos.entries.map((e) => '${e.key}: ${e.value}').join('\n');
  }

  Widget _seccion(String titulo, String contenido, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          titulo,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          contenido,
          style: TextStyle(fontFamily: 'monospace', color: color),
        ),
        const SizedBox(height: 8),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;
    final hayError = mensaje.resultado?.containsKey('error') ?? false;
    final colorBase = esquema.onTertiaryContainer;

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 6),
      color: esquema.tertiaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.build_circle_outlined, color: colorBase),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    mensaje.texto,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: colorBase,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            _seccion('Herramienta', mensaje.herramienta ?? '', colorBase),
            _seccion('Argumentos enviados', _formatear(mensaje.argumentos),
                colorBase),
            _seccion(
              hayError ? 'Resultado (error de validación)' : 'Resultado',
              _formatear(mensaje.resultado),
              hayError ? esquema.error : colorBase,
            ),
          ],
        ),
      ),
    );
  }
}