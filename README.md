# Calculadora de cuentas con agente Gemini

Parcial final, Parte II, Desarrollo de Aplicaciones Móviles, Universidad Salvadoreña Alberto Masferrer (USAM).

Autor: Rabindranath Monge Peñate | Carné: 241327

## Descripción

Microapp Flutter de una sola pantalla de chat. El usuario escribe en lenguaje natural, por ejemplo "Divide una cuenta de $100 entre 4 personas con una propina del 10%", y un agente Gemini decide si debe usar la herramienta `dividir_cuenta`. La herramienta la ejecuta el código Dart de la app (no Gemini), y su resultado se devuelve al modelo para que redacte la respuesta final. Para saludos o preguntas generales, el agente responde sin usar la herramienta.

La pantalla muestra el mensaje del usuario, la decisión de usar la herramienta, su nombre, los argumentos enviados, el resultado calculado y la respuesta final de Gemini.

## Tecnologías

- Flutter y Dart
- Firebase AI Logic con el proveedor Gemini Developer API (plan gratuito Spark)
- Paquetes `firebase_core` y `firebase_ai`
- Modelo: `gemini-3.5-flash-lite` (constante `modeloGemini` en `lib/agente_cuentas.dart`)

## Estructura

- `lib/main.dart`: inicialización de Firebase e interfaz de chat.
- `lib/agente_cuentas.dart`: configuración de Gemini, instrucciones del sistema y bucle agéntico.
- `lib/herramienta_cuenta.dart`: `FunctionDeclaration`, validaciones y cálculo de `dividir_cuenta`.
- `test/herramienta_cuenta_test.dart`: pruebas unitarias de la herramienta.

## Instrucciones del sistema del agente

```text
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
```

## Herramienta `dividir_cuenta`

Declarada con `FunctionDeclaration` en `lib/herramienta_cuenta.dart`. La descripción indica a Gemini que debe usarla siempre que el usuario pida dividir una cuenta entre varias personas, con propina cuando corresponda.

| Parámetro | Tipo | Descripción |
|---|---|---|
| `total` | número decimal | Total de la cuenta antes de propina, en dólares |
| `personas` | número entero | Cantidad de personas entre las que se divide |
| `porcentaje_propina` | número decimal | Porcentaje de propina, de 0 a 100 |

### Validaciones (en Dart)

- `total` debe ser un número mayor que cero.
- `personas` debe ser un entero mayor que cero (2.5 se rechaza).
- `porcentaje_propina` debe estar entre 0 y 100.
- Si falta un argumento o no es numérico, se devuelve un error.

Si algo falla, la función devuelve `{"error": "..."}` como observación para el modelo, sin lanzar excepciones. La app no se cierra.

### Resultado

`total_cuenta`, `personas`, `porcentaje_propina`, `propina`, `total_con_propina` y `por_persona`, redondeados a 2 decimales.

## Bucle agéntico

1. Se envía el mensaje del usuario a Gemini.
2. Si Gemini responde con una llamada a función, el código Dart ejecuta la herramienta.
3. Se muestran nombre, argumentos y resultado en el chat.
4. El resultado se devuelve a Gemini con `Content.functionResponses`.
5. Gemini redacta la respuesta final con el resultado real.

Máximo 5 iteraciones por mensaje. Herramienta inexistente, argumentos inválidos o errores de red se devuelven como observación o se muestran como mensaje de sistema, sin cerrar la app.

## Control humano

La herramienta solo realiza cálculos matemáticos y no modifica datos ni tiene efectos externos, por lo que no requiere confirmación humana antes de ejecutarse.

## Cómo instalar y ejecutar

Requisitos: Flutter estable, Android Studio con un emulador, Git, Node.js y Firebase CLI.

```powershell
git clone https://github.com/RabinMonge/calculadora-cuentas-ia.git
cd calculadora-cuentas-ia
flutter pub get
dart pub global activate flutterfire_cli
flutterfire configure --project=calculadora-cuentas-ia-2b487 --platforms=android
flutter run
```

Pruebas unitarias de la herramienta: `flutter test`.

## Configuración de Firebase AI Logic (sin exponer claves)

La app no contiene ninguna clave de Gemini. Gemini se usa a través de Firebase AI Logic, que guarda la clave en el servidor.

1. Crear un proyecto en la consola de Firebase (plan Spark, sin costo).
2. En Servicios de IA > AI Logic, elegir Gemini Developer API y finalizar el asistente.
3. Ejecutar `flutterfire configure`, que genera `lib/firebase_options.dart` y `android/app/google-services.json`. Ambos están en `.gitignore` y no se suben al repositorio.
4. En Seguridad > App Check > APIs, dejar Firebase AI Logic en modo supervisado durante el desarrollo.

Limitación conocida: Google indicó que aplicará App Check en AI Logic de forma automática el 21 de enero de 2027. Después de esa fecha habría que activar App Check con un proveedor válido (por ejemplo, Play Integrity en producción o el proveedor de depuración en desarrollo).

## Declaración de uso de IA

Durante el desarrollo usé Claude (Anthropic) como asistente y tutor, en una conversación guiada paso a paso.

**Generado o sugerido por la IA:**
- La estructura del proyecto y los comandos de instalación y configuración.
- La `FunctionDeclaration`, la función de validación y cálculo, y las pruebas unitarias.
- El bucle agéntico, las instrucciones del sistema y la interfaz de chat.
- Este README (borrador).

**Lo que acepté:** el código de los tres archivos de `lib` y de la prueba unitaria tal como lo propuso la IA, porque el analizador de Flutter no marcó errores y las 6 pruebas unitarias pasaron. También acepté la arquitectura, el uso de `Content.functionResponses` para devolver resultados al modelo y la decisión de no pedir confirmación humana porque la herramienta solo calcula.

**Lo que ajusté yo, y por qué:**
- Eliminé la prueba de ejemplo `widget_test.dart`, porque dejó de aplicar al reemplazar la pantalla.
- Ante el error `Permission denied`, revisé la configuración de AI Logic en la consola de Firebase hasta que Gemini respondió.
- Ante el error de App Check, cambié AI Logic a modo supervisado para desarrollo y documenté la limitación de enero de 2027.
- Por la lentitud de las respuestas, cambié el modelo a `gemini-3.5-flash-lite`.
- Como Gemini devolvía asteriscos de Markdown, añadí "texto plano sin Markdown" a las instrucciones del sistema.
- Excluí `firebase_options.dart` y `google-services.json` del repositorio para no subir credenciales.
- Detecté con una búsqueda que un comando de reemplazo de texto sugerido por la IA dañó las tildes de `lib/agente_cuentas.dart`; reemplacé el archivo completo y verifiqué que no quedaran caracteres rotos.

No encontré errores en el código Dart generado: mis ajustes fueron de configuración, de comportamiento del modelo y la corrección de un comando que dañó las tildes de un archivo.

**Lo que descarté:** pasar al plan de pago Blaze, que no era necesario, y subir los archivos de configuración de Firebase al repositorio.

Verifiqué el funcionamiento con las pruebas unitarias y con pruebas manuales en el emulador Pixel 9.