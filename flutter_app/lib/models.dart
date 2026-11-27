class Prevision {
  final String date, description, icone;
  final double temperature;
  Prevision(this.date, this.temperature, this.description, this.icone);

  factory Prevision.fromJson(Map<String, dynamic> j) => Prevision(
        j['date'], (j['temperature'] as num).toDouble(), j['description'], j['icone']);
}

class Meteo {
  final String ville, pays, description, icone;
  final double temperature, vent;
  final int humidite, pression;
  final List<Prevision> previsions;

  Meteo({
    required this.ville, required this.pays, required this.description,
    required this.icone, required this.temperature, required this.vent,
    required this.humidite, required this.pression, required this.previsions,
  });

  factory Meteo.fromJson(Map<String, dynamic> j) => Meteo(
        ville: j['ville'],
        pays: j['pays'],
        description: j['description'],
        icone: j['icone'],
        temperature: (j['temperature'] as num).toDouble(),
        vent: (j['vent'] as num).toDouble(),
        humidite: (j['humidite'] as num).toInt(),
        pression: (j['pression'] as num).toInt(),
        previsions: (j['previsions'] as List).map((e) => Prevision.fromJson(e)).toList(),
      );
}

class Favori {
  final int id;
  final String ville;
  Favori(this.id, this.ville);
  factory Favori.fromJson(Map<String, dynamic> j) => Favori(j['id'], j['ville']);
}
