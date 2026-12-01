import 'dart:async';

import 'package:material_ui/material_ui.dart';

/// Compte à rebours unique du parcours de réservation :
/// choix des places -> Tickets -> récapitulatif (Reservation).
///
/// Il est calé sur une heure de fin (et non sur un compteur décrémenté) :
/// le temps reste juste même si l'app passe en arrière-plan et que le
/// Timer est suspendu ; au retour, la prochaine actualisation recalcule
/// le temps restant et déclenche l'expiration si l'heure est dépassée.
///
/// L'écran de choix des places (propriétaire) le démarre et fournit le
/// gestionnaire d'expiration, car c'est lui qui détient le socket et les
/// places sélectionnées.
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

  /// true si le temps est écoulé (même si l'expiration n'a pas encore été
  /// traitée par le ticker).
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

  /// Arrête sans déclencher l'expiration. Si [proprietaire] est fourni,
  /// n'arrête que si c'est bien lui qui a démarré le compte à rebours.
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

/// Affiche le temps restant (« 42 s »), en rouge à partir de 10 s.
/// N'affiche rien s'il n'y a pas de compte à rebours en cours.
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
  showDialog(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Temps écoulé'),
      content: const Text(
        'Vos places ont été libérées, veuillez recommencer votre sélection.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(),
          child: const Text('OK'),
        ),
      ],
    ),
  );
}
