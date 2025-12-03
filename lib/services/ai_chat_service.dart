// lib/services/ai_chat_service.dart
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import '../models/transaction.dart';
import '../models/transaction.dart';
import '../models/categories.dart';
import '../models/date_filter.dart';
import '../models/goal.dart';

class AIChatService {
  // URL correcta de la API de Groq
  static const String _baseUrl = 'https://api.groq.com/openai/v1/chat/completions';
  
  // Modelos disponibles en Groq (actualizado 2024)
  // Opciones: llama-3.1-70b-versatile, llama-3.1-8b-instant, mixtral-8x7b-32768
  static const String _model = 'llama-3.1-8b-instant'; // Modelo más rápido
  
  // Obtener la API key desde el archivo .env
  static String get _apiKey {
    try {
      final key = dotenv.env['GROQ_API_KEY'] ?? '';
      print('🔑 API Key cargada: ${key.isNotEmpty ? "Sí (${key.substring(0, 7)}...)" : "NO"}');
      return key;
    } catch (e) {
      print('❌ Error cargando API key: $e');
      return '';
    }
  }

  // Historial de conversación
  static final List<Map<String, String>> _conversationHistory = [];

  /// Envía un mensaje al chatbot y recibe una respuesta
  static Future<String> sendMessage({
    required String userMessage,
    required List<Transaction> transactions,
    required Map<String, double> totals,
  }) async {
    try {
      print('\n🤖 === INICIO DE SOLICITUD ===');
      print('📝 Mensaje del usuario: $userMessage');
      
      // VALIDACIÓN 1: Verificar API key
      if (_apiKey.isEmpty) {
        return '❌ Error de configuración:\n\n'
               'No se encontró la API key de Groq.\n\n'
               'Por favor verifica que:\n'
               '1. Creaste el archivo .env en la raíz del proyecto\n'
               '2. Agregaste: GROQ_API_KEY=tu_clave_aqui\n'
               '3. La clave comienza con "gsk_"';
      }

      // VALIDACIÓN 2: Verificar formato de API key
      if (!_apiKey.startsWith('gsk_')) {
        return '❌ Error: La API key debe comenzar con "gsk_"\n\n'
               'Tu key actual comienza con: ${_apiKey.substring(0, 4)}\n\n'
               'Ve a https://console.groq.com y genera una nueva API key';
      }

      print('✅ API Key validada correctamente');

      // Construir el contexto financiero
      final financialContext = _buildFinancialContext(transactions, totals);
      print('📊 Contexto financiero construido (${financialContext.length} caracteres)');

      // Agregar el mensaje del usuario al historial
      _conversationHistory.add({
        'role': 'user',
        'content': userMessage,
      });

      // Construir los mensajes para la API (FORMATO CORREGIDO)
      final messages = [
        {
          'role': 'system',
          'content': 'Eres Finox AI, un asesor financiero amigable y conciso. '
                     'IMPORTANTE: Responde SIEMPRE en español. '
                     'Sé breve (máximo 4 párrafos cortos). '
                     'Usa los datos del usuario que te proporcionaré. '
                     'Nunca inventes números. '
                     'Si no hay datos, dilo claramente.\n\n'
                     'DATOS DEL USUARIO:\n$financialContext'
        },
        {
          'role': 'user',
          'content': userMessage,
        }
      ];

      print('📨 Preparando solicitud HTTP...');

      // CUERPO DE LA SOLICITUD (FORMATO CORRECTO)
      final requestBody = {
        'model': _model,
        'messages': messages,
        'temperature': 0.7,
        'max_tokens': 500,
        'top_p': 1,
        'stream': false,
      };

      print('🌐 Enviando solicitud a Groq API...');
      print('🔗 URL: $_baseUrl');
      print('🤖 Modelo: $_model');

      // Hacer la llamada a la API con headers correctos
      final response = await http.post(
        Uri.parse(_baseUrl),
        headers: {
          'Authorization': 'Bearer $_apiKey',
          'Content-Type': 'application/json',
        },
        body: jsonEncode(requestBody),
      ).timeout(
        const Duration(seconds: 30),
        onTimeout: () {
          throw Exception('Tiempo de espera agotado (30s)');
        },
      );

      print('📡 Respuesta recibida: ${response.statusCode}');

      // MANEJO DE RESPUESTAS
      if (response.statusCode == 200) {
        print('✅ Solicitud exitosa!');
        
        final jsonResponse = jsonDecode(utf8.decode(response.bodyBytes));
        print('📦 Respuesta JSON parseada correctamente');
        
        // Extraer el mensaje de la respuesta
        final aiMessage = jsonResponse['choices'][0]['message']['content'] as String;
        print('💬 Mensaje de IA recibido: ${aiMessage.substring(0, 50)}...');

        // Agregar la respuesta al historial
        _conversationHistory.add({
          'role': 'assistant',
          'content': aiMessage,
        });

        // Limitar el historial a las últimas 10 interacciones
        if (_conversationHistory.length > 20) {
          _conversationHistory.removeRange(0, _conversationHistory.length - 20);
        }

        print('🎉 === SOLICITUD COMPLETADA ===\n');
        return aiMessage;

      } else if (response.statusCode == 400) {
        print('❌ Error 400 - Bad Request');
        print('📄 Respuesta del servidor: ${response.body}');
        
        // Intentar parsear el error
        try {
          final errorJson = jsonDecode(response.body);
          final errorMessage = errorJson['error']['message'] ?? 'Error desconocido';
          return '❌ Error en la solicitud:\n\n$errorMessage\n\n'
                 'Posibles causas:\n'
                 '• API key incorrecta\n'
                 '• Formato de solicitud inválido\n'
                 '• Modelo no disponible\n\n'
                 'Por favor verifica tu configuración.';
        } catch (e) {
          return '❌ Error 400: Solicitud inválida\n\n'
                 'Detalles técnicos: ${response.body}\n\n'
                 'Verifica que tu API key sea correcta.';
        }

      } else if (response.statusCode == 401) {
        print('❌ Error 401 - No autorizado');
        return '❌ Error de autenticación:\n\n'
               'Tu API key de Groq no es válida.\n\n'
               'Pasos para solucionarlo:\n'
               '1. Ve a https://console.groq.com\n'
               '2. Crea una nueva API key\n'
               '3. Cópiala completa (empieza con gsk_)\n'
               '4. Pégala en tu archivo .env';

      } else if (response.statusCode == 429) {
        print('❌ Error 429 - Límite de solicitudes');
        return '⏳ Límite de solicitudes alcanzado\n\n'
               'Has hecho demasiadas preguntas muy rápido.\n\n'
               'Groq Free Tier permite:\n'
               '• 30 requests por minuto\n'
               '• 14,400 requests por día\n\n'
               'Espera un minuto e intenta nuevamente.';

      } else if (response.statusCode == 503) {
        print('❌ Error 503 - Servicio no disponible');
        return '🔧 Servicio temporalmente no disponible\n\n'
               'Los servidores de Groq están experimentando problemas.\n\n'
               'Intenta nuevamente en unos minutos.';

      } else {
        print('❌ Error inesperado: ${response.statusCode}');
        return '❌ Error del servidor (${response.statusCode})\n\n'
               'Respuesta: ${response.body}\n\n'
               'Por favor intenta nuevamente.';
      }

    } on http.ClientException catch (e) {
      print('❌ Error de cliente HTTP: $e');
      return '📡 Error de conexión:\n\n'
             'No se pudo conectar con Groq.\n\n'
             'Verifica tu conexión a internet e intenta nuevamente.';

    } catch (e) {
      print('❌ Error inesperado: $e');
      
      if (e.toString().contains('SocketException')) {
        return '📡 Sin conexión a internet\n\n'
               'Verifica que estés conectado y intenta nuevamente.';
      }
      
      if (e.toString().contains('FormatException')) {
        return '❌ Error de formato:\n\n'
               'La respuesta del servidor no es válida.\n\n'
               'Esto puede ser un problema temporal de Groq.';
      }
      
      return '❌ Error inesperado:\n\n${e.toString()}\n\n'
             'Si el problema persiste, contacta a soporte.';
    }
  }

  /// Construye el contexto financiero del usuario
  static String _buildFinancialContext(
    List<Transaction> transactions,
    Map<String, double> totals,
  ) {
    final buffer = StringBuffer();

    // Resumen general
    buffer.writeln('RESUMEN FINANCIERO:');
    buffer.writeln('- Ingresos: \$${_formatNumber(totals['income'] ?? 0)}');
    buffer.writeln('- Gastos: \$${_formatNumber(totals['expenses'] ?? 0)}');
    buffer.writeln('- Balance: \$${_formatNumber(totals['balance'] ?? 0)}');
    buffer.writeln('- Transacciones registradas: ${transactions.length}');
    buffer.writeln();

    if (transactions.isEmpty) {
      buffer.writeln('⚠️ Sin transacciones registradas aún.');
      return buffer.toString();
    }

    // Análisis de ingresos
    final incomes = transactions.where((t) => t.type == 'income').toList();
    if (incomes.isNotEmpty) {
      buffer.writeln('INGRESOS (${incomes.length}):');
      final incomesByCategory = <String, double>{};
      for (var income in incomes) {
        incomesByCategory[income.category] = 
          (incomesByCategory[income.category] ?? 0) + income.amount;
      }
      incomesByCategory.forEach((cat, amt) {
        buffer.writeln('  • $cat: \$${_formatNumber(amt)}');
      });
      buffer.writeln();
    }

    // Análisis de gastos
    final expenses = transactions.where((t) => t.type == 'expense').toList();
    if (expenses.isNotEmpty) {
      buffer.writeln('GASTOS (${expenses.length}):');
      final expensesByCategory = <String, double>{};
      for (var expense in expenses) {
        expensesByCategory[expense.category] = 
          (expensesByCategory[expense.category] ?? 0) + expense.amount;
      }
      
      final sortedCategories = expensesByCategory.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));
      
      for (var entry in sortedCategories.take(5)) {
        final pct = (entry.value / totals['expenses']! * 100).toStringAsFixed(0);
        buffer.writeln('  • ${entry.key}: \$${_formatNumber(entry.value)} ($pct%)');
      }
      buffer.writeln();
    }

    // Últimas 3 transacciones
    buffer.writeln('ÚLTIMOS MOVIMIENTOS:');
    final recent = transactions.reversed.take(3).toList();
    for (var t in recent) {
      final sign = t.type == 'income' ? '+' : '-';
      buffer.writeln('  • ${t.description}: $sign\$${_formatNumber(t.amount)}');
    }

    return buffer.toString();
  }

  /// Formatear números con separador de miles
  static String _formatNumber(double number) {
    final formatter = number.toStringAsFixed(0);
    return formatter.replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (Match m) => '${m[1]},',
    );
  }

  /// Limpia el historial de conversación
  static void clearHistory() {
    _conversationHistory.clear();
    print('🗑️ Historial de conversación limpiado');
  }

  /// Obtiene el historial de conversación
  static List<Map<String, String>> getHistory() {
    return List.from(_conversationHistory);
  }

  /// Preguntas sugeridas para el usuario
  static List<String> getSuggestedQuestions(Map<String, double> totals) {
    final questions = <String>[];

    if (totals['balance'] != null && totals['balance']! < 0) {
      questions.add('¿Por qué mi balance es negativo?');
      questions.add('¿Cómo reduzco mis gastos?');
    } else if (totals['balance'] != null && totals['balance']! > 0) {
      questions.add('¿Qué hago con mi dinero extra?');
      questions.add('¿Cómo ahorro más?');
    }

    questions.addAll([
      '¿Cómo está mi situación financiera?',
      '¿En qué gasto más dinero?',
      '¿Qué consejos tienes para mí?',
    ]);

    return questions.take(4).toList();
  }

  /// Probar conexión con la API
  static Future<Map<String, dynamic>> testConnection() async {
    try {
      print('🧪 Probando conexión con Groq...');
      
      if (_apiKey.isEmpty) {
        return {
          'success': false,
          'message': 'API key no encontrada en .env',
        };
      }

      final response = await http.post(
        Uri.parse(_baseUrl),
        headers: {
          'Authorization': 'Bearer $_apiKey',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'model': _model,
          'messages': [
            {'role': 'user', 'content': 'Hola'}
          ],
          'max_tokens': 10,
        }),
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        print('✅ Conexión exitosa!');
        return {
          'success': true,
          'message': 'Conexión exitosa con Groq',
        };
      } else {
        print('❌ Error: ${response.statusCode}');
        return {
          'success': false,
          'message': 'Error ${response.statusCode}: ${response.body}',
        };
      }
    } catch (e) {
      print('❌ Error de conexión: $e');
      return {
        'success': false,
        'message': 'Error: ${e.toString()}',
      };
    }
  }
}