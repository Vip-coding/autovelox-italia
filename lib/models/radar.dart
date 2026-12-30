import 'package:latlong2/latlong.dart';

enum RadarType {
  fissoAttivo,   // Omologato e realmente sanzionatorio
  tutor,         // Controllo velocità media
  boxDissuasore, // Velo OK / Speed Check spesso vuoto (solo con pattuglia)
}

class Radar {
  final String id;
  final String nome;
  final LatLng posizione;
  final int limiteKmh;
  final RadarType tipo;
  final int trustScore; // 0-100 affidabilità reale multa

  const Radar({
    required this.id,
    required this.nome,
    required this.posizione,
    required this.limiteKmh,
    required this.tipo,
    required this.trustScore,
  });

  bool get isReale => tipo != RadarType.boxDissuasore && trustScore >= 60;
}

// Dati di esempio (sostituibili con API / database reale)
const List<Radar> sampleRadars = [
  Radar(
    id: '1',
    nome: 'SS12 - Postazione Fissa Omologata',
    posizione: LatLng(46.0664, 11.1257),
    limiteKmh: 70,
    tipo: RadarType.fissoAttivo,
    trustScore: 95,
  ),
  Radar(
    id: '2',
    nome: 'Box Arancione Velo OK (Spesso vuoto)',
    posizione: LatLng(46.0710, 11.1190),
    limiteKmh: 50,
    tipo: RadarType.boxDissuasore,
    trustScore: 15,
  ),
  Radar(
    id: '3',
    nome: 'Tratta A22 - Tutor',
    posizione: LatLng(46.0550, 11.1150),
    limiteKmh: 110,
    tipo: RadarType.tutor,
    trustScore: 98,
  ),
];
