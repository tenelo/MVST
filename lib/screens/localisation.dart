import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_direct_caller_plugin/flutter_direct_caller_plugin.dart';
import 'package:mvst/screens/design_nuit.dart';
import 'package:mvst/services/api_client.dart';

class LocalisationsDesGars extends StatefulWidget {
  const LocalisationsDesGars({super.key});

  @override
  State<LocalisationsDesGars> createState() => _LocalisationsDesGarsState();
}

class _LocalisationsDesGarsState extends State<LocalisationsDesGars> {
  late final Future<List<Map<String, dynamic>>> _infosGaresFuture =
      infosGares();

  Future<List<Map<String, dynamic>>> infosGares() async {
    try {
      final response = await ApiClient.instance.get(
        'tarifsAxes_et_infos_gare.php?type=gares',
        timeout: const Duration(seconds: 10),
      );
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['success']) {
          return List<Map<String, dynamic>>.from(
            data['tarifs'].map(
              (item) => {
                'ville': item['ville'],
                'description': item['description'],
                'telephone': item['telephone'],
              },
            ),
          );
        }
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _infosGaresFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return Center(child: CircularProgressIndicator(color: Nuit.jaune));
          }
          if (snapshot.hasError ||
              snapshot.data == null ||
              snapshot.data!.isEmpty) {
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
                  Text('Aucune donnée disponible', style: Nuit.corps(15)),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: EdgeInsets.fromLTRB(16, 8, 16, Nuit.margeBas(context)),
            itemCount: snapshot.data!.length,
            itemBuilder: (context, index) {
              final info = snapshot.data![index];
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _carteGare(
                  context,
                  info['ville'],
                  info['description'],
                  info['telephone'],
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _carteGare(
    BuildContext context,
    String ville,
    String description,
    String telephone,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Nuit.carte,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Nuit.bordure),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: Nuit.sombre
                      ? Nuit.bleuMvst.withValues(alpha: 0.25)
                      : Nuit.bleuMvst,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Nuit.bleuClair.withValues(
                      alpha: Nuit.sombre ? 0.40 : 1,
                    ),
                  ),
                ),
                child: Icon(
                  Icons.location_on_outlined,
                  color: Nuit.sombre ? Nuit.bleuClair : Colors.white,
                  size: 19,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('GARE', style: Nuit.mono(10, Nuit.etiquette)),
                    const SizedBox(height: 2),
                    Text(
                      ville,
                      overflow: TextOverflow.ellipsis,
                      style: Nuit.titre(17),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            description,
            maxLines: 4,
            style: Nuit.corps(
              13,
              poids: FontWeight.w400,
              couleur: Nuit.texteDoux,
            ).copyWith(height: 1.5),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () async {
                FlutterDirectCallerPlugin.callNumber(telephone);
              },
              icon: Icon(
                Icons.phone_outlined,
                color: Nuit.sombre ? Nuit.jaune : Nuit.surJaune,
                size: 17,
              ),
              label: Text(
                'Appeler la gare',
                style: Nuit.corps(
                  14,
                  couleur: Nuit.sombre ? Nuit.jauneTexte : Nuit.surJaune,
                ),
              ),
              style: OutlinedButton.styleFrom(
                backgroundColor: Nuit.sombre
                    ? Nuit.jaune.withValues(alpha: 0.10)
                    : Nuit.jaune,
                side: BorderSide(
                  color: Nuit.jaune.withValues(alpha: Nuit.sombre ? 0.45 : 1),
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
