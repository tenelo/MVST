import 'package:flutter/material.dart';
import 'package:mvst/screens/design_nuit.dart';
import 'package:mvst/screens/infosPrix.dart';
import 'package:mvst/screens/localisation.dart';

class Informations extends StatefulWidget {
  const Informations({super.key});

  @override
  State<Informations> createState() => _InformationsState();
}

class _InformationsState extends State<Informations> {
  int _selectedIndex = 0;

  final List<Widget> _pages = [LocalisationsDesGars(), InformationPrix()];

  static const _onglets = [
    (Icons.location_on_outlined, 'Nos Gares'),
    (Icons.payments_outlined, 'Nos Tarifs'),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 6),
            child: Container(
              height: 48,
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: Nuit.carte,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: Nuit.bordure),
              ),
              child: Row(
                children: List.generate(_onglets.length, (i) {
                  final actif = i == _selectedIndex;
                  final couleur = actif
                      ? (Nuit.sombre ? Nuit.jaune : Nuit.surJaune)
                      : Nuit.etiquette;
                  return Expanded(
                    child: Semantics(
                      button: true,
                      selected: actif,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(999),
                        onTap: () => setState(() => _selectedIndex = i),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          decoration: BoxDecoration(
                            color: actif
                                ? (Nuit.sombre
                                      ? Nuit.jaune.withValues(alpha: 0.14)
                                      : Nuit.jaune)
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: actif
                                  ? (Nuit.sombre
                                        ? Nuit.jaune.withValues(alpha: 0.45)
                                        : Nuit.jaune)
                                  : Colors.transparent,
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(_onglets[i].$1, size: 17, color: couleur),
                              const SizedBox(width: 6),
                              Text(
                                _onglets[i].$2,
                                style: Nuit.corps(
                                  13,
                                  poids: actif
                                      ? FontWeight.w600
                                      : FontWeight.w500,
                                  couleur: actif
                                      ? (Nuit.sombre
                                            ? Nuit.jauneTexte
                                            : Nuit.surJaune)
                                      : couleur,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ),
          ),
          Expanded(child: _pages[_selectedIndex]),
        ],
      ),
    );
  }
}
