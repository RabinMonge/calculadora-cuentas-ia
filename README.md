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
| `total` | número decimal | Total de la cuenta