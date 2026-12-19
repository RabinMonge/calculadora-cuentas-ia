import 'package:firebase_ai/firebase_ai.dart';

import 'herramienta_cuenta.dart';

/// Nombre del modelo Gemini. Si da error de "modelo no encontrado",
/// cámbialo aquí por uno vigente de la lista de Firebase AI Logic.
const String modeloGemini = 'gemini-3.5-flash-lite';

/// Máximo de rondas de herramientas por cada mensaje del usuario.
const int maxIteraciones = 5;

/// Instrucciones del sistema del agente.
const String instruccionesSistema = '''
Eres un asistente amigable que ayuda a dividir cuentas de restaurante. Respondes siempre en español, de forma breve y clara, en texto plano sin Markdown ni asteriscos.

Tienes una herramienta llamada dividir_cuenta(total, personas, porcentaje_propina).

Cuándo usarla:
- Úsala SIEMPRE que el usuario pida dividir una cuenta, repartir un total entre personas o saber cuánto paga cada uno.
- No hagas tú los cálculos: llama a la herramienta y usa solo los números que ella devuelva.
- Si el usuario dice que no hay propina, usa porcentaje_propina = 0.
- Si el usuario no menciona el total, el número de personas o la propina, NO inventes valores: pregúntale por el dato que falta sin llamar a la herramienta.
- Si el usuario da valores extraños (cero personas, total negativo, propina mayor que 100), llama igualmente a la herramienta con esos valores exactos y no los corrijas tú: la herramienta valida los datos.
- Si la herramienta devuelve un error, explícaselo al usuario con claridad y pídele datos válidos.

Cuándo NO usarla:
- Saludos, preguntas generales o conversación que no implique dividir una cuenta. Respóndelas directamente.
''';

enum TipoMensaje { usuario, asistente, herramienta, sistema }

/// Mensaje que se muestra en la pantalla de chat.
class MensajeChat {
  const MensajeChat({
    required this.tipo,
    required this.texto,
    this.herramienta,
    this.argumentos,
    this.resultado,
  });

  final TipoMensaje tipo;
  final String texto;

  /// Solo para mensajes de tipo herramienta.
  final String? herramienta;
  final Map<String, Object?>? argumentos;
  final Map<String, Object?>? resultado;
}

typedef AlEvento = void Function(MensajeChat mensaje);

/// Agente Gemini con bucle agéntico y la herramienta dividir_cuenta.
class AgenteCuentas {
  AgenteCuentas({required this.alEvento}) {
    _modelo = FirebaseAI.googleAI().generativeModel(
      model: modeloGemini,
      systemInstruction: Content.text(instruccionesSistema),
      tools: [
        Tool.functionDeclarations([dividirCuentaDeclaracion]),
      ],
    );
    _chat = _modelo.startChat();
  }

  final AlEvento alEvento;
  late final GenerativeModel _modelo;
  late ChatSession _chat;

  /// Envía el mensaje del usuario y ejecuta el bucle agéntico.
  Future<void> enviar(String textoUsuario) async {
    try {
      // 1. Se envía el mensaje del usuario a Gemini.
      var respuesta = await _chat.sendMessage(Content.text(textoUsuario));
      var iteracion = 0;

      // 2. Mientras Gemini pida herramientas, las ejecutamos en Dart.
      while (respuesta.functionCalls.isNotEmpty) {
        if (iteracion >= maxIteraciones) {
          alEvento(const MensajeChat(
            tipo: TipoMensaje.sistema,
            texto: 'Se alcanzó el límite de $maxIteraciones iteraciones. '
                'Se detuvo el agente.',
          ));
          return;
        }
        iteracion++;

        final textoIntermedio = respuesta.text;
        if (textoIntermedio != null && textoIntermedio.trim().isNotEmpty) {
          alEvento(MensajeChat(
            tipo: TipoMensaje.asistente,
            texto: textoIntermedio.trim(),
          ));
        }

        final respuestasFuncion = <FunctionResponse>[];
        for (final llamada in respuesta.functionCalls) {
          final resultado = _ejecutarHerramienta(llamada);

          // 3. Se muestran nombre, argumentos y resultado en el chat.
          alEvento(MensajeChat(
            tipo: TipoMensaje.herramienta,
            texto: 'Gemini decidió usar una herramienta',
            herramienta: llamada.name,
            argumentos: llamada.args,
            resultado: resultado,
          ));

          respuestasFuncion.add(FunctionResponse(llamada.name, resultado));
        }

        // 4. El resultado vuelve a Gemini como respuesta de función.
        respuesta = await _chat.sendMessage(
          Content.functionResponses(respuestasFuncion),
        );
      }

      // 5. Respuesta final redactada por Gemini.
      final textoFinal = respuesta.text;
      alEvento(MensajeChat(
        tipo: TipoMensaje.asistente,
        texto: (textoFinal == null || textoFinal.trim().isEmpty)
            ? 'No recibí texto en la respuesta. Intenta de nuevo.'
            : textoFinal.trim(),
      ));
    } catch (e) {
      // Un error de red o de la API nunca cierra la aplicación.
      alEvento(MensajeChat(
        tipo: TipoMensaje.sistema,
        texto: 'Error al comunicarse con Gemini: $e',
      ));
      // Se reinicia la conversación para no dejar el historial a medias.
      _chat = _modelo.startChat();
    }
  }

  /// Despachador: ejecuta la herramienta pedida por Gemini en código Dart.
  Map<String, Object?> _ejecutarHerramienta(FunctionCall llamada) {
    try {
      if (llamada.name == nombreHerramientaDividirCuenta) {
        return ejecutarDividirCuenta(llamada.args);
      }
      return {'error': 'La herramienta "${llamada.name}" no existe.'};
    } catch (e) {
      return {'error': 'Error interno al ejecutar la herramienta: $e'};
    }
  }
}