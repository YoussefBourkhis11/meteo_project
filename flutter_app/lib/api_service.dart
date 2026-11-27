import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'models.dart';

class ApiService {
  // Web / iOS / bureau : localhost | Émulateur Android : 10.0.2.2
  // Téléphone réel : remplacez par l'IP de votre PC (ex: 'http://192.168.1.10:3000')
  static String get base {
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:3001';
    }
    return 'http://localhost:3001';
  }
  static const String ns = 'http://meteo.example.com/conversion';
  static const _json = {'Content-Type': 'application/json'};

  /* ---------- REST ---------- */
  static Future<Meteo> getMeteo(String ville) async {
    final r = await http.get(Uri.parse('$base/meteo/${Uri.encodeComponent(ville)}'));
    if (r.statusCode == 200) return Meteo.fromJson(jsonDecode(utf8.decode(r.bodyBytes)));
    throw Exception(_erreur(r));
  }

  static Future<List<Favori>> getFavoris() async {
    final r = await http.get(Uri.parse('$base/favoris'));
    if (r.statusCode != 200) throw Exception(_erreur(r));
    return (jsonDecode(r.body) as List).map((e) => Favori.fromJson(e)).toList();
  }

  static Future<void> addFavori(String ville) async {
    final r = await http.post(Uri.parse('$base/favoris'),
        headers: _json, body: jsonEncode({'ville': ville}));
    if (r.statusCode != 201) throw Exception(_erreur(r));
  }

  static Future<void> updateFavori(int id, String ville) async {
    final r = await http.put(Uri.parse('$base/favoris/$id'),
        headers: _json, body: jsonEncode({'ville': ville}));
    if (r.statusCode != 200) throw Exception(_erreur(r));
  }

  static Future<void> deleteFavori(int id) async {
    final r = await http.delete(Uri.parse('$base/favoris/$id'));
    if (r.statusCode != 204) throw Exception(_erreur(r));
  }

  static String _erreur(http.Response r) {
    try {
      return jsonDecode(r.body)['erreur'] ?? 'Erreur ${r.statusCode}';
    } catch (_) {
      return 'Erreur ${r.statusCode}';
    }
  }

  /* ---------- SOAP ---------- */
  static Future<String> _soap(String op, String params) async {
    final envelope = '''<?xml version="1.0" encoding="UTF-8"?>
<soap:Envelope xmlns:soap="http://schemas.xmlsoap.org/soap/envelope/" xmlns:m="$ns">
  <soap:Body><m:$op>$params</m:$op></soap:Body>
</soap:Envelope>''';
    final r = await http.post(Uri.parse('$base/soap'),
        headers: {
          'Content-Type': 'text/xml; charset=utf-8',
          'SOAPAction': '$ns/$op',
        },
        body: envelope);
    if (r.statusCode != 200) throw Exception('Erreur SOAP ${r.statusCode}');
    return utf8.decode(r.bodyBytes);
  }

  static String _extract(String xml, String tag) {
    final m = RegExp('<(?:\\w+:)?$tag[^>]*>(.*?)</(?:\\w+:)?$tag>', dotAll: true).firstMatch(xml);
    return m?.group(1)?.trim() ?? '';
  }

  static Future<double> celsiusEnFahrenheit(double t) async {
    final xml = await _soap('celsiusEnFahrenheit', '<m:temperature>$t</m:temperature>');
    return double.parse(_extract(xml, 'resultat'));
  }

  static Future<String> indiceConfort(double t, int h, double v) async {
    final xml = await _soap('indiceConfort',
        '<m:temperature>$t</m:temperature><m:humidite>$h</m:humidite><m:vent>$v</m:vent>');
    return _extract(xml, 'message');
  }
}
