import 'dart:async';

import 'package:flutter/material.dart';
import 'package:mvst/config/config.dart';

/// Compte à rebours de la réservation, calé sur une heure de fin.
class CompteARebours {
  CompteARebours._();
  static final CompteARebours instance = CompteARebours._();

  /// Secondes restantes (null = aucun compte à rebours en cours).
  final ValueNotifier<int?> secondesRestantes = ValueNotifier<int?>(null);

  DateTime? _fin;
  Timer? _ticker;
  Object? _proprietaire;
  VoidCallback? _surExpiration;
  bool _expire = false;

  bool get actif => _fin != null;

  /// true si le temps est écoulé, même avant le traitement de l'expiration.
  bool get estEcoule {
    if (_expire) return true;
    final fin = _fin;
    return fin != null && !DateTime.now().isBefore(fin);
  }

  void demarrer({
    required Duration duree,
    required Object proprietaire,
    required VoidCallback surExpiration,
  }) {
    _ticker?.cancel();
    _fin = DateTime.now().add(duree);
    _proprietaire = proprietaire;
    _surExpiration = surExpiration;
    _expire = false;
    _ticker = Timer.periodic(
      const Duration(milliseconds: 500),
      (_) => _actualiser(),
    );
    _actualiser();
  }

  /// Prolonge si nécessaire pour qu'il reste au moins [minimum].
  void garantirAuMoins(Duration minimum) {
    final fin = _fin;
    if (fin == null || _expire) return;
    final finMinimale = DateTime.now().add(minimum);
    if (fin.isBefore(finMinimale)) {
      _fin = finMinimale;
      _actualiser();
    }
  }

  /// Arrête sans expiration, seulement par [proprietaire] s'il est fourni.
  void arreter({Object? proprietaire}) {
    if (proprietaire != null && !identical(proprietaire, _proprietaire)) {
      return;
    }
    _ticker?.cancel();
    _ticker = null;
    _fin = null;
    _proprietaire = null;
    _surExpiration = null;
    _expire = false;
    secondesRestantes.value = null;
  }

  /// Déclenche l'expiration immédiatement (une seule fois).
  void expirer() {
    if (_fin == null || _expire) return;
    _expire = true;
    final gestionnaire = _surExpiration;
    _ticker?.cancel();
    _ticker = null;
    _fin = null;
    _proprietaire = null;
    _surExpiration = null;
    secondesRestantes.value = 0;
    gestionnaire?.call();
  }

  void _actualiser() {
    final fin = _fin;
    if (fin == null) return;
    final resteMs = fin.difference(DateTime.now()).inMilliseconds;
    if (resteMs <= 0) {
      expirer();
      return;
    }
    secondesRestantes.value = (resteMs / 1000).ceil();
  }
}

/// Affiche le temps restant, en rouge à partir de 10 s.
class TempsRestant extends StatelessWidget {
  const TempsRestant({
    super.key,
    required this.couleur,
    required this.taillePolice,
    this.margeDroite = 8,
  });

  final Color couleur;
  final double taillePolice;
  final double margeDroite;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int?>(
      valueListenable: CompteARebours.instance.secondesRestantes,
      builder: (context, secondes, _) {
        if (secondes == null) return const SizedBox.shrink();
        return Padding(
          padding: EdgeInsets.only(right: margeDroite),
          child: Center(
            child: Text(
              '$secondes s',
              style: TextStyle(
                color: secondes <= 10 ? Colors.red : couleur,
                fontWeight: FontWeight.bold,
                fontSize: taillePolice,
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Dialogue affiché après l'expiration, une fois le parcours refermé.
void afficherDialogueTempsEcoule(BuildContext context) {
  final c = Config.colors;
  showDialog(
    context: context,
    barrierColor: Colors.black54,
    builder: (ctx) => Dialog(
      backgroundColor: c.homeCardBackground,
      insetPadding: const EdgeInsets.symmetric(horizontal: 32),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 28, 24, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: Colors.orange.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.timer_off_outlined,
                color: Colors.orange,
                size: 32,
              ),
            ),
            const SizedBox(height: 18),
            Text(
              'Temps écoulé',
              style: TextStyle(
                color: c.homeTextPrimary,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'Vos places ont été libérées.\nVeuillez recommencer votre sélection.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: c.homeTextPrimary.withValues(alpha: 0.7),
                fontSize: 14,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () => Navigator.of(ctx).pop(),
                style: FilledButton.styleFrom(
                  backgroundColor: c.homeButtonPrimary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: const Text(
                  'Choisir à nouveau',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
