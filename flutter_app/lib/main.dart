import 'package:flutter/material.dart';
import 'api_service.dart';
import 'models.dart';

void main() => runApp(const MeteoApp());

class MeteoApp extends StatelessWidget {
  const MeteoApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Météo',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(colorSchemeSeed: Colors.blue, useMaterial3: true),
        home: const HomePage(),
      );
}

String iconUrl(String c) => 'https://openweathermap.org/img/wn/$c@2x.png';

void snack(BuildContext ctx, String msg) =>
    ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content: Text(msg.replaceFirst('Exception: ', ''))));

/* ====================== Page principale (2 onglets) ====================== */
class HomePage extends StatelessWidget {
  const HomePage({super.key});
  @override
  Widget build(BuildContext context) => DefaultTabController(
        length: 2,
        child: Scaffold(
          appBar: AppBar(
            title: const Text('Application Météo'),
            bottom: const TabBar(tabs: [
              Tab(icon: Icon(Icons.search), text: 'Recherche'),
              Tab(icon: Icon(Icons.star), text: 'Favoris'),
            ]),
          ),
          body: const TabBarView(children: [SearchTab(), FavorisTab()]),
        ),
      );
}

/* ====================== Onglet Recherche ====================== */
class SearchTab extends StatefulWidget {
  const SearchTab({super.key});
  @override
  State<SearchTab> createState() => _SearchTabState();
}

class _SearchTabState extends State<SearchTab> with AutomaticKeepAliveClientMixin {
  final _ctrl = TextEditingController();
  Future<Meteo>? _future;

  @override
  bool get wantKeepAlive => true;

  void _search() {
    final v = _ctrl.text.trim();
    if (v.isEmpty) return;
    FocusScope.of(context).unfocus();
    setState(() => _future = ApiService.getMeteo(v));
  }

  Future<void> _addFav(String ville) async {
    try {
      await ApiService.addFavori(ville);
      if (mounted) snack(context, '$ville ajoutée aux favoris');
    } catch (e) {
      if (mounted) snack(context, '$e');
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Column(children: [
      Padding(
        padding: const EdgeInsets.all(12),
        child: TextField(
          controller: _ctrl,
          textInputAction: TextInputAction.search,
          onSubmitted: (_) => _search(),
          decoration: InputDecoration(
            hintText: 'Rechercher une ville…',
            border: const OutlineInputBorder(),
            suffixIcon: IconButton(icon: const Icon(Icons.search), onPressed: _search),
          ),
        ),
      ),
      Expanded(
        child: _future == null
            ? const Center(child: Text('Entrez le nom d’une ville'))
            : FutureBuilder<Meteo>(
                future: _future,
                builder: (c, s) {
                  if (s.connectionState != ConnectionState.done) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (s.hasError) {
                    return Center(child: Text('${s.error}'.replaceFirst('Exception: ', '')));
                  }
                  return MeteoView(
                    meteo: s.data!,
                    action: IconButton(
                      icon: const Icon(Icons.star_border),
                      tooltip: 'Ajouter aux favoris',
                      onPressed: () => _addFav(s.data!.ville),
                    ),
                  );
                },
              ),
      ),
    ]);
  }
}

/* ====================== Onglet Favoris (CRUD) ====================== */
class FavorisTab extends StatefulWidget {
  const FavorisTab({super.key});
  @override
  State<FavorisTab> createState() => _FavorisTabState();
}

class _FavorisTabState extends State<FavorisTab> {
  late Future<List<Favori>> _future = ApiService.getFavoris();

  void _reload() => setState(() => _future = ApiService.getFavoris());

  Future<String?> _dialog(String titre, [String initial = '']) {
    final c = TextEditingController(text: initial);
    return showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(titre),
        content: TextField(controller: c, autofocus: true, decoration: const InputDecoration(labelText: 'Ville')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Annuler')),
          FilledButton(onPressed: () => Navigator.pop(context, c.text.trim()), child: const Text('OK')),
        ],
      ),
    );
  }

  Future<void> _run(Future<void> Function() action) async {
    try {
      await action();
      _reload();
    } catch (e) {
      if (mounted) snack(context, '$e');
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        floatingActionButton: FloatingActionButton(
          onPressed: () async {
            final v = await _dialog('Ajouter une ville');
            if (v != null && v.isNotEmpty) _run(() => ApiService.addFavori(v));
          },
          child: const Icon(Icons.add),
        ),
        body: RefreshIndicator(
          onRefresh: () async => _reload(),
          child: FutureBuilder<List<Favori>>(
            future: _future,
            builder: (c, s) {
              if (s.connectionState != ConnectionState.done) {
                return const Center(child: CircularProgressIndicator());
              }
              if (s.hasError) return Center(child: Text('${s.error}'));
              final list = s.data!;
              if (list.isEmpty) return const Center(child: Text('Aucun favori'));
              return ListView.builder(
                itemCount: list.length,
                itemBuilder: (_, i) {
                  final f = list[i];
                  return ListTile(
                    leading: const Icon(Icons.location_city),
                    title: Text(f.ville),
                    onTap: () => Navigator.push(
                        context, MaterialPageRoute(builder: (_) => DetailPage(ville: f.ville))),
                    trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                      IconButton(
                        icon: const Icon(Icons.edit),
                        onPressed: () async {
                          final v = await _dialog('Modifier la ville', f.ville);
                          if (v != null && v.isNotEmpty) _run(() => ApiService.updateFavori(f.id, v));
                        },
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete, color: Colors.red),
                        onPressed: () => _run(() => ApiService.deleteFavori(f.id)),
                      ),
                    ]),
                  );
                },
              );
            },
          ),
        ),
      );
}

/* ====================== Page détail d'un favori ====================== */
class DetailPage extends StatelessWidget {
  final String ville;
  const DetailPage({super.key, required this.ville});
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(ville)),
        body: FutureBuilder<Meteo>(
          future: ApiService.getMeteo(ville),
          builder: (c, s) {
            if (s.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator());
            }
            if (s.hasError) return Center(child: Text('${s.error}'.replaceFirst('Exception: ', '')));
            return MeteoView(meteo: s.data!);
          },
        ),
      );
}

/* ====================== Affichage météo + SOAP ====================== */
class MeteoView extends StatelessWidget {
  final Meteo meteo;
  final Widget? action;
  const MeteoView({super.key, required this.meteo, this.action});

  @override
  Widget build(BuildContext context) {
    final m = meteo;
    return ListView(padding: const EdgeInsets.all(12), children: [
      Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(children: [
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Text('${m.ville}, ${m.pays}', style: Theme.of(context).textTheme.titleLarge),
              if (action != null) action!,
            ]),
            Image.network(iconUrl(m.icone), width: 100, height: 100),
            Text('${m.temperature.round()}°C', style: Theme.of(context).textTheme.displayMedium),
            Text(m.description, style: Theme.of(context).textTheme.titleMedium),
          ]),
        ),
      ),
      Row(children: [
        _info(Icons.water_drop, 'Humidité', '${m.humidite} %'),
        _info(Icons.air, 'Vent', '${m.vent} km/h'),
        _info(Icons.speed, 'Pression', '${m.pression} hPa'),
      ]),
      const SizedBox(height: 8),
      // Données du service SOAP
      FutureBuilder<List<dynamic>>(
        future: Future.wait([
          ApiService.celsiusEnFahrenheit(m.temperature),
          ApiService.indiceConfort(m.temperature, m.humidite, m.vent),
        ]),
        builder: (c, s) {
          if (s.connectionState != ConnectionState.done) return const LinearProgressIndicator();
          if (s.hasError) return Card(child: ListTile(title: Text('SOAP : ${s.error}')));
          final f = (s.data![0] as double).toStringAsFixed(1);
          return Card(
            color: Theme.of(context).colorScheme.secondaryContainer,
            child: ListTile(
              leading: const Icon(Icons.thermostat),
              title: Text('${s.data![1]}'),
              subtitle: Text('Température : $f °F (service SOAP)'),
            ),
          );
        },
      ),
      const Padding(
        padding: EdgeInsets.only(top: 12, bottom: 4),
        child: Text('Prévisions sur 5 jours', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
      ),
      ...m.previsions.map((p) => Card(
            child: ListTile(
              leading: Image.network(iconUrl(p.icone), width: 50),
              title: Text(p.date),
              subtitle: Text(p.description),
              trailing: Text('${p.temperature.round()}°C',
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ),
          )),
    ]);
  }

  Widget _info(IconData i, String label, String value) => Expanded(
        child: Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Column(children: [Icon(i), Text(label), Text(value, style: const TextStyle(fontWeight: FontWeight.bold))]),
          ),
        ),
      );
}
