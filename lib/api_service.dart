import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:image/image.dart' as img;
import 'plant_catalog.dart';
import 'plant_trainer.dart';

class PlantResult {
  final String nombre;
  final String nombreCientifico;
  final int salud;
  final bool necesitaAgua;
  final bool necesitaSol;
  final List<String> enfermedades;
  final List<String> recomendaciones;
  final PlantInfo? infoDelCatalogo;

  PlantResult({
    required this.nombre,
    required this.nombreCientifico,
    required this.salud,
    required this.necesitaAgua,
    required this.necesitaSol,
    required this.enfermedades,
    required this.recomendaciones,
    this.infoDelCatalogo,
  });
}

class ApiService {
  // 🔑 GOOGLE GEMINI - Configuración correcta
  // API Key ya configurada (la tuya)
  static const String _geminiApiKey = 'AIzaSyANlJsHi8GG47azIp68l9KYOD688RDrYdGA';
  static const bool _useRealAI = true; // Siempre intentar usar IA real primero
  
  static String _buildPlantListPrompt() {
    final nombres = PlantCatalog.plantas
        .map((p) => '- ${p.nombre} (${p.nombreCientifico})')
        .join('\n');
    return nombres;
  }

  static Future<PlantResult> analyzePlant(XFile imageFile, Uint8List imageBytes) async {
    // Entrenar modelo si es la primera vez
    if (!PlantTrainer.isTrained) {
      await PlantTrainer.train();
    }

    if (_useRealAI) {
      try {
        return await _analyzeWithGemini(imageFile, imageBytes);
      } catch (e) {
        print('⚠️ Gemini falló: $e');
        print('📍 Usando análisis local como respaldo');
        return _analyzeLocally(imageFile, imageBytes);
      }
    } else {
      return _analyzeLocally(imageFile, imageBytes);
    }
  }

  /// Análisis con Google Gemini (IA REAL)
  static Future<PlantResult> _analyzeWithGemini(XFile imageFile, Uint8List imageBytes) async {
    final base64Image = base64Encode(imageBytes);
    final extension = imageFile.path.split('.').last.toLowerCase();
    final mimeType = extension == 'png' ? 'image/png' : 'image/jpeg';
    final plantList = _buildPlantListPrompt();

    // Usar endpoint v1beta con modelo gemini-1.5-flash (gratis)
    final url = 'https://generativelanguage.googleapis.com/v1beta/models/gemini-1.5-flash:generateContent?key=$_geminiApiKey';

    final response = await http.post(
      Uri.parse(url),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'contents': [
          {
            'parts': [
              {
                'inline_data': {
                  'mime_type': mimeType,
                  'data': base64Image,
                }
              },
              {
                'text': '''Eres un experto botánico especializado en salud de plantas. Analiza esta imagen en detalle.

Plantas en mi catálogo:
$plantList

INSTRUCCIONES:
1. IDENTIFICA la planta (usa nombre del catálogo si coincide)
2. EVALÚA la salud visual (0-100): busca hojas amarillas, manchas marrones, hojas secas, hongos, plagas
3. DETECTA enfermedades específicas: clorosis, necrosis, hongos, mildiu, quemaduras, plagas, deshidratación
4. ANALIZA necesidades: ¿necesita agua? ¿necesita más/menos luz?
5. DA recomendaciones específicas y detalladas

Responde SOLO JSON (sin markdown, sin ```):
{
  "nombre": "nombre de la planta",
  "nombre_cientifico": "nombre científico",
  "salud": 75,
  "necesita_agua": false,
  "necesita_sol": false,
  "enfermedades": ["🍂 Manchas marrones en hojas", "🌾 Clorosis leve (hojas amarillentas)"],
  "recomendaciones": [
    "🍂 Retira hojas marrones o secas",
    "💧 Reduce frecuencia de riego",
    "🌿 Aplica fertilizante con hierro",
    "☀️ Mueve a lugar con luz indirecta"
  ]
}

IMPORTANTE: Si ves hojas amarillas, manchas, sequedad o daños, MENCIÓNALO en enfermedades y recomendaciones.'''
              }
            ]
          }
        ],
        'generationConfig': {
          'temperature': 0.2,
          'maxOutputTokens': 1024,
        }
      }),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      
      if (data['candidates'] != null && data['candidates'].isNotEmpty) {
        final text = data['candidates'][0]['content']['parts'][0]['text'] as String;
        
        String cleanText = text.trim();
        if (cleanText.contains('```')) {
          cleanText = cleanText.replaceAll('```json', '').replaceAll('```', '').trim();
        }
        
        final jsonStart = cleanText.indexOf('{');
        final jsonEnd = cleanText.lastIndexOf('}');
        if (jsonStart != -1 && jsonEnd != -1) {
          cleanText = cleanText.substring(jsonStart, jsonEnd + 1);
        }
        
        final jsonData = jsonDecode(cleanText);
        final nombre = jsonData['nombre'] ?? 'Planta desconocida';
        final catalogInfo = PlantCatalog.findByNombre(nombre);

        return PlantResult(
          nombre: nombre,
          nombreCientifico: jsonData['nombre_cientifico'] ?? '',
          salud: jsonData['salud'] ?? 75,
          necesitaAgua: jsonData['necesita_agua'] ?? false,
          necesitaSol: jsonData['necesita_sol'] ?? false,
          enfermedades: List<String>.from(jsonData['enfermedades'] ?? []),
          recomendaciones: List<String>.from(jsonData['recomendaciones'] ?? []),
          infoDelCatalogo: catalogInfo,
        );
      }
    }
    
    throw Exception('Error ${response.statusCode}: ${response.body}');
  }

  /// Análisis local (sin API)
  static Future<PlantResult> _analyzeLocally(XFile imageFile, Uint8List imageBytes) async {
    // Simular tiempo de procesamiento de IA
    await Future.delayed(const Duration(milliseconds: 1500));
    
    // Decodificar imagen
    final image = img.decodeImage(imageBytes);
    if (image == null) {
      throw Exception('No se pudo procesar la imagen');
    }

    // ANÁLISIS AVANZADO DE CARACTERÍSTICAS
    final features = _extractPlantFeatures(image);
    
    // Convertir a Map<String, double> para el clasificador
    final featuresDouble = features.map((key, value) => MapEntry(key, value as double));
    
    // 🔍 DEBUG: Mostrar valores detectados
    print('\n🔍 === ANÁLISIS DE CARACTERÍSTICAS ===');
    print('Verde total: ${(featuresDouble['greenRatio']! * 100).toStringAsFixed(1)}%');
    print('Verde oscuro: ${(featuresDouble['darkGreenRatio']! * 100).toStringAsFixed(1)}%');
    print('Verde claro: ${(featuresDouble['lightGreenRatio']! * 100).toStringAsFixed(1)}%');
    print('⚠️ Amarillo: ${(featuresDouble['yellowRatio']! * 100).toStringAsFixed(1)}%');
    print('⚠️ Marrón: ${(featuresDouble['brownRatio']! * 100).toStringAsFixed(1)}%');
    print('Oscuro: ${(featuresDouble['darkRatio']! * 100).toStringAsFixed(1)}%');
    print('Blanco: ${(featuresDouble['whiteRatio']! * 100).toStringAsFixed(1)}%');
    print('Saturación: ${(featuresDouble['saturation']! * 100).toStringAsFixed(1)}%');
    print('Brillo: ${featuresDouble['brightness']!.toStringAsFixed(1)}');
    print('🔍 Textura: ${featuresDouble['textureComplexity']!.toStringAsFixed(1)}');
    print('🔍 Uniformidad: ${featuresDouble['surfaceUniformity']!.toStringAsFixed(1)}');
    print('=====================================\n');
    
    // CLASIFICACIÓN CON MODELO ENTRENADO
    final plantId = PlantTrainer.classify(featuresDouble);
    final plantaDetectada = _getPlantById(plantId) ?? _classifyPlant(features);
    
    // EVALUACIÓN DE SALUD
    final salud = _evaluateHealth(features);
    
    // DIAGNÓSTICO DE NECESIDADES
    final necesitaAgua = _diagnosisWater(features, salud);
    final necesitaSol = _diagnosisSunlight(features, salud);
    
    // DETECCIÓN DE PROBLEMAS
    final enfermedades = _detectProblems(features, salud);
    
    // RECOMENDACIONES PERSONALIZADAS
    final recomendaciones = _generateSmartRecommendations(
      plantaDetectada,
      salud,
      necesitaAgua,
      necesitaSol,
      enfermedades,
      features,
    );

    return PlantResult(
      nombre: plantaDetectada.nombre,
      nombreCientifico: plantaDetectada.nombreCientifico,
      salud: salud,
      necesitaAgua: necesitaAgua,
      necesitaSol: necesitaSol,
      enfermedades: enfermedades,
      recomendaciones: recomendaciones,
      infoDelCatalogo: plantaDetectada,
    );
  }

  /// Extrae características avanzadas de la imagen
  static Map<String, dynamic> _extractPlantFeatures(img.Image image) {
    int totalPixels = 0;
    
    // Contadores de colores
    int greenPixels = 0;
    int darkGreenPixels = 0;
    int lightGreenPixels = 0;
    int yellowPixels = 0;
    int brownPixels = 0;
    int whitePixels = 0;
    int darkPixels = 0;
    
    // Acumuladores
    double totalBrightness = 0;
    double totalSaturation = 0;
    double totalHue = 0;
    
    // Análisis de textura
    List<int> edgePixels = [];
    
    // Análisis de uniformidad (para detectar superficies lisas vs texturadas)
    List<double> pixelVariances = [];
    
    // Muestrear imagen
    for (int y = 0; y < image.height; y += 8) {
      for (int x = 0; x < image.width; x += 8) {
        final pixel = image.getPixel(x, y);
        final r = pixel.r.toInt();
        final g = pixel.g.toInt();
        final b = pixel.b.toInt();

        totalPixels++;

        // Brillo
        final brightness = (r + g + b) / 3;
        totalBrightness += brightness;

        // Saturación
        final maxC = max(r, max(g, b)).toDouble();
        final minC = min(r, min(g, b)).toDouble();
        final saturation = maxC == 0 ? 0.0 : (maxC - minC) / maxC;
        totalSaturation += saturation;

        // Hue (matiz)
        double hue = 0;
        if (maxC != minC) {
          final delta = maxC - minC;
          if (maxC == r) {
            hue = 60 * (((g - b) / delta) % 6);
          } else if (maxC == g) {
            hue = 60 * (((b - r) / delta) + 2);
          } else {
            hue = 60 * (((r - g) / delta) + 4);
          }
        }
        if (hue < 0) hue += 360;
        totalHue += hue;

        // Clasificación de color detallada
        if (g > r && g > b && g > 60) {
          if (g > 150 && saturation > 0.3) {
            darkGreenPixels++; // Verde oscuro (saludable)
          } else if (g < 120 || saturation < 0.25) {
            lightGreenPixels++; // Verde claro (débil)
          } else {
            greenPixels++; // Verde normal
          }
        } else if (r > 180 && g > 180 && b < 120) {
          yellowPixels++; // Amarillo (estrés)
        } else if (r > 100 && r < 180 && g > 80 && g < 150 && b < 100) {
          brownPixels++; // Marrón (seco)
        } else if (r > 200 && g > 200 && b > 200) {
          whitePixels++; // Blanco (sobre-exposición)
        } else if (brightness < 50) {
          darkPixels++; // Oscuro
        }

        // Detección de bordes (textura)
        if (x > 0 && y > 0) {
          final prevPixel = image.getPixel(x - 8, y - 8);
          final diff = ((r - prevPixel.r).abs() + 
                       (g - prevPixel.g).abs() + 
                       (b - prevPixel.b).abs()) ~/ 3;
          if (diff > 30) {
            edgePixels.add(diff);
          }
          
          // Varianza local (para detectar superficies lisas como sábila)
          pixelVariances.add(diff.toDouble());
        }
      }
    }

    final avgBrightness = totalBrightness / totalPixels;
    final avgSaturation = totalSaturation / totalPixels;
    final avgHue = totalHue / totalPixels;
    
    final greenRatio = (greenPixels + darkGreenPixels + lightGreenPixels) / totalPixels;
    final darkGreenRatio = darkGreenPixels / totalPixels;
    final lightGreenRatio = lightGreenPixels / totalPixels;
    final yellowRatio = yellowPixels / totalPixels;
    final brownRatio = brownPixels / totalPixels;
    final whiteRatio = whitePixels / totalPixels;
    final darkRatio = darkPixels / totalPixels;
    
    final textureComplexity = edgePixels.isEmpty ? 0.0 : 
        edgePixels.reduce((a, b) => a + b) / edgePixels.length;
    
    // Calcular uniformidad (superficie lisa = baja varianza)
    final avgVariance = pixelVariances.isEmpty ? 0.0 :
        pixelVariances.reduce((a, b) => a + b) / pixelVariances.length;

    return {
      'brightness': avgBrightness,
      'saturation': avgSaturation,
      'hue': avgHue,
      'greenRatio': greenRatio,
      'darkGreenRatio': darkGreenRatio,
      'lightGreenRatio': lightGreenRatio,
      'yellowRatio': yellowRatio,
      'brownRatio': brownRatio,
      'whiteRatio': whiteRatio,
      'darkRatio': darkRatio,
      'textureComplexity': textureComplexity,
      'surfaceUniformity': avgVariance, // Baja = lisa (sábila), Alta = texturada
    };
  }

  /// Clasifica el tipo de planta usando características (MEJORADO CON DETECCIÓN DE FORMA)
  static PlantInfo _classifyPlant(Map<String, dynamic> features) {
    final brightness = features['brightness'] as double;
    final saturation = features['saturation'] as double;
    final hue = features['hue'] as double;
    final greenRatio = features['greenRatio'] as double;
    final darkGreenRatio = features['darkGreenRatio'] as double;
    final lightGreenRatio = features['lightGreenRatio'] as double;
    final yellowRatio = features['yellowRatio'] as double;
    final brownRatio = features['brownRatio'] as double;
    final texture = features['textureComplexity'] as double;

    // Sistema de puntuación mejorado
    Map<String, double> scores = {
      'savila': 0,
      'bugambilia': 0,
      'hierbabuena': 0,
      'oregano': 0,
      'albahaca': 0,
    };

    // === SÁBILA: CARACTERÍSTICA CRÍTICA = TEXTURA MUY LISA (hojas carnosas) ===
    // La sábila es una SUCULENTA, tiene superficie lisa y brillante
    // IMPORTANTE: Los bordes dentados pueden aumentar la textura, pero el CENTRO es liso
    print('🔍 TEXTURA: ${texture.toStringAsFixed(1)} - Evaluando sábila...');
    if (texture < 28) {
      scores['savila'] = scores['savila']! + 25; // MEGA BOOST - textura ULTRA lisa
      print('   ✅ TEXTURA ULTRA LISA (<28) -> +25 puntos sábila');
    }
    if (texture < 32) {
      scores['savila'] = scores['savila']! + 18; // CRÍTICO
      print('   ✅ TEXTURA MUY LISA (<32) -> +18 puntos sábila');
    }
    if (texture < 36) scores['savila'] = scores['savila']! + 10;
    
    // REGLA ESPECIAL: Sábila con bordes dentados (textura media por espinas, pero NO es hierba)
    // Característica: verde grisáceo/amarillento + baja saturación + verde claro
    if (texture >= 35 && texture < 65 && 
        saturation < 0.45 && 
        lightGreenRatio > 0.12 && 
        (yellowRatio > 0.03 || brownRatio > 0.03) &&
        greenRatio > 0.35 && greenRatio < 0.65) {
      scores['savila'] = scores['savila']! + 15; // BOOST para sábila con bordes visibles
      print('   ✅ PATRÓN SÁBILA CON BORDES DENTADOS -> +15 puntos');
    }
    
    if (saturation < 0.35) scores['savila'] = scores['savila']! + 5;
    if (greenRatio > 0.30 && greenRatio < 0.65) scores['savila'] = scores['savila']! + 4;
    if (brightness > 100 && brightness < 180) scores['savila'] = scores['savila']! + 3;
    if (yellowRatio > 0.04 && yellowRatio < 0.25) scores['savila'] = scores['savila']! + 4;
    if (lightGreenRatio > 0.08) scores['savila'] = scores['savila']! + 3;
    // BOOST especial combinado
    if (texture < 32 && saturation < 0.38 && (yellowRatio > 0.05 || lightGreenRatio > 0.12)) {
      scores['savila'] = scores['savila']! + 10;
    }
    // Penalización si tiene textura MUY alta (hojas muy arrugadas, no es sábila)
    if (texture > 70) scores['savila'] = scores['savila']! - 10;
    if (texture > 85) scores['savila'] = scores['savila']! - 15;
    
    // === BUGAMBILIA: Colores vibrantes, alta saturación ===
    if (saturation > 0.55) scores['bugambilia'] = scores['bugambilia']! + 6;
    if (brightness > 150) scores['bugambilia'] = scores['bugambilia']! + 3;
    if (hue < 90 || hue > 180) scores['bugambilia'] = scores['bugambilia']! + 3;
    if (texture > 35) scores['bugambilia'] = scores['bugambilia']! + 2;
    if (saturation < 0.40) scores['bugambilia'] = scores['bugambilia']! - 5;
    
    // === HIERBABUENA: Verde brillante medio, hojas redondeadas ===
    // CARACTERÍSTICAS CLAVE: Verde vibrante, saturación media-alta, textura media
    if (hue >= 110 && hue <= 145) scores['hierbabuena'] = scores['hierbabuena']! + 3;
    if (saturation >= 0.42 && saturation <= 0.58) scores['hierbabuena'] = scores['hierbabuena']! + 5; // MÁS VIBRANTE
    if (texture >= 35 && texture < 55) scores['hierbabuena'] = scores['hierbabuena']! + 3;
    if (brightness >= 125 && brightness <= 175) scores['hierbabuena'] = scores['hierbabuena']! + 2;
    if (darkGreenRatio > 0.18 && darkGreenRatio < 0.32) scores['hierbabuena'] = scores['hierbabuena']! + 3;
    // Penalización si es muy pálido o tiene mucho amarillo (no es hierbabuena sana)
    if (lightGreenRatio > 0.28) scores['hierbabuena'] = scores['hierbabuena']! - 4;
    if (yellowRatio > 0.10) scores['hierbabuena'] = scores['hierbabuena']! - 5;
    if (saturation < 0.35) scores['hierbabuena'] = scores['hierbabuena']! - 4;
    // Penalización si textura muy lisa (es sábila, no hierbabuena)
    if (texture < 32) scores['hierbabuena'] = scores['hierbabuena']! - 20;
    
    // === ORÉGANO: Características distintivas ===
    // CLAVE 1: Verde PÁLIDO/CLARO (no intenso como albahaca o hierbabuena)
    // CLAVE 2: Hojas con TEXTURA MEDIA (bordes dentados pero NO carnosas)
    // CLAVE 3: Verde grisáceo, saturación BAJA-MEDIA
    // CRÍTICO: NO confundir con sábila (sábila tiene textura MUY lisa <32)
    if (saturation >= 0.22 && saturation < 0.45) scores['oregano'] = scores['oregano']! + 5;
    if (lightGreenRatio > 0.15) scores['oregano'] = scores['oregano']! + 5;
    if (texture >= 35 && texture < 52) scores['oregano'] = scores['oregano']! + 6; // Textura MEDIA-ALTA solamente
    if (hue >= 95 && hue <= 135) scores['oregano'] = scores['oregano']! + 3;
    if (brightness >= 110 && brightness <= 170) scores['oregano'] = scores['oregano']! + 3;
    if (yellowRatio > 0.05 && yellowRatio < 0.20) scores['oregano'] = scores['oregano']! + 4;
    if (greenRatio > 0.35 && greenRatio < 0.60) scores['oregano'] = scores['oregano']! + 2;
    // Bonificación: verde pálido + saturación baja + amarillo + textura MEDIA-ALTA
    if (lightGreenRatio > 0.18 && saturation < 0.40 && yellowRatio > 0.04 && texture >= 35) {
      scores['oregano'] = scores['oregano']! + 6;
    }
    // PENALIZACIÓN CRÍTICA si textura MUY LISA (es sábila, NO orégano)
    if (texture < 32) {
      scores['oregano'] = scores['oregano']! - 30; // PENALIZACIÓN SEVERA
      print('   ❌ TEXTURA MUY LISA (<32) -> -30 puntos orégano (probablemente sábila)');
    }
    if (texture < 28) {
      scores['oregano'] = scores['oregano']! - 50; // PENALIZACIÓN EXTREMA
      print('   ❌ TEXTURA ULTRA LISA (<28) -> -50 puntos orégano (definitivamente NO es orégano)');
    }
    // Otras penalizaciones
    if (darkGreenRatio > 0.28) scores['oregano'] = scores['oregano']! - 5;
    if (saturation > 0.50) scores['oregano'] = scores['oregano']! - 5;
    if (brightness > 180) scores['oregano'] = scores['oregano']! - 3;
    
    // === ALBAHACA: Verde INTENSO oscuro, hojas GRANDES, textura marcada ===
    if (darkGreenRatio > 0.25) scores['albahaca'] = scores['albahaca']! + 6;
    if (saturation > 0.45) scores['albahaca'] = scores['albahaca']! + 5; // MUY SATURADO
    if (texture >= 45) scores['albahaca'] = scores['albahaca']! + 5;
    if (hue >= 100 && hue <= 140) scores['albahaca'] = scores['albahaca']! + 3;
    if (greenRatio > 0.45) scores['albahaca'] = scores['albahaca']! + 3;
    if (brightness >= 95 && brightness <= 155) scores['albahaca'] = scores['albahaca']! + 2;
    // Penalización si es muy claro o pálido (no es albahaca)
    if (darkGreenRatio < 0.15) scores['albahaca'] = scores['albahaca']! - 5;
    if (lightGreenRatio > 0.25) scores['albahaca'] = scores['albahaca']! - 4;
    if (saturation < 0.38) scores['albahaca'] = scores['albahaca']! - 4;
    // Penalización si textura muy lisa (es sábila, no albahaca)
    if (texture < 32) scores['albahaca'] = scores['albahaca']! - 20;

    // Encontrar la mejor coincidencia
    String bestMatch = 'oregano';
    double maxScore = -999;
    double secondMaxScore = -999;
    
    scores.forEach((key, value) {
      if (value > maxScore) {
        secondMaxScore = maxScore;
        maxScore = value;
        bestMatch = key;
      } else if (value > secondMaxScore) {
        secondMaxScore = value;
      }
    });

    // DEBUG: Mostrar puntuaciones
    print('\n📊 === PUNTUACIONES DE CLASIFICACIÓN ===');
    scores.forEach((plant, score) {
      print('$plant: ${score.toStringAsFixed(1)} ${plant == bestMatch ? "👑 GANADOR" : ""}');
    });
    print('Diferencia con segundo lugar: ${(maxScore - secondMaxScore).toStringAsFixed(1)}');
    print('=========================================\n');

    // Mapear a PlantInfo
    switch (bestMatch) {
      case 'savila':
        return PlantCatalog.plantas[0];
      case 'bugambilia':
        return PlantCatalog.plantas[1];
      case 'hierbabuena':
        return PlantCatalog.plantas[2];
      case 'oregano':
        return PlantCatalog.plantas[3];
      case 'albahaca':
        return PlantCatalog.plantas[4];
      default:
        return PlantCatalog.plantas[3];
    }
  }

  /// Evalúa la salud de la planta con MÁXIMA SENSIBILIDAD
  static int _evaluateHealth(Map<String, dynamic> features) {
    int salud = 100;

    final greenRatio = features['greenRatio'] as double;
    final darkGreenRatio = features['darkGreenRatio'] as double;
    final yellowRatio = features['yellowRatio'] as double;
    final brownRatio = features['brownRatio'] as double;
    final whiteRatio = features['whiteRatio'] as double;
    final darkRatio = features['darkRatio'] as double;
    final saturation = features['saturation'] as double;
    final brightness = features['brightness'] as double;
    final lightGreenRatio = features['lightGreenRatio'] as double;

    // 🌿 Verde oscuro = salud excelente
    if (darkGreenRatio > 0.30) {
      salud += 5;
    } else if (darkGreenRatio > 0.20) {
      salud += 2;
    } else if (darkGreenRatio < 0.08) {
      salud -= 25;
    } else if (darkGreenRatio < 0.12) {
      salud -= 15;
    }

    // 🍃 Proporción de verde general
    if (greenRatio > 0.60) {
      salud += 5;
    } else if (greenRatio > 0.50) {
      salud += 2;
    } else if (greenRatio < 0.25) {
      salud -= 35;
    } else if (greenRatio < 0.35) {
      salud -= 20;
    } else if (greenRatio < 0.45) {
      salud -= 10;
    }

    // 🌾 Amarillamiento (MÁXIMA SENSIBILIDAD - problema crítico)
    if (yellowRatio > 0.25) {
      salud -= 45;  // Crítico
    } else if (yellowRatio > 0.18) {
      salud -= 35;  // Muy severo
    } else if (yellowRatio > 0.12) {
      salud -= 28;  // Severo
    } else if (yellowRatio > 0.08) {
      salud -= 20;  // Moderado
    } else if (yellowRatio > 0.05) {
      salud -= 12;  // Leve pero visible
    } else if (yellowRatio > 0.02) {
      salud -= 6;   // Muy leve
    }

    // 🍂 Manchas marrones (MÁXIMA SENSIBILIDAD - daño visible)
    if (brownRatio > 0.25) {
      salud -= 50;  // Extremo
    } else if (brownRatio > 0.18) {
      salud -= 40;  // Crítico
    } else if (brownRatio > 0.12) {
      salud -= 32;  // Severo
    } else if (brownRatio > 0.08) {
      salud -= 25;  // Moderado-Alto
    } else if (brownRatio > 0.05) {
      salud -= 18;  // Moderado
    } else if (brownRatio > 0.03) {
      salud -= 10;  // Leve
    } else if (brownRatio > 0.01) {
      salud -= 5;   // Muy leve
    }

    // ⚫ Manchas oscuras (hongos)
    if (darkRatio > 0.40) {
      salud -= 35;
    } else if (darkRatio > 0.30) {
      salud -= 28;
    } else if (darkRatio > 0.22) {
      salud -= 18;
    } else if (darkRatio > 0.15) {
      salud -= 10;
    }

    // 🦠 Moho blanco
    if (whiteRatio > 0.18 && saturation < 0.25) {
      salud -= 30;
    } else if (whiteRatio > 0.12 && saturation < 0.28) {
      salud -= 20;
    } else if (whiteRatio > 0.08 && saturation < 0.32) {
      salud -= 12;
    }

    // 💚 Saturación (viveza del color)
    if (saturation > 0.55) {
      salud += 4;
    } else if (saturation > 0.45) {
      salud += 2;
    } else if (saturation < 0.18) {
      salud -= 25;
    } else if (saturation < 0.25) {
      salud -= 15;
    } else if (saturation < 0.32) {
      salud -= 8;
    }

    // 💡 Brillo extremo
    if (brightness < 50) {
      salud -= 28;
    } else if (brightness < 70) {
      salud -= 20;
    } else if (brightness < 85) {
      salud -= 12;
    } else if (brightness > 230) {
      salud -= 22;
    } else if (brightness > 200) {
      salud -= 15;
    } else if (brightness > 180) {
      salud -= 8;
    }

    // 🥀 Hojas débiles (verde muy claro)
    if (lightGreenRatio > 0.35) {
      salud -= 20;
    } else if (lightGreenRatio > 0.28) {
      salud -= 15;
    } else if (lightGreenRatio > 0.20) {
      salud -= 10;
    }

    // ⚠️ PENALIZACIONES COMBINADAS (problemas múltiples)
    if (yellowRatio > 0.05 && brownRatio > 0.05) {
      salud -= 20; // Amarillo + marrón = problema serio
    }
    if (yellowRatio > 0.08 && lightGreenRatio > 0.20) {
      salud -= 15; // Amarillo + hojas débiles
    }
    if (brownRatio > 0.08 && darkRatio > 0.20) {
      salud -= 15; // Marrón + manchas oscuras
    }
    if (saturation < 0.25 && lightGreenRatio > 0.25) {
      salud -= 12; // Baja saturación + hojas pálidas
    }

    // ✅ Bonificación por estado óptimo (MUY ESTRICTA)
    if (darkGreenRatio > 0.25 && saturation > 0.45 && yellowRatio < 0.02 && brownRatio < 0.02 && lightGreenRatio < 0.15) {
      salud += 8; // Planta perfecta
    }

    print('💚 Salud calculada: $salud (antes de límites)');
    
    return max(50, min(100, salud));
  }

  /// Diagnóstico de necesidad de agua
  static bool _diagnosisWater(Map<String, dynamic> features, int salud) {
    final yellowRatio = features['yellowRatio'] as double;
    final brownRatio = features['brownRatio'] as double;
    final saturation = features['saturation'] as double;

    return (yellowRatio > 0.12 || brownRatio > 0.08 || saturation < 0.28) && salud < 82;
  }

  /// Diagnóstico de necesidad de luz
  static bool _diagnosisSunlight(Map<String, dynamic> features, int salud) {
    final brightness = features['brightness'] as double;
    final darkRatio = features['darkRatio'] as double;
    final lightGreenRatio = features['lightGreenRatio'] as double;

    return (brightness < 95 || darkRatio > 0.25 || lightGreenRatio > 0.2) && salud < 88;
  }

  /// Detecta problemas específicos y enfermedades (MUCHO MÁS SENSIBLE)
  static List<String> _detectProblems(Map<String, dynamic> features, int salud) {
    final problems = <String>[];
    
    final brownRatio = features['brownRatio'] as double;
    final yellowRatio = features['yellowRatio'] as double;
    final darkRatio = features['darkRatio'] as double;
    final whiteRatio = features['whiteRatio'] as double;
    final lightGreenRatio = features['lightGreenRatio'] as double;
    final darkGreenRatio = features['darkGreenRatio'] as double;
    final saturation = features['saturation'] as double;
    final brightness = features['brightness'] as double;

    // 🌾 AMARILLAMIENTO / CLOROSIS (MÁS SENSIBLE)
    if (yellowRatio > 0.15) {
      problems.add('🌾 Clorosis severa - hojas muy amarillas, falta nutrientes críticos');
    } else if (yellowRatio > 0.08) {
      problems.add('🌾 Clorosis moderada - manchas amarillas visibles');
    } else if (yellowRatio > 0.04) {
      problems.add('⚠️ Inicio de amarillamiento - vigilar de cerca');
    }

    // 🍂 MANCHAS MARRONES / HOJAS SECAS (MÁS SENSIBLE)
    if (brownRatio > 0.12) {
      problems.add('🍂 Manchas marrones severas - hojas secas o quemadas');
    } else if (brownRatio > 0.06) {
      problems.add('🍂 Manchas marrones detectadas - daño en tejido foliar');
    } else if (brownRatio > 0.03) {
      problems.add('⚠️ Pequeñas manchas marrones - inicio de daño');
    }

    // 🍄 HONGOS / MANCHAS OSCURAS / MOHO
    if (darkRatio > 0.30) {
      problems.add('🍄 Posible infección por hongos o manchas negras');
    } else if (darkRatio > 0.20) {
      problems.add('⚠️ Manchas oscuras detectadas - monitorear hongos');
    }

    // 🦠 MILDIU / MOHO BLANCO
    if (whiteRatio > 0.15 && saturation < 0.25) {
      problems.add('🦠 Posible mildiu polvoriento (moho blanco en hojas)');
    } else if (whiteRatio > 0.10 && saturation < 0.30) {
      problems.add('⚠️ Áreas blanquecinas - revisar por moho');
    }

    // 🥀 HOJAS MARCHITAS / DÉBILES
    if (lightGreenRatio > 0.25 && saturation < 0.30) {
      problems.add('🥀 Hojas débiles o marchitas - falta vigor');
    } else if (lightGreenRatio > 0.18 && saturation < 0.35) {
      problems.add('⚠️ Hojas pálidas - posible deficiencia');
    }

    // 💧 DESHIDRATACIÓN (MÁS SENSIBLE)
    if (brownRatio > 0.05 && yellowRatio > 0.05) {
      problems.add('💧 Signos de deshidratación - regar pronto');
    }

    // 🌡️ QUEMADURAS POR SOL
    if (whiteRatio > 0.12 && brownRatio > 0.08 && brightness > 180) {
      problems.add('🌡️ Quemaduras por exceso de sol directo');
    } else if (whiteRatio > 0.08 && brownRatio > 0.05 && brightness > 170) {
      problems.add('⚠️ Posible estrés por sol - revisar exposición');
    }

    // 🐛 POSIBLES PLAGAS
    if (darkGreenRatio < 0.08 && yellowRatio > 0.10 && brownRatio > 0.03) {
      problems.add('🐛 Posible presencia de plagas (pulgones, ácaros o mosca blanca)');
    } else if (yellowRatio > 0.08 && brownRatio > 0.04) {
      problems.add('⚠️ Patrón irregular - revisar por plagas');
    }

    // 🍃 FALTA DE NUTRIENTES GENERAL
    if (saturation < 0.22 && lightGreenRatio > 0.20) {
      problems.add('🍃 Deficiencia nutricional - necesita fertilizante');
    } else if (saturation < 0.28 && yellowRatio > 0.05) {
      problems.add('⚠️ Posible falta de nutrientes - considerar fertilizar');
    }

    // ⚫ NECROSIS / TEJIDO MUERTO
    if (brownRatio > 0.20 || (darkRatio > 0.25 && brownRatio > 0.10)) {
      problems.add('⚫ Necrosis foliar - tejido vegetal muerto o moribundo');
    }

    return problems;
  }

  /// Genera recomendaciones inteligentes y específicas
  static List<String> _generateSmartRecommendations(
    PlantInfo planta,
    int salud,
    bool necesitaAgua,
    bool necesitaSol,
    List<String> enfermedades,
    Map<String, dynamic> features,
  ) {
    final recomendaciones = <String>[];
    final brownRatio = features['brownRatio'] as double;
    final yellowRatio = features['yellowRatio'] as double;
    final darkRatio = features['darkRatio'] as double;
    final whiteRatio = features['whiteRatio'] as double;

    // ========== ESTADO GENERAL ==========
    if (salud >= 88) {
      recomendaciones.add('🌟 ¡EXCELENTE! Tu ${planta.nombre} está muy saludable');
      recomendaciones.add('✅ Continúa con los cuidados actuales');
    } else if (salud >= 75) {
      recomendaciones.add('👍 BIEN - Tu ${planta.nombre} está en buen estado');
      recomendaciones.add('⚠️ Revisar pequeños detalles para optimizar salud');
    } else if (salud >= 60) {
      recomendaciones.add('⚠️ ATENCIÓN NECESARIA - Planta con problemas moderados');
      recomendaciones.add('🔧 Actúa pronto para evitar deterioro mayor');
    } else {
      recomendaciones.add('🚨 URGENTE - Tu ${planta.nombre} necesita atención inmediata');
      recomendaciones.add('⚡ Intervención rápida necesaria para salvar la planta');
    }

    // ========== DIAGNÓSTICO ESPECÍFICO ==========
    
    // 🍂 MANCHAS MARRONES
    if (brownRatio > 0.15) {
      recomendaciones.add('');
      recomendaciones.add('🍂 PROBLEMA: Manchas marrones severas');
      recomendaciones.add('   • Retira todas las hojas marrones o secas');
      recomendaciones.add('   • Reduce el riego si el sustrato está húmedo');
      recomendaciones.add('   • Aleja de corrientes de aire o calor excesivo');
      if (planta.nombre.toLowerCase().contains('bugambilia')) {
        recomendaciones.add('   • Bugambilia: normal que pierda hojas, pero exceso indica estrés');
      }
    }

    // 🌾 AMARILLAMIENTO
    if (yellowRatio > 0.15) {
      recomendaciones.add('');
      recomendaciones.add('🌾 PROBLEMA: Hojas amarillentas');
      recomendaciones.add('   • Aplica fertilizante líquido cada 15 días');
      recomendaciones.add('   • Verifica pH del sustrato (debe ser 6.0-7.0)');
      recomendaciones.add('   • Puede indicar falta de hierro o nitrógeno');
      recomendaciones.add('   • Si solo hojas bajas: normal, si son nuevas: problema');
    }

    // 🍄 HONGOS
    if (darkRatio > 0.25 || whiteRatio > 0.12) {
      recomendaciones.add('');
      recomendaciones.add('🍄 PROBLEMA: Posible infección por hongos');
      recomendaciones.add('   • Aplica fungicida orgánico (aceite de neem o cobre)');
      recomendaciones.add('   • Retira hojas infectadas y deséchalas');
      recomendaciones.add('   • Mejora ventilación y reduce humedad ambiente');
      recomendaciones.add('   • NO mojes las hojas al regar');
      recomendaciones.add('   • Separa de otras plantas para evitar contagio');
    }

    // 💧 RIEGO
    recomendaciones.add('');
    if (necesitaAgua) {
      recomendaciones.add('💧 RIEGO: Necesita agua');
      recomendaciones.add('   • ${planta.cuidadoAgua}');
      recomendaciones.add('   • Riega hasta que drene por abajo');
      recomendaciones.add('   • Verifica que el sustrato drene bien');
    } else {
      recomendaciones.add('💧 RIEGO: Nivel de hidratación adecuado');
      recomendaciones.add('   • Mantén el ritmo actual de riego');
    }

    // ☀️ LUZ
    recomendaciones.add('');
    if (necesitaSol) {
      recomendaciones.add('☀️ LUZ: Necesita más iluminación');
      recomendaciones.add('   • ${planta.cuidadoSol}');
      recomendaciones.add('   • Mueve a un lugar más luminoso');
      recomendaciones.add('   • Rota la planta cada semana para crecimiento uniforme');
    } else {
      recomendaciones.add('☀️ LUZ: Exposición correcta');
      recomendaciones.add('   • Ubicación actual es buena');
    }

    // 🌿 NUTRICIÓN
    if (salud < 75) {
      recomendaciones.add('');
      recomendaciones.add('🌿 NUTRICIÓN: Fertilizar');
      recomendaciones.add('   • Aplica fertilizante NPK balanceado (10-10-10)');
      recomendaciones.add('   • Alterna con compost orgánico cada mes');
      recomendaciones.add('   • Evita sobre-fertilizar (quema las raíces)');
    }

    // 🐛 PLAGAS
    if (yellowRatio > 0.15 && brownRatio > 0.05 && darkRatio < 0.15) {
      recomendaciones.add('');
      recomendaciones.add('🐛 PREVENCIÓN PLAGAS:');
      recomendaciones.add('   • Inspecciona hojas (arriba y abajo) semanalmente');
      recomendaciones.add('   • Limpia hojas con agua jabonosa si ves insectos');
      recomendaciones.add('   • Aceite de neem previene pulgones y ácaros');
    }

    // 📋 CUIDADOS GENERALES
    recomendaciones.add('');
    recomendaciones.add('📋 SOBRE ${planta.nombre.toUpperCase()}:');
    recomendaciones.add('   ${planta.descripcion}');
    
    if (enfermedades.isNotEmpty) {
      recomendaciones.add('');
      recomendaciones.add('⚠️ MONITOREAR:');
      recomendaciones.add('   • Revisa la evolución en 3-5 días');
      recomendaciones.add('   • Toma fotos para comparar progreso');
    }

    return recomendaciones;
  }

  /// Obtiene PlantInfo por ID
  static PlantInfo? _getPlantById(String plantId) {
    switch (plantId) {
      case 'savila':
        return PlantCatalog.plantas[0];
      case 'bugambilia':
        return PlantCatalog.plantas[1];
      case 'hierbabuena':
        return PlantCatalog.plantas[2];
      case 'oregano':
        return PlantCatalog.plantas[3];
      case 'albahaca':
        return PlantCatalog.plantas[4];
      default:
        return null;
    }
  }
}
