import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:mvst/models/models.dart';
import 'package:mvst/screens/design_nuit.dart';
import 'package:mvst/services/api_client.dart';

// Découpe "Ferké Abidjan" en (depart, destination).
(String, String) _parseAxe(String axe) {
  final parts = axe.trim().split(' ');
  if (parts.length < 2) return (axe, axe);
  return (parts[0], parts.sublist(1).join(' '));
}

class InformationPrix extends StatefulWidget {
  const InformationPrix({super.key});

  @override
  State<InformationPrix> createState() => _InformationPrixState();
}

class _InformationPrixState extends State<InformationPrix> {
  late final Future<List<List<InfosTarifs>>> _tarifsFuture = Future.wait([
    _chargerStandard(),
    _chargerVip(),
  ]);

  // Tarifs standard.
  Future<List<InfosTarifs>> _chargerStandard() async {
    try {
      final response = await ApiClient.instance.get(
        'tarifsAxes_et_infos_gare.php?type=tarifs',
        timeout: const Duration(seconds: 10),
      );
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['success'] == true) {
          final Map<String, InfosTarifs> axesUniques = {};
          for (var item in data['tarifs']) {
            final List<String> axeSplit = (item['axe'] as String).split(' ');
            if (axeSplit.length < 2) continue;
            final String depart = axeSplit[0];
            final String destination = axeSplit[1];
            final List<String> tridAxe = [depart, destination]..sort();
            final String axeTrie = tridAxe.join('-');
            if (!axesUniques.containsKey(axeTrie)) {
              axesUniques[axeTrie] = InfosTarifs(
                depart,
                destination,
                item['prix'] as int,
              );
            }
          }
          return axesUniques.values.toList();
        }
      }
      return [];
    } catch (_) {
      return [];
    }
  }

  // Tarifs VIP.
  Future<List<InfosTarifs>> _chargerVip() async {
    try {
      final response = await ApiClient.instance.get(
        'prixTickets.php?type=vip',
        timeout: const Duration(seconds: 10),
      );
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['success'] == true) {
          final Map<String, InfosTarifs> axesUniques = {};
          for (var item in data['prix']) {
            final (depart, destination) = _parseAxe(item['axe'] as String);
            final List<String> tridAxe = [depart, destination]..sort();
            final String axeTrie = tridAxe.join('-');
            if (!axesUniques.containsKey(axeTrie)) {
              axesUniques[axeTrie] = InfosTarifs(
                depart,
                destination,
                item['prix'] as int,
              );
            }
          }
          return axesUniques.values.toList();
        }
      }
      return [];
    } catch (_) {
      return [];
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: FutureBuilder<List<List<InfosTarifs>>>(
        future: _tarifsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return Center(
              child: CircularProgressIndicator(color: Nuit.jaune),
            );
          }

          final standard = snapshot.data?[0] ?? [];
          final vip = snapshot.data?[1] ?? [];

          if (standard.isEmpty && vip.isEmpty) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.wifi_off_outlined,
                    color: Nuit.bleuClair.withValues(alpha: 0.5),
                    size: 48,
                  ),
                  const SizedBox(height: 12),
                  Text('Aucun tarif disponible', style: Nuit.corps(15)),
                ],
              ),
            );
          }

          return ListView(
            padding: EdgeInsets.fromLTRB(
              16,
              8,
              16,
              Nuit.margeBas(context),
            ),
            children: [
              if (standard.isNotEmpty) ...[
                _enteteSection(
                  'TARIFS STANDARD',
                  Icons.directions_bus_outlined,
                  Nuit.bleuClair,
                ),
                const SizedBox(height: 10),
                ...standard.map(
                  (tarif) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _carteTarif(tarif, vip: false),
                  ),
                ),
              ],
              if (vip.isNotEmpty) ...[
                const SizedBox(height: 8),
                _enteteSection(
                  'TARIFS VIP',
                  Icons.workspace_premium_outlined,
                  Nuit.jaune,
                ),
                const SizedBox(height: 10),
                ...vip.map(
                  (tarif) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _carteTarif(tarif, vip: true),
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }

  Widget _enteteSection(String titre, IconData icone, Color couleur) {
    return Row(
      children: [
        Icon(icone, color: couleur, size: 16),
        const SizedBox(width: 8),
        Text(titre, style: Nuit.mono(11, Nuit.etiquette)),
        const SizedBox(width: 10),
        Expanded(child: Container(height: 1, color: Nuit.bordure)),
      ],
    );
  }

  // Carte d'un axe : badge, trajet aller / retour et prix.
  Widget _carteTarif(InfosTarifs tarif, {required bool vip}) {
    final accent = vip ? Nuit.jaune : Nuit.bleuClair;
    final accentTexte = vip ? Nuit.jauneTexte : Nuit.bleuTexte;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Nuit.carte,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: vip ? Nuit.jaune.withValues(alpha: 0.35) : Nuit.bordure,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: vip
                      ? Nuit.jaune.withValues(alpha: 0.16)
                      : Nuit.bleuMvst.withValues(alpha: 0.25),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: accent.withValues(alpha: 0.45)),
                ),
                child: Text(
                  vip ? 'MVST VIP' : 'MVST',
                  style: Nuit.mono(10, accentTexte),
                ),
              ),
              const Spacer(),
              Text(
                '${tarif.prix} FCFA',
                style: Nuit.titre(18, couleur: accentTexte),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Text(
                  tarif.depart,
                  overflow: TextOverflow.ellipsis,
                  style: Nuit.titre(16),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Icon(Icons.sync_alt_rounded, color: accent, size: 18),
              ),
              Expanded(
                child: Text(
                  tarif.destination,
                  textAlign: TextAlign.end,
                  overflow: TextOverflow.ellipsis,
                  style: Nuit.titre(16),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Aller ou retour · même tarif',
            style: Nuit.corps(
              12,
              poids: FontWeight.w400,
              couleur: Nuit.etiquette,
            ),
          ),
        ],
      ),
    );
  }
}
