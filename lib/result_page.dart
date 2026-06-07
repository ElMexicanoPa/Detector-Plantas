import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'api_service.dart';

class ResultPage extends StatelessWidget {
  final PlantResult result;
  final Uint8List imageBytes;

  const ResultPage({super.key, required this.result, required this.imageBytes});

  Color get _healthColor {
    if (result.salud >= 75) return const Color(0xFF2E7D32);
    if (result.salud >= 50) return const Color(0xFFF9A825);
    return const Color(0xFFC62828);
  }

  String get _healthLabel {
    if (result.salud >= 75) return 'Saludable';
    if (result.salud >= 50) return 'Regular';
    return 'Necesita atención';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFF2E7D32)),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Resultado del Análisis',
          style:
              TextStyle(color: Color(0xFF2E7D32), fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Image.memory(imageBytes,
                  height: 200, width: double.infinity, fit: BoxFit.cover),
            ),
            const SizedBox(height: 16),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                children: [
                  Text(
                    result.nombre,
                    style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1B5E20)),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      const Text('Salud:',
                          style: TextStyle(fontSize: 14, color: Colors.grey)),
                      const SizedBox(width: 8),
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: LinearProgressIndicator(
                            value: result.salud / 100,
                            minHeight: 12,
                            backgroundColor: Colors.grey.shade200,
                            valueColor: AlwaysStoppedAnimation(_healthColor),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text('${result.salud}%',
                          style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: _healthColor)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(
                      color: _healthColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(_healthLabel,
                        style: TextStyle(
                            color: _healthColor, fontWeight: FontWeight.w500)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _StatusCard(
                    icon: Icons.water_drop,
                    title: 'Agua',
                    value: result.necesitaAgua ? 'Necesita agua' : 'Hidratada',
                    isAlert: result.necesitaAgua,
                    color: Colors.blue,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _StatusCard(
                    icon: Icons.wb_sunny,
                    title: 'Sol',
                    value:
                        result.necesitaSol ? 'Necesita luz' : 'Bien iluminada',
                    isAlert: result.necesitaSol,
                    color: Colors.orange,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (result.enfermedades.isNotEmpty) ...[
              _SectionCard(
                icon: Icons.warning_rounded,
                title: '⚠️ PROBLEMAS DETECTADOS',
                iconColor: Colors.red.shade700,
                items: result.enfermedades,
                itemColor: Colors.red.shade700,
                backgroundColor: Colors.red.shade50,
              ),
              const SizedBox(height: 12),
            ],
            _SectionCard(
              icon: Icons.local_hospital_rounded,
              title: '💊 RECOMENDACIONES Y TRATAMIENTO',
              iconColor: const Color(0xFF2E7D32),
              items: result.recomendaciones,
              itemColor: const Color(0xFF424242),
              backgroundColor: Colors.green.shade50,
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: OutlinedButton.icon(
                onPressed: () => Navigator.pop(context),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: Color(0xFF2E7D32)),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                ),
                icon: const Icon(Icons.camera_alt, color: Color(0xFF2E7D32)),
                label: const Text('Analizar otra planta',
                    style: TextStyle(color: Color(0xFF2E7D32), fontSize: 15)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;
  final bool isAlert;
  final Color color;

  const _StatusCard(
      {required this.icon,
      required this.title,
      required this.value,
      required this.isAlert,
      required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: isAlert ? Border.all(color: color.withValues(alpha: 0.4)) : null,
      ),
      child: Column(
        children: [
          Icon(icon, color: isAlert ? color : Colors.grey, size: 28),
          const SizedBox(height: 6),
          Text(title, style: const TextStyle(fontSize: 12, color: Colors.grey)),
          const SizedBox(height: 2),
          Text(value,
              style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: isAlert ? color : Colors.green.shade700),
              textAlign: TextAlign.center),
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final Color iconColor;
  final List<String> items;
  final Color itemColor;
  final Color? backgroundColor;

  const _SectionCard({
    required this.icon,
    required this.title,
    required this.iconColor,
    required this.items,
    required this.itemColor,
    this.backgroundColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: backgroundColor ?? Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: backgroundColor != null 
            ? Border.all(color: iconColor.withValues(alpha: 0.3), width: 1.5)
            : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Icon(icon, color: iconColor, size: 22),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  fontSize: 16, 
                  fontWeight: FontWeight.bold,
                  color: iconColor,
                ),
              ),
            ),
          ]),
          const SizedBox(height: 12),
          ...items.map((item) {
            // Detectar si es una línea vacía (separador)
            if (item.trim().isEmpty) {
              return const SizedBox(height: 8);
            }
            
            // Detectar si es un título de sección (comienza con emoji)
            final isHeader = item.startsWith('🍂') || 
                           item.startsWith('🌾') || 
                           item.startsWith('🍄') ||
                           item.startsWith('💧') ||
                           item.startsWith('☀️') ||
                           item.startsWith('🌿') ||
                           item.startsWith('🐛') ||
                           item.startsWith('📋') ||
                           item.startsWith('⚠️') ||
                           item.startsWith('🌟') ||
                           item.startsWith('👍') ||
                           item.startsWith('🚨') ||
                           item.startsWith('✅') ||
                           item.startsWith('⚡') ||
                           item.startsWith('🔧');
            
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (!isHeader && !item.startsWith('   '))
                    Padding(
                      padding: const EdgeInsets.only(top: 4, right: 8),
                      child: Icon(Icons.circle, size: 6, color: itemColor.withValues(alpha: 0.7)),
                    ),
                  Expanded(
                    child: Text(
                      item,
                      style: TextStyle(
                        fontSize: isHeader ? 14 : 13,
                        height: 1.5,
                        fontWeight: isHeader ? FontWeight.bold : FontWeight.normal,
                        color: isHeader ? itemColor : Colors.black87,
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}
