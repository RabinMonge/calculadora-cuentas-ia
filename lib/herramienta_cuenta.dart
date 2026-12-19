import 'package:firebase_ai/firebase_ai.dart';

/// Nombre de la herramienta. Se usa en la declaración y en el despachador.
const String nombreHerramientaDividirCuenta = 'dividir_cuenta';

/// Declaración que Gemini recibe para saber que la herramienta existe.
final FunctionDeclaration dividirCuentaDeclaracion = FunctionDeclaration(
  nombreHerramientaDividirCuenta,
  'Divide una cuenta entre varias personas, incluyendo la propina cuando '
  'corresponda. Úsala SIEMPRE que el usuario pida dividir una cuenta, '
  'repartir un total entre personas o calcular cuánto paga cada uno, con o '
  'sin propina. No la uses para saludos ni para preguntas generales.',
  parameters: {
    'total': Schema(
      SchemaType.number,
      description: 'Total de la cuenta antes de propina, en dólares. '
          'Debe ser mayor que cero.',
    ),
    'personas': Schema(
      SchemaType.integer,
      description: 'Cantidad de personas entre las que se divide la cuenta. '
          'Debe ser un entero mayor que cero.',
    ),
    'porcentaje_propina': Schema(
      SchemaType.number,
      description: 'Porcentaje de propina entre 0 y 100. Por ejemplo, 10 '
          'significa 10 por ciento. Usa 0 si el usuario dice que no hay '
          'propina.',
    ),
  },
);

/// Redondea a 2 decimales.
double _redondear(double valor) => double.parse(valor.toStringAsFixed(2));

/// Ejecuta la herramienta en código Dart (NO la ejecuta Gemini).
///
/// Si los argumentos son inválidos devuelve {'error': '...'} para que el
/// modelo reciba la observación y pueda explicársela al usuario. Nunca lanza
/// excepciones por datos inválidos.
Map<String, Object?> ejecutarDividirCuenta(Map<String, Object?> args) {
  final total = args['total'];
  final personas = args['personas'];
  final propinaPct = args['porcentaje_propina'];

  if (total is! num || personas is! num || propinaPct is! num) {
    return {
      'error': 'Faltan datos o no son numéricos. Se necesitan total, '
          'personas y porcentaje_propina.',
    };
  }

  if (!total.isFinite || total <= 0) {
    return {'error': 'El total de la cuenta debe ser mayor que cero.'};
  }

  if (!personas.isFinite || personas != personas.truncate() || personas < 1) {
    return {
      'error': 'El número de personas debe ser un entero mayor que cero.',
    };
  }

  if (!propinaPct.isFinite || propinaPct < 0 || propinaPct > 100) {
    return {'error': 'El porcentaje de propina debe estar entre 0 y 100.'};
  }

  final totalD = total.toDouble();
  final personasI = personas.toInt();
  final propinaPctD = propinaPct.toDouble();

  final propina = totalD * propinaPctD / 100;
  final totalConPropina = totalD + propina;
  final porPersona = totalConPropina / personasI;

  return {
    'total_cuenta': _redondear(totalD),
    'personas': personasI,
    'porcentaje_propina': _redondear(propinaPctD),
    'propina': _redondear(propina),
    'total_con_propina': _redondear(totalConPropina),
    'por_persona': _redondear(porPersona),
  };
}