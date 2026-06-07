class PlantInfo {
  final String id;
  final String nombre;
  final String nombreCientifico;
  final String descripcion;
  final String cuidadoAgua;
  final String cuidadoSol;
  final List<String> enfermedadesComunes;
  final String carpetaAssets;

  const PlantInfo({
    required this.id,
    required this.nombre,
    required this.nombreCientifico,
    required this.descripcion,
    required this.cuidadoAgua,
    required this.cuidadoSol,
    required this.enfermedadesComunes,
    required this.carpetaAssets,
  });
}

class PlantCatalog {
  static const List<PlantInfo> plantas = [
    PlantInfo(
      id: 'savila',
      nombre: 'Sábila',
      nombreCientifico: 'Aloe vera',
      descripcion: 'Planta suculenta medicinal muy resistente.',
      cuidadoAgua: 'Riego escaso, cada 2-3 semanas. Odia el exceso de agua.',
      cuidadoSol: 'Luz brillante indirecta o sol directo moderado.',
      enfermedadesComunes: [
        'Pudrición de raíz por exceso de riego',
        'Cochinilla'
      ],
      carpetaAssets: 'assets/plants/savila/',
    ),
    PlantInfo(
      id: 'bugambilia',
      nombre: 'Bugambilia',
      nombreCientifico: 'Bougainvillea',
      descripcion: 'Arbusto trepador con flores vibrantes.',
      cuidadoAgua: 'Riego moderado, dejar secar entre riegos.',
      cuidadoSol: 'Necesita sol directo mínimo 6 horas al día.',
      enfermedadesComunes: ['Pulgones', 'Mancha foliar', 'Clorosis'],
      carpetaAssets: 'assets/plants/bugambilia/',
    ),
    PlantInfo(
      id: 'hierbabuena',
      nombre: 'Hierbabuena',
      nombreCientifico: 'Mentha spicata',
      descripcion: 'Hierba aromática de rápido crecimiento.',
      cuidadoAgua: 'Riego frecuente, mantener tierra húmeda pero no encharcada.',
      cuidadoSol: 'Sol parcial o sombra ligera. Evitar sol directo intenso.',
      enfermedadesComunes: ['Roya', 'Pulgones', 'Araña roja'],
      carpetaAssets: 'assets/plants/hierbabuena/',
    ),
    PlantInfo(
      id: 'oregano',
      nombre: 'Orégano',
      nombreCientifico: 'Origanum vulgare',
      descripcion: 'Hierba aromática mediterránea muy resistente.',
      cuidadoAgua: 'Riego moderado, dejar secar entre riegos. Tolera sequía.',
      cuidadoSol: 'Pleno sol, mínimo 6 horas diarias.',
      enfermedadesComunes: ['Mildiu', 'Pulgones'],
      carpetaAssets: 'assets/plants/oregano/',
    ),
    PlantInfo(
      id: 'albahaca',
      nombre: 'Albahaca',
      nombreCientifico: 'Ocimum basilicum',
      descripcion: 'Hierba aromática culinaria muy popular.',
      cuidadoAgua: 'Riego regular, mantener tierra húmeda. Regar por la mañana.',
      cuidadoSol: 'Sol directo 6-8 horas. Proteger del sol intenso del mediodía.',
      enfermedadesComunes: ['Mildiu', 'Fusarium', 'Pulgones'],
      carpetaAssets: 'assets/plants/albahaca/',
    ),
  ];

  static PlantInfo? findByNombre(String nombre) {
    final nombreLower = nombre.toLowerCase();
    for (final planta in plantas) {
      if (nombreLower.contains(planta.id) ||
          nombreLower.contains(planta.nombre.toLowerCase())) {
        return planta;
      }
    }
    return null;
  }
}
