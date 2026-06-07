import 'dart:typed_data';
import 'package:flutter/services.dart';
import 'package:image/image.dart' as img;
import 'dart:math';

/// Sistema de "entrenamiento" usando TODAS las fotos de referencia
class PlantTrainer {
  static final Map<String, PlantProfile> _profiles = {};
  static bool _isTrained = false;

  /// Entrena el modelo con TODAS las fotos de assets
  static Future<void> train() async {
    if (_isTrained) return;

    print('🌱 Entrenando modelo con fotos de referencia...');

    // Definir todas las imágenes por planta
    final plantImages = {
      'savila': [
        'IMG_20260518_110413.jpg',
        'IMG_20260518_110415.jpg',
        'IMG_20260518_110418.jpg',
        'IMG_20260518_110421.jpg',
        'IMG_20260518_110424.jpg',
        'IMG_20260518_110427.jpg',
        'IMG_20260518_110432.jpg',
        'IMG_20260518_110434.jpg',
        'IMG_20260518_110440.jpg',
        'IMG_20260518_110441.jpg',
        'IMG_20260518_110445.jpg',
        'IMG_20260518_110448.jpg',
        'IMG_20260518_110451.jpg',
        'IMG_20260518_110452.jpg',
        'IMG_20260518_110454.jpg',
        'IMG_20260518_110456.jpg',
        'IMG_20260518_110458.jpg',
        'IMG_20260518_110500.jpg',
        'IMG_20260518_110503.jpg',
        'IMG_20260518_110505.jpg',
        'IMG_20260518_110509.jpg',
        'IMG_20260518_110512.jpg',
      ],
      'bugambilia': [
        'IMG-20260518-WA0045.jpg',
        'IMG-20260518-WA0046.jpg',
        'IMG-20260518-WA0047.jpg',
        'IMG-20260518-WA0048.jpg',
        'IMG-20260518-WA0049.jpg',
        'IMG-20260518-WA0050.jpg',
        'IMG-20260518-WA0051.jpg',
        'IMG-20260518-WA0052.jpg',
        'IMG-20260518-WA0053.jpg',
        'IMG-20260518-WA0054.jpg',
        'IMG-20260518-WA0055.jpg',
        'IMG-20260518-WA0056.jpg',
        'IMG-20260518-WA0057.jpg',
        'IMG-20260518-WA0058.jpg',
        'IMG-20260518-WA0059.jpg',
        'IMG-20260518-WA0060.jpg',
        'IMG-20260518-WA0061.jpg',
        'IMG-20260518-WA0062.jpg',
        'IMG-20260518-WA0063.jpg',
        'IMG-20260518-WA0064.jpg',
        'IMG-20260518-WA0065.jpg',
      ],
      'hierbabuena': [
        'hierbabuena.jpg',
        'hierbabuena1.jpg',
        'hierbabuena2.jpg',
        'hierbabuena3.jpg',
        'hierbabuena4.jpg',
        'hierbabuena5.jpg',
        'hierbabuena6.jpg',
        'hierbabuena7.jpg',
        'hierbabuena8.jpg',
      ],
      'oregano': [
        'IMG_20260518_110743.jpg',
        'IMG_20260518_110747.jpg',
        'IMG_20260518_110749.jpg',
        'IMG_20260518_110751.jpg',
        'IMG_20260518_110753.jpg',
        'IMG_20260518_110756.jpg',
        'IMG_20260518_110759.jpg',
        'IMG_20260518_110803.jpg',
        'IMG_20260518_110804.jpg',
        'IMG_20260518_110806.jpg',
        'IMG_20260518_110808.jpg',
        'IMG_20260518_110810.jpg',
        'IMG_20260518_110813.jpg',
        'IMG_20260518_110817.jpg',
        'IMG_20260518_110827.jpg',
        'IMG_20260518_110832.jpg',
        'IMG_20260518_110834.jpg',
        'IMG_20260518_110838.jpg',
        'IMG_20260518_110840.jpg',
        'IMG_20260518_110843.jpg',
      ],
      'albahaca': [
        'IMG_20260518_110915.jpg',
        'IMG_20260518_110918.jpg',
        'IMG_20260518_110922.jpg',
        'IMG_20260518_110925.jpg',
        'IMG_20260518_110929.jpg',
        'IMG_20260518_110935.jpg',
        'IMG_20260518_110938.jpg',
        'IMG_20260518_110948.jpg',
        'IMG_20260518_110951.jpg',
        'IMG_20260518_111001.jpg',
        'IMG_20260518_111004.jpg',
        'IMG_20260518_111009.jpg',
        'IMG_20260518_111012.jpg',
        'IMG_20260518_111024.jpg',
        'IMG_20260518_111027.jpg',
        'IMG_20260518_111104.jpg',
        'IMG_20260518_111112.jpg',
        'IMG_20260518_111116.jpg',
        'IMG_20260518_111117.jpg',
        'IMG_20260518_111131.jpg',
        'IMG_20260518_111141.jpg',
        'IMG_20260518_111145.jpg',
        'IMG_20260518_111151.jpg',
        'IMG_20260518_111155.jpg',
      ],
    };

    // Entrenar cada planta con TODAS sus imágenes
    for (final entry in plantImages.entries) {
      await _trainPlant(entry.key, entry.value);
    }

    _isTrained = true;
    print('✅ Modelo entrenado exitosamente');
  }

  /// Entrena una planta con todas sus imágenes
  static Future<void> _trainPlant(String plantId, List<String> imageNames) async {
    final features = <Map<String, double>>[];
    int loaded = 0;

    for (final imageName in imageNames) {
      try {
        final imagePath = 'assets/plants/$plantId/$imageName';
        final ByteData data = await rootBundle.load(imagePath);
        final Uint8List bytes = data.buffer.asUint8List();
        final image = img.decodeImage(bytes);

        if (image != null) {
          final feature = _extractFeatures(image);
          features.add(feature);
          loaded++;
        }
      } catch (e) {
        // Si falla una imagen, continuar con la siguiente
        continue;
      }
    }

    if (features.isNotEmpty) {
      final profile = _averageFeatures(features);
      _profiles[plantId] = PlantProfile(plantId, profile);
      print('  ✓ $plantId: $loaded/${imageNames.length} fotos cargadas');
    } else {
      print('  ✗ $plantId: No se pudieron cargar imágenes');
    }
  }

  /// Extrae características de una imagen
  static Map<String, double> _extractFeatures(img.Image image) {
    int totalPixels = 0;
    int greenPixels = 0;
    int darkGreenPixels = 0;
    int lightGreenPixels = 0;
    int yellowPixels = 0;
    double totalBrightness = 0;
    double totalSaturation = 0;
    double totalHue = 0;
    List<int> edgePixels = [];

    // Muestrear imagen (cada 10 píxeles para velocidad)
    for (int y = 0; y < image.height; y += 10) {
      for (int x = 0; x < image.width; x += 10) {
        final pixel = image.getPixel(x, y);
        final r = pixel.r.toInt();
        final g = pixel.g.toInt();
        final b = pixel.b.toInt();

        totalPixels++;

        final brightness = (r + g + b) / 3;
        totalBrightness += brightness;

        final maxC = max(r, max(g, b)).toDouble();
        final minC = min(r, min(g, b)).toDouble();
        final saturation = maxC == 0 ? 0.0 : (maxC - minC) / maxC;
        totalSaturation += saturation;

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

        if (g > r && g > b && g > 60) {
          if (g > 150 && saturation > 0.3) {
            darkGreenPixels++;
          } else if (g < 120 || saturation < 0.25) {
            lightGreenPixels++;
          } else {
            greenPixels++;
          }
        } else if (r > 180 && g > 180 && b < 120) {
          yellowPixels++;
        }

        if (x > 0 && y > 0) {
          final prevPixel = image.getPixel(x - 10, y - 10);
          final diff = ((r - prevPixel.r).abs() + 
                       (g - prevPixel.g).abs() + 
                       (b - prevPixel.b).abs()) ~/ 3;
          if (diff > 30) {
            edgePixels.add(diff);
          }
        }
      }
    }

    return {
      'brightness': totalBrightness / totalPixels,
      'saturation': totalSaturation / totalPixels,
      'hue': totalHue / totalPixels,
      'greenRatio': (greenPixels + darkGreenPixels + lightGreenPixels) / totalPixels,
      'darkGreenRatio': darkGreenPixels / totalPixels,
      'lightGreenRatio': lightGreenPixels / totalPixels,
      'yellowRatio': yellowPixels / totalPixels,
      'texture': edgePixels.isEmpty ? 0.0 : edgePixels.reduce((a, b) => a + b) / edgePixels.length,
    };
  }

  /// Calcula el promedio de características
  static Map<String, double> _averageFeatures(List<Map<String, double>> features) {
    final avg = <String, double>{};
    final keys = features.first.keys;

    for (final key in keys) {
      double sum = 0;
      for (final feature in features) {
        sum += feature[key]!;
      }
      avg[key] = sum / features.length;
    }

    return avg;
  }

  /// Clasifica una imagen comparándola con los perfiles entrenados
  static String classify(Map<String, double> features) {
    if (!_isTrained || _profiles.isEmpty) {
      return 'unknown';
    }

    // Calcular distancias para cada planta
    final distances = <String, double>{};
    _profiles.forEach((plantId, profile) {
      distances[plantId] = _calculateDistance(features, profile.features);
    });

    // Encontrar la mejor coincidencia
    String bestMatch = 'unknown';
    double minDistance = double.infinity;
    
    distances.forEach((plantId, distance) {
      if (distance < minDistance) {
        minDistance = distance;
        bestMatch = plantId;
      }
    });

    // Calcular confianza (0-100)
    // Si la distancia es muy alta, la confianza es baja
    final confidence = max(0.0, 100.0 - (minDistance * 10));
    
    print('🔍 === CLASIFICACIÓN ===');
    print('🏆 Mejor coincidencia: $bestMatch');
    print('📊 Distancias:');
    distances.forEach((plant, dist) {
      final conf = max(0.0, 100.0 - (dist * 10));
      print('   $plant: ${dist.toStringAsFixed(2)} (confianza: ${conf.toStringAsFixed(1)}%)');
    });
    print('✅ Confianza final: ${confidence.toStringAsFixed(1)}%');
    print('========================\n');

    // UMBRAL DE CONFIANZA: Si la confianza es muy baja, usar clasificador manual
    if (confidence < 60) {
      print('⚠️ Confianza baja, usando clasificador manual de respaldo');
      return 'unknown'; // Esto hará que use el clasificador manual en api_service
    }

    return bestMatch;
  }

  /// Calcula la distancia euclidiana ponderada entre características
  static double _calculateDistance(Map<String, double> f1, Map<String, double> f2) {
    double sum = 0;
    
    // Pesos optimizados para cada característica
    final weights = {
      'texture': 5.0,          // CRÍTICO: diferencia hojas carnosas vs finas
      'saturation': 4.0,       // CRÍTICO: diferencia plantas vibrantes
      'darkGreenRatio': 3.5,   // MUY IMPORTANTE: verde oscuro vs claro
      'hue': 3.0,              // IMPORTANTE: tono del verde
      'lightGreenRatio': 2.5,  // IMPORTANTE: hojas débiles/claras
      'greenRatio': 2.0,       // Proporción general de verde
      'brightness': 1.5,       // Menos crítico
      'yellowRatio': 1.5,      // Indica problemas, no tipo de planta
    };

    f1.forEach((key, value) {
      if (f2.containsKey(key)) {
        final weight = weights[key] ?? 1.0;
        final diff = value - f2[key]!;
        sum += weight * diff * diff;
      }
    });

    return sqrt(sum);
  }

  static bool get isTrained => _isTrained;
}

/// Perfil de una planta entrenada
class PlantProfile {
  final String plantId;
  final Map<String, double> features;

  PlantProfile(this.plantId, this.features);
}
