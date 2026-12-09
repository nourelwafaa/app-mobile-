import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import '../../core/theme.dart';
import '../../models/professionnel.dart';
import '../../providers/auth_provider.dart';
import '../../services/recherche_service.dart';
import '../../widgets/common.dart';
import 'chat_screen.dart';

/// Trouver un professionnel : médecins inscrits + établissements (pharmacies,
/// cliniques, laboratoires) venant du backend (GET /api/patients/me/recherche).
/// Carte : flutter_map + OpenStreetMap (gratuit, sans clé).
class TrouverProScreen extends StatefulWidget {
  const TrouverProScreen({super.key});

  @override
  State<TrouverProScreen> createState() => _TrouverProScreenState();
}

class _TrouverProScreenState extends State<TrouverProScreen> {
  int _tab = 0;
  final _champ = TextEditingController();
  Timer? _attente; // petite pause pendant la frappe avant de chercher
  late final RechercheService _service;

  List<ResultatRecherche> _resultats = [];
  bool _chargement = true;
  bool _erreur = false;
  int _requete = 0; // ignore les réponses d'une ancienne recherche

  @override
  void initState() {
    super.initState();
    _service = RechercheService(context.read<AuthProvider>().api);
    _charger();
  }

  @override
  void dispose() {
    _attente?.cancel();
    _champ.dispose();
    super.dispose();
  }

  Future<void> _charger() async {
    final numero = ++_requete;
    setState(() {
      _chargement = true;
      _erreur = false;
    });
    try {
      final liste =
          await _service.rechercher(RechercheService.types[_tab], _champ.text);
      if (!mounted || numero != _requete) return;
      setState(() {
        _resultats = liste;
        _chargement = false;
      });
    } catch (_) {
      if (!mounted || numero != _requete) return;
      setState(() {
        _chargement = false;
        _erreur = true;
      });
    }
  }

  void _surFrappe(String _) {
    _attente?.cancel();
    _attente = Timer(const Duration(milliseconds: 400), _charger);
  }

  void _ouvrir(ResultatRecherche r) {
    if (r.estMedecin) {
      // Messagerie seulement avec un médecin qui me suit (sinon écriture désactivée)
      Navigator.push(
          context,
          MaterialPageRoute(
              builder: (_) => ChatScreen(
                  medecinId: r.suitPatient ? r.id : null,
                  doctorName: r.titre,
                  speciality: r.specialite ?? '')));
      return;
    }
    showModalBottomSheet(
      context: context,
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(r.nom,
                  style: const TextStyle(
                      fontSize: 15, fontWeight: FontWeight.w700)),
              const SizedBox(height: 12),
              if (r.adresse != null || r.ville != null)
                _ligne(Icons.location_on_outlined,
                    [r.adresse, r.ville].whereType<String>().join(', ')),
              if (r.telephone != null) _ligne(Icons.phone_outlined, r.telephone!),
              if (r.horaires != null) _ligne(Icons.schedule, r.horaires!),
            ],
          ),
        ),
      ),
    );
  }

  Widget _ligne(IconData icone, String texte) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Row(children: [
          Icon(icone, size: 18, color: AppColors.primary),
          const SizedBox(width: 10),
          Expanded(child: Text(texte, style: const TextStyle(fontSize: 13))),
        ]),
      );

  // Ligne grise sous le nom : spécialité (médecin) ou adresse (établissement)
  String _sousTitre(ResultatRecherche r) {
    if (r.estMedecin) {
      return [r.specialite, r.etablissement].whereType<String>().join(' · ');
    }
    return r.adresse ?? '';
  }

  Widget _avatar(ResultatRecherche r) {
    if (r.estMedecin) {
      final mots = r.nom.trim().split(' ');
      final initiale = mots.last.isNotEmpty ? mots.last[0] : '?';
      return CircleAvatar(
        backgroundColor: AppColors.primary,
        child: Text(initiale, style: const TextStyle(color: Colors.white)),
      );
    }
    final icone = switch (r.type) {
      'pharmacie' => Icons.local_pharmacy_outlined,
      'clinique' => Icons.local_hospital_outlined,
      _ => Icons.science_outlined,
    };
    return CircleAvatar(
      backgroundColor: AppColors.primary,
      child: Icon(icone, color: Colors.white, size: 20),
    );
  }

  // Carte OpenStreetMap (gratuite, sans clé) : une épingle par résultat qui a
  // des coordonnées GPS. Toucher une épingle ouvre le résultat.
  Widget _carte() {
    final places = _resultats.where((r) => r.aPosition).toList();
    final points =
        places.map((r) => LatLng(r.latitude!, r.longitude!)).toList();
    return FlutterMap(
      // Nouvelle clé quand les résultats changent : la carte se recadre dessus
      key: ValueKey(places.map((r) => '${r.type}${r.id}').join(',')),
      options: MapOptions(
        initialCenter: const LatLng(36.0, 3.0), // nord de l'Algérie
        initialZoom: 5,
        initialCameraFit: points.isEmpty
            ? null
            : CameraFit.coordinates(
                coordinates: points,
                padding: const EdgeInsets.all(30),
                maxZoom: 15,
              ),
        interactionOptions: const InteractionOptions(
          flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
        ),
      ),
      children: [
        TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          userAgentPackageName: 'com.creativelupus.lupus_plus',
        ),
        MarkerLayer(markers: [
          for (final r in places)
            Marker(
              point: LatLng(r.latitude!, r.longitude!),
              width: 30,
              height: 30,
              alignment: Alignment.topCenter,
              child: GestureDetector(
                onTap: () => _ouvrir(r),
                child: const Icon(Icons.location_on,
                    color: AppColors.primary, size: 30),
              ),
            ),
        ]),
        SimpleAttributionLayer(
          builder: (_) => const Text('© OpenStreetMap',
              style: TextStyle(fontSize: 9)),
        ),
      ],
    );
  }

  Widget _message(String texte) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 24),
        child: Center(
          child: Text(texte,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12, color: AppColors.muted)),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Trouver un professionnel')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            TextField(
              controller: _champ,
              onChanged: _surFrappe,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => _charger(),
              decoration: const InputDecoration(
                hintText: 'Médecin, pharmacie, ville…',
                prefixIcon: Icon(Icons.search, size: 18),
              ),
            ),
            const SizedBox(height: 12),
            PillTabs(
              labels: const ['Médecins', 'Pharmacies', 'Cliniques', 'Labos'],
              selected: _tab,
              onChanged: (i) {
                setState(() => _tab = i);
                _charger();
              },
            ),
            const SizedBox(height: 12),
            Container(
              height: 160,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: AppColors.soft,
                borderRadius: BorderRadius.circular(14),
              ),
              child: _carte(),
            ),
            const SizedBox(height: 12),
            if (_chargement)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_erreur)
              Column(children: [
                _message('Impossible de charger les résultats.'),
                TextButton(onPressed: _charger, child: const Text('Réessayer')),
              ])
            else if (_resultats.isEmpty)
              _message('Aucun résultat')
            else
              for (final r in _resultats)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: SectionCard(
                    onTap: () => _ouvrir(r),
                    child: Row(children: [
                      _avatar(r),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(r.titre,
                                style: const TextStyle(
                                    fontSize: 13, fontWeight: FontWeight.w700)),
                            if (_sousTitre(r).isNotEmpty)
                              Text(_sousTitre(r),
                                  style: const TextStyle(
                                      fontSize: 11, color: AppColors.muted)),
                          ],
                        ),
                      ),
                      if (r.ville != null)
                        Text(r.ville!,
                            style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.primary,
                                fontWeight: FontWeight.w700)),
                    ]),
                  ),
                ),
          ],
        ),
      ),
    );
  }
}
