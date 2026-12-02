// Design bleu & jaune de l'app, en thème clair ou sombre.
import 'dart:math' as math;
import 'dart:ui' show PlatformDispatcher;

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart' hide Config;
import 'package:mvst/services/compte_a_rebours.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum ModeTheme { clair, systeme, sombre }

class Nuit {
  Nuit._();

  static const _cleMode = 'mode_theme';

  /// Thème choisi dans le menu latéral (sombre par défaut).
  static final ValueNotifier<ModeTheme> mode = ValueNotifier(ModeTheme.sombre);

  static bool get sombre => switch (mode.value) {
    ModeTheme.clair => false,
    ModeTheme.sombre => true,
    ModeTheme.systeme =>
      PlatformDispatcher.instance.platformBrightness == Brightness.dark,
  };

  static Future<void> charger() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final nom = prefs.getString(_cleMode);
      mode.value = ModeTheme.values.firstWhere(
        (m) => m.name == nom,
        orElse: () => ModeTheme.sombre,
      );
    } catch (_) {}
  }

  static Future<void> choisir(ModeTheme nouveau) async {
    mode.value = nouveau;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_cleMode, nouveau.name);
    } catch (_) {}
  }

  static Color _c(int enSombre, int enClair) =>
      Color(sombre ? enSombre : enClair);

  static Color get fond => _c(0xFF06101E, 0xFFF3F6FB);
  static Color get bleuMvst => const Color(0xFF1565C0);
  static Color get bleuClair => _c(0xFF5AA9FF, 0xFF1565C0);
  static Color get bleuTexte => _c(0xFF9CC8FF, 0xFF0D47A1);
  static Color get jaune => _c(0xFFFFC72C, 0xFFF5B800);
  static Color get jauneTexte => _c(0xFFFFD966, 0xFF0B1A33);
  static Color get texte => _c(0xFFEEF3FA, 0xFF0B1A33);
  static Color get texteDoux => _c(0xFFC3D0E2, 0xFF44546A);
  static Color get etiquette => _c(0xFFAFC0D6, 0xFF5E6E84);
  static Color get surface => _c(0xFF0C1A2E, 0xFFFFFFFF);

  /// Texte posé sur un bouton jaune.
  static const Color surJaune = Color(0xFF13120A);

  /// Fond des cartes et bordures fines.
  static Color get carte =>
      sombre ? Colors.white.withValues(alpha: 0.05) : Colors.white;
  static Color get bordure => sombre
      ? Colors.white.withValues(alpha: 0.12)
      : const Color(0xFF0B1A33).withValues(alpha: 0.10);

  /// Voile clair sur fond sombre, ou foncé sur fond clair (même intensité perçue).
  static Color voile(double alpha) => sombre
      ? Colors.white.withValues(alpha: alpha)
      : const Color(0xFF0B1A33).withValues(alpha: alpha * 0.7);

  static TextStyle mono(
    double taille,
    Color couleur, {
    double espacement = 1.5,
  }) => GoogleFonts.jetBrainsMono(
    fontSize: taille,
    fontWeight: FontWeight.w500,
    letterSpacing: espacement,
    color: couleur,
  );

  static TextStyle corps(
    double taille, {
    FontWeight poids = FontWeight.w600,
    Color? couleur,
  }) => GoogleFonts.inter(
    fontSize: taille,
    fontWeight: poids,
    color: couleur ?? texte,
  );

  /// Marge basse des listes d'onglet pour ne pas passer sous la barre flottante.
  static double margeBas(BuildContext context) =>
      68 +
      6 +
      20 +
      MediaQueryData.fromView(View.of(context)).viewPadding.bottom;

  /// Barre du haut des écrans du parcours de réservation.
  static PreferredSizeWidget barre({
    required Widget titre,
    List<Widget>? actions,
    double? hauteur,
    Color? couleurIcones,
    Color? couleurFond,
  }) => AppBar(
    backgroundColor: couleurFond ?? fond,
    surfaceTintColor: Colors.transparent,
    elevation: 0,
    scrolledUnderElevation: 0,
    centerTitle: true,
    toolbarHeight: hauteur,
    iconTheme: IconThemeData(color: couleurIcones ?? jaune),
    title: DefaultTextStyle.merge(style: corps(16), child: titre),
    actions: actions,
    bottom: PreferredSize(
      preferredSize: const Size.fromHeight(0.5),
      child: Container(height: 0.5, color: jaune),
    ),
  );

  static TextStyle titre(double taille, {Color? couleur}) => GoogleFonts.sora(
    fontSize: taille,
    height: 1.15,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.4,
    color: couleur ?? texte,
  );

  /// Reconstruit tout l'arbre après un changement de thème.
  static void reconstruireTout(BuildContext context) {
    void marquer(Element e) {
      e.markNeedsBuild();
      e.visitChildren(marquer);
    }

    (context as Element).visitChildren(marquer);
  }
}

/// Lueur bleue en haut à droite, derrière tout le contenu.
class LueurNuit extends StatelessWidget {
  const LueurNuit({super.key});

  @override
  Widget build(BuildContext context) {
    // Pas de lueur en thème clair : elle y fait un effet de flou.
    if (!Nuit.sombre) return const SizedBox.shrink();
    return Positioned(
      top: -190,
      right: -120,
      child: IgnorePointer(
        child: Container(
          width: 520,
          height: 440,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
              colors: [
                Nuit.bleuMvst.withValues(alpha: Nuit.sombre ? 0.60 : 0.22),
                Nuit.bleuMvst.withValues(alpha: Nuit.sombre ? 0.14 : 0.06),
                Nuit.bleuMvst.withValues(alpha: 0.0),
              ],
              stops: const [0.0, 0.6, 1.0],
            ),
          ),
        ),
      ),
    );
  }
}

/// En-tête : menu, MVST, bouton profil (initiales).
class EnteteNuit extends StatelessWidget {
  const EnteteNuit({
    super.key,
    required this.initiales,
    required this.onMenu,
    required this.onProfil,
  });

  final String initiales;
  final VoidCallback onMenu;
  final VoidCallback onProfil;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Semantics(
          button: true,
          label: 'Menu',
          child: Material(
            color: Nuit.sombre ? Nuit.voile(0.05) : Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: BorderSide(color: Nuit.bordure),
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: onMenu,
              child: SizedBox(
                width: 44,
                height: 44,
                child: Icon(
                  Icons.menu_rounded,
                  color: Nuit.sombre ? Nuit.jaune : Nuit.texte,
                  size: 21,
                ),
              ),
            ),
          ),
        ),
        Text(
          'MVST',
          style: GoogleFonts.sora(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            letterSpacing: 3,
            color: Nuit.sombre ? Nuit.jaune : Nuit.texte,
          ),
        ),
        Semantics(
          button: true,
          label: 'Mon profil',
          child: Material(
            color: Nuit.sombre
                ? Nuit.jaune.withValues(alpha: 0.10)
                : Nuit.jaune,
            shape: CircleBorder(
              side: BorderSide(color: Nuit.jaune.withValues(alpha: 0.55)),
            ),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: onProfil,
              child: SizedBox(
                width: 44,
                height: 44,
                child: initiales.isNotEmpty
                    ? Center(
                        child: Text(
                          initiales,
                          style: TextStyle(
                            fontFamily: 'Lobster',
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.0,
                            color: Nuit.sombre ? Nuit.jaune : Nuit.surJaune,
                          ),
                        ),
                      )
                    : Icon(
                        Icons.person_outline_rounded,
                        color: Nuit.sombre ? Nuit.jaune : Nuit.surJaune,
                        size: 21,
                      ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Barre de navigation flottante (0 Accueil, 1 Tickets, 2 Historique, 3 Infos).
class NavigationNuit extends StatelessWidget {
  const NavigationNuit({super.key, required this.actif, required this.onTap});

  final int actif;
  final ValueChanged<int> onTap;

  static const _onglets = [
    (Icons.home_rounded, 'Accueil'),
    (Icons.confirmation_number_outlined, 'Tickets'),
    (Icons.history_rounded, 'Historique'),
    (Icons.info_outline_rounded, 'Infos'),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 68,
      padding: const EdgeInsets.symmetric(horizontal: 6),
      decoration: BoxDecoration(
        color: Nuit.surface.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Nuit.bordure),
      ),
      child: Row(
        children: List.generate(_onglets.length, (i) {
          final estActif = i == actif;
          final couleur = estActif ? Nuit.jaune : Nuit.etiquette;
          return Expanded(
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () => onTap(i),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(_onglets[i].$1, size: 22, color: couleur),
                  const SizedBox(height: 4),
                  Text(
                    _onglets[i].$2,
                    style: Nuit.corps(
                      11,
                      poids: estActif ? FontWeight.w600 : FontWeight.w500,
                      couleur: couleur,
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }
}

/// Traînée de lumière jaune et bleue, reprise du logo.
class TraineeLumierePainter extends CustomPainter {
  const TraineeLumierePainter();

  Path _courbe(Size s, double decalage) {
    final sx = s.width / 390;
    final sy = s.height / 260;
    return Path()
      ..moveTo(-20 * sx, (214 + decalage) * sy)
      ..cubicTo(
        90 * sx,
        (150 + decalage) * sy,
        210 * sx,
        (238 + decalage) * sy,
        410 * sx,
        (120 + decalage) * sy,
      );
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawPath(
      _courbe(size, 12),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6
        ..color = Nuit.jaune.withValues(alpha: 0.18),
    );
    canvas.drawPath(
      _courbe(size, 0),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = Nuit.jaune.withValues(alpha: 0.55),
    );
    canvas.drawPath(
      _courbe(size, math.min(26.0, size.height * 0.1)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = Nuit.bleuClair.withValues(alpha: 0.25),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

/// Titre de barre sur deux lignes : trajet puis heure et classe.
class EnTeteTrajet extends StatelessWidget {
  const EnTeteTrajet({super.key, required this.trajet, required this.detail});

  final String trajet;
  final String detail;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(trajet, style: Nuit.titre(15)),
        ),
        const SizedBox(height: 2),
        Text(
          detail,
          style: Nuit.corps(
            11.5,
            poids: FontWeight.w500,
            couleur: Nuit.texteDoux,
          ),
        ),
      ],
    );
  }
}

/// Temps restant du parcours de réservation, dans une pilule.
class PiluleTemps extends StatelessWidget {
  const PiluleTemps({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int?>(
      valueListenable: CompteARebours.instance.secondesRestantes,
      builder: (context, secondes, _) {
        if (secondes == null) return const SizedBox.shrink();
        final urgent = secondes <= 10;
        return Center(
          child: Container(
            margin: const EdgeInsets.only(right: 12),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: urgent ? Colors.red : Nuit.surface,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: urgent ? Colors.red : Nuit.bordure),
            ),
            child: Text(
              '$secondes s',
              style: Nuit.mono(
                12.5,
                urgent ? Colors.white : Nuit.jaune,
                espacement: 0.5,
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Légende des états de siège (libre, ma place, prise, réservée à la compagnie).
class LegendePlaces extends StatelessWidget {
  const LegendePlaces({
    super.key,
    required this.libre,
    required this.maPlace,
    required this.prise,
    required this.reservee,
  });

  final Color libre;
  final Color maPlace;
  final Color prise;
  final Color reservee;

  Widget _item(Color couleur, String libelle) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 12,
        height: 12,
        decoration: BoxDecoration(
          color: couleur,
          borderRadius: BorderRadius.circular(3),
          border: Border.all(color: Nuit.bordure),
        ),
      ),
      const SizedBox(width: 5),
      Text(
        libelle,
        style: Nuit.corps(11, poids: FontWeight.w500, couleur: Nuit.texteDoux),
      ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
      child: Wrap(
        alignment: WrapAlignment.center,
        spacing: 14,
        runSpacing: 6,
        children: [
          _item(libre, 'Libre'),
          _item(maPlace, 'Ma place'),
          _item(prise, 'Occupée'),
          _item(reservee, 'Réservée'),
        ],
      ),
    );
  }
}

/// Barre du bas : places choisies, total et bouton Valider.
class RecapSelection extends StatelessWidget {
  const RecapSelection({
    super.key,
    required this.places,
    required this.prixUnitaire,
    required this.vip,
    required this.onValider,
  });

  final List<int> places;
  final int prixUnitaire;
  final bool vip;
  final VoidCallback onValider;

  static String _prix(int valeur) => valeur.toString().replaceAllMapped(
    RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
    (m) => '${m[1]} ',
  );

  @override
  Widget build(BuildContext context) {
    final n = places.length;
    final resume = n == 0
        ? 'AUCUNE PLACE'
        : '$n PLACE${n > 1 ? 'S' : ''} · N° ${places.join(', ')}';
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
        child: Row(
          children: [
            Expanded(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  color: Nuit.carte,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Nuit.bordure),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      resume,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Nuit.mono(9, Nuit.etiquette, espacement: 1.2),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${_prix(prixUnitaire * n)} FCFA',
                      style: Nuit.titre(16),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 10),
            SizedBox(
              height: 52,
              child: ElevatedButton(
                onPressed: onValider,
                style: ElevatedButton.styleFrom(
                  backgroundColor: vip ? Nuit.jaune : Nuit.bleuMvst,
                  foregroundColor: vip ? Nuit.surJaune : Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(horizontal: 22),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: Text(
                  'Valider',
                  style: Nuit.corps(
                    15,
                    poids: FontWeight.w700,
                    couleur: vip ? Nuit.surJaune : Colors.white,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
