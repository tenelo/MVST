import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart' hide Config;
import 'package:mvst/authentification/connection.dart';
import 'package:mvst/config/config.dart';
import 'package:mvst/mes_services/auth_service.dart';
import 'package:mvst/mes_services/mesFonctions.dart';
import 'package:mvst/models/models.dart';
import 'package:mvst/screens/carousel.dart';
import 'package:mvst/screens/commande.dart';
import 'package:mvst/screens/design_nuit.dart';
import 'package:mvst/services/api_client.dart';

Color get _bleuMvst => Nuit.bleuMvst;
Color get _bleuClair => Nuit.bleuClair;
Color get _bleuTexte => Nuit.bleuTexte;
Color get _jaune => Nuit.jaune;
Color get _jauneTexte => Nuit.jauneTexte;
Color get _texte => Nuit.texte;
Color get _texteDoux => Nuit.texteDoux;
Color get _etiquette => Nuit.etiquette;
Color get _surfaceBouton => Nuit.surface;

class Accueil extends StatefulWidget {
  const Accueil({super.key});

  @override
  State<Accueil> createState() => _AccueilState();
}

class _AccueilState extends State<Accueil> {
  List<Map<String, String>> _lignesVip = [];
  List<Map<String, String>> _lignesStd = [];
  bool _loadingLignes = true;

  String? _departVip;
  String? _destVip;
  bool _loadingVip = false;

  String? _departStd;
  String? _destStd;
  bool _loadingStd = false;

  // 'vip' | 'std' | null — section en cours de saisie
  String? _sectionActive;
  Key _promoKey = UniqueKey();

  @override
  void initState() {
    super.initState();
    _chargerLignes();
  }

  // Logique

  List<Map<String, String>> _lignes(bool vip) => vip ? _lignesVip : _lignesStd;

  List<String> _departs(bool vip) =>
      _lignes(vip).map((l) => l['depart']!).toSet().toList();

  List<String> _dests(bool vip, String? depart) => depart == null
      ? []
      : _lignes(vip)
            .where((l) => l['depart'] == depart)
            .map((l) => l['destination']!)
            .toList();

  String? _depart(bool vip) => vip ? _departVip : _departStd;
  String? _dest(bool vip) => vip ? _destVip : _destStd;

  Future<void> _chargerLignes() async {
    if (!mounted) return;
    setState(() => _loadingLignes = true);
    try {
      final res = await ApiClient.instance.get(
        'api_lignes.php?type=all',
        timeout: Duration(seconds: 10),
      );
      if (res.statusCode == 200) {
        final data = json.decode(res.body);
        if (data['success'] == true && mounted) {
          final lignes = List<Map<String, dynamic>>.from(data['lignes']);
          Map<String, String> versLigne(Map<String, dynamic> l) => {
            'depart': l['depart'].toString(),
            'destination': l['destination'].toString(),
          };
          setState(() {
            _lignesStd = lignes
                .where((l) => l['type'] == 'standard')
                .map(versLigne)
                .toList();
            _lignesVip = lignes
                .where((l) => l['type'] == 'vip')
                .map(versLigne)
                .toList();
          });
        }
      }
    } catch (_) {}
    if (mounted) setState(() => _loadingLignes = false);
  }

  void _viderSelections() {
    _departVip = null;
    _destVip = null;
    _departStd = null;
    _destStd = null;
    _sectionActive = null;
  }

  Future<void> _rafraichir() async {
    setState(() {
      _promoKey = UniqueKey();
      _viderSelections();
    });
  }

  void _showRestrictedDialog() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: _surfaceBouton,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: Colors.orange),
            SizedBox(width: 8),
            Text('Accès restreint', style: _corps(17, poids: FontWeight.w700)),
          ],
        ),
        content: Text(
          'Votre profil est soumis à une restriction.\nVeuillez contacter l\'administrateur MVST Mobile.',
          style: _corps(14, poids: FontWeight.w400, couleur: _texteDoux),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(
              'OK',
              style: TextStyle(
                color: Colors.orange,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _reserver({
    required String depart,
    required String destination,
    required String type,
    required void Function(bool) setLoading,
  }) async {
    if (!AuthService.estConnecte()) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => Login()),
      );
      return;
    }
    setLoading(true);
    try {
      final uid = AuthService.getUid()!;
      final userRes = await ApiClient.instance.post(
        'verifierUtilisateur.php',
        body: {'idUtilisateur': uid},
        timeout: Duration(seconds: 10),
      );
      if (userRes.statusCode != 200 || !mounted) return;
      final userData = json.decode(userRes.body);
      if (userData['success'] == false) return;
      if ((userData['points'] ?? 0) == 0) {
        if (mounted) _showRestrictedDialog();
        return;
      }

      final prixRes = await ApiClient.instance.post(
        'getPrixDesTickets.php',
        body: {'type': type},
        timeout: Duration(seconds: 10),
      );
      if (prixRes.statusCode != 200 || !mounted) return;
      final prixData = json.decode(prixRes.body);
      if (prixData['success'] != true) return;
      prixDesBillets.clear();
      for (final item in List<Map<String, dynamic>>.from(prixData['heures'])) {
        prixDesBillets[item['axe']] = item['prix'];
      }
      final prix = prixDesBillets['$depart $destination'];
      if (prix == null) throw Exception('Prix non trouvé');
      if (!mounted) return;
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => Commande(
            idUtilisateur: uid,
            nom: userData['nom'] ?? '',
            prenoms: userData['prenoms'] ?? '',
            telephone: userData['telephone'] ?? '',
            prixDuBillet: prix,
            depart: depart,
            destination: destination,
            typeVoyage: type,
            ongletOrigine: 0,
          ),
        ),
      ).then((_) {
        if (mounted) setState(_viderSelections);
      });
    } catch (e) {
      if (mounted) afficherErreur(context, e);
    } finally {
      if (mounted) setLoading(false);
    }
  }

  // ═══════════════════════ Actions de l'interface ═══════════════════════════

  void _snack(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message, style: _corps(13, poids: FontWeight.w500)),
          backgroundColor: _surfaceBouton,
          behavior: SnackBarBehavior.floating,
          duration: Duration(seconds: 2),
        ),
      );
  }

  /// Une seule section est active à la fois.
  void _activer(bool vip) {
    final section = vip ? 'vip' : 'std';
    if (_sectionActive != null && _sectionActive != section) {
      if (vip) {
        _departStd = null;
        _destStd = null;
      } else {
        _departVip = null;
        _destVip = null;
      }
    }
    _sectionActive = section;
  }

  Future<void> _choisirDepart(bool vip) async {
    if (_loadingLignes) return;
    final options = _departs(vip);
    if (options.isEmpty) {
      _snack(vip ? 'Aucune ligne VIP disponible' : 'Aucune ligne disponible');
      return;
    }
    final choix = await _selecteur(
      titre: 'Départ',
      options: options,
      selection: _depart(vip),
      accent: vip ? _jaune : _bleuClair,
    );
    if (choix == null || !mounted) return;
    setState(() {
      _activer(vip);
      if (vip) {
        if (_departVip != choix) _destVip = null;
        _departVip = choix;
      } else {
        if (_departStd != choix) _destStd = null;
        _departStd = choix;
      }
    });
  }

  Future<void> _choisirDestination(bool vip) async {
    if (_loadingLignes) return;
    final depart = _depart(vip);
    if (depart == null) {
      _snack('Choisissez d\'abord le départ');
      return;
    }
    final choix = await _selecteur(
      titre: 'Destination',
      options: _dests(vip, depart),
      selection: _dest(vip),
      accent: vip ? _jaune : _bleuClair,
    );
    if (choix == null || !mounted) return;
    setState(() {
      _activer(vip);
      if (vip) {
        _destVip = choix;
      } else {
        _destStd = choix;
      }
    });
  }

  /// Inverse départ et destination si la ligne retour existe.
  void _inverser(bool vip) {
    final depart = _depart(vip);
    final dest = _dest(vip);
    if (depart == null || dest == null) {
      _snack('Choisissez d\'abord le départ et la destination');
      return;
    }
    if (!_dests(vip, dest).contains(depart)) {
      _snack('Trajet $dest → $depart indisponible');
      return;
    }
    setState(() {
      if (vip) {
        _departVip = dest;
        _destVip = depart;
      } else {
        _departStd = dest;
        _destStd = depart;
      }
    });
  }

  void _lancerReservation(bool vip) {
    final depart = _depart(vip);
    final dest = _dest(vip);
    if (depart == null || dest == null) {
      _snack('Choisissez le départ et la destination');
      return;
    }
    _reserver(
      depart: depart,
      destination: dest,
      type: vip ? 'vip' : 'standard',
      setLoading: (v) => setState(() {
        if (vip) {
          _loadingVip = v;
        } else {
          _loadingStd = v;
        }
      }),
    );
  }

  // ═══════════════════════ Styles ═══════════════════════════════════════════

  TextStyle _mono(double taille, Color couleur, {double espacement = 1.5}) =>
      GoogleFonts.jetBrainsMono(
        fontSize: taille,
        fontWeight: FontWeight.w500,
        letterSpacing: espacement,
        color: couleur,
      );

  TextStyle _corps(
    double taille, {
    FontWeight poids = FontWeight.w600,
    Color? couleur,
  }) => GoogleFonts.inter(
    fontSize: taille,
    fontWeight: poids,
    color: couleur ?? _texte,
  );

  // ═══════════════════════ Construction ═════════════════════════════════════

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Traînée de lumière, reprise du logo.
          const Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: 260,
            child: IgnorePointer(
              child: CustomPaint(painter: _TraineeLumierePainter()),
            ),
          ),
          SafeArea(
            bottom: false,
            child: RefreshIndicator(
              color: _jaune,
              backgroundColor: _surfaceBouton,
              onRefresh: _rafraichir,
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(10, 2, 10, 0),
                    sliver: SliverToBoxAdapter(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Carrousel, masqué s'il n'y a aucune annonce.
                          _banniere(),
                          const SizedBox(height: 14),
                          _accroche(),
                          const SizedBox(height: 14),
                        ],
                      ),
                    ),
                  ),
                  // Cartes centrées dans l'espace restant.
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(
                        10,
                        0,
                        10,
                        Nuit.margeBas(context),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Les cartes s'agrandissent pour occuper l'espace libre.
                          Expanded(child: _carte(vip: true)),
                          const SizedBox(height: 14),
                          Expanded(child: _carte(vip: false)),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _accroche() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: Nuit.sombre
                ? _bleuClair.withValues(alpha: 0.45)
                : _bleuMvst.withValues(alpha: 0.30),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: _bleuClair.withValues(alpha: Nuit.sombre ? 1.0 : 0.65),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  color: _bleuClair,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
              Text('TRANSPORT INTERURBAIN', style: _mono(10, _bleuTexte)),
            ],
          ),
        ),
        const SizedBox(height: 8),
        // Toujours sur une ligne, la police se réduit si besoin.
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            'Où allez-vous aujourd\'hui ?',
            maxLines: 1,
            style: GoogleFonts.sora(
              fontSize: 24,
              height: 1.15,
              fontWeight: FontWeight.w600,
              letterSpacing: -0.4,
              color: _texte,
            ),
          ),
        ),
      ],
    );
  }

  // Actualités et offres, masquées s'il n'y en a aucune.
  Widget _banniere() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: PromoStripWidget(
        key: _promoKey,
        couleurTitre: Nuit.sombre ? Config.colors.jauneBlanc : Nuit.bleuMvst,
      ),
    );
  }

  // ---------- Cartes VIP / ordinaire ----------
  Widget _carte({required bool vip}) {
    final accent = vip ? _jaune : _bleuClair;
    final depart = _depart(vip);
    final destination = _dest(vip);
    final nbLignes = _lignes(vip).length;
    final enChargement = vip ? _loadingVip : _loadingStd;
    final section = vip ? 'vip' : 'std';
    final attenuee = _sectionActive != null && _sectionActive != section;

    return AnimatedOpacity(
      opacity: attenuee ? 0.65 : 1.0,
      duration: const Duration(milliseconds: 250),
      child: Semantics(
        container: true,
        label: vip ? 'VIP, voyages premium' : 'Voyages ordinaires',
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            // En clair, chaque carte prend la teinte de sa classe.
            color: Nuit.sombre
                ? Nuit.carte
                : (vip ? const Color(0xFFFFF6D8) : const Color(0xFFEAF2FD)),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: vip
                  ? _jaune.withValues(alpha: Nuit.sombre ? 0.45 : 0.85)
                  : _bleuClair.withValues(alpha: Nuit.sombre ? 0.30 : 0.40),
            ),
            boxShadow: [
              BoxShadow(
                color: vip
                    ? _jaune.withValues(alpha: Nuit.sombre ? 0.10 : 0.22)
                    : (Nuit.sombre
                          ? Colors.black.withValues(alpha: 0.35)
                          : Nuit.bleuMvst.withValues(alpha: 0.14)),
                blurRadius: 44,
                offset: const Offset(0, 16),
              ),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: vip
                              ? _jaune.withValues(alpha: 0.16)
                              : _bleuMvst.withValues(alpha: 0.25),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: vip
                                ? _jaune.withValues(alpha: 0.45)
                                : _bleuClair.withValues(alpha: 0.40),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              vip
                                  ? Icons.workspace_premium_outlined
                                  : Icons.directions_bus_outlined,
                              size: 15,
                              color: vip ? _jauneTexte : _bleuTexte,
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                vip
                                    ? 'VIP · Voyages premium'
                                    : 'Voyages ordinaires',
                                overflow: TextOverflow.ellipsis,
                                style: _corps(
                                  12.5,
                                  poids: FontWeight.w700,
                                  couleur: vip ? _jauneTexte : _bleuTexte,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  if (!_loadingLignes)
                    Text(
                      '$nbLignes ${nbLignes > 1 ? 'lignes' : 'ligne'}',
                      style: _mono(
                        11,
                        Nuit.sombre ? accent : (vip ? _jauneTexte : _bleuMvst),
                        espacement: 1,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      vip
                          ? 'Voyagez en première classe'
                          : 'Votre voyage, notre priorité',
                      style: _corps(
                        13,
                        poids: FontWeight.w400,
                        couleur: _texteDoux,
                      ),
                    ),
                  ),
                  if (depart != null)
                    IconButton(
                      tooltip: 'Effacer',
                      visualDensity: VisualDensity.compact,
                      onPressed: () => setState(() {
                        if (vip) {
                          _departVip = null;
                          _destVip = null;
                        } else {
                          _departStd = null;
                          _destStd = null;
                        }
                        _sectionActive = null;
                      }),
                      icon: Icon(
                        Icons.refresh_rounded,
                        size: 20,
                        color: accent.withValues(alpha: 0.8),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(
                    child: _champ('DÉPART', depart, () => _choisirDepart(vip)),
                  ),
                  const SizedBox(width: 8),
                  Semantics(
                    button: true,
                    label: 'Inverser départ et destination',
                    child: Material(
                      color: _surfaceBouton,
                      shape: CircleBorder(
                        side: BorderSide(color: accent.withValues(alpha: 0.45)),
                      ),
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: () => _inverser(vip),
                        child: SizedBox(
                          width: 44,
                          height: 44,
                          child: Icon(
                            Icons.swap_horiz_rounded,
                            color: accent,
                            size: 22,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _champ(
                      'DESTINATION',
                      destination,
                      () => _choisirDestination(vip),
                      actif: depart != null,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 48,
                child: ElevatedButton(
                  onPressed: enChargement
                      ? null
                      : () => _lancerReservation(vip),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: vip ? _jaune : _bleuMvst,
                    foregroundColor: vip
                        ? const Color(0xFF13120A)
                        : Colors.white,
                    disabledBackgroundColor: (vip ? _jaune : _bleuMvst)
                        .withValues(alpha: 0.6),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: enChargement
                      ? SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: vip ? const Color(0xFF13120A) : Colors.white,
                          ),
                        )
                      : Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              vip ? 'Réserver VIP' : 'Réserver',
                              style: GoogleFonts.inter(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(width: 8),
                            const Icon(Icons.arrow_forward_rounded, size: 19),
                          ],
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _champ(
    String etiquette,
    String? valeur,
    VoidCallback onTap, {
    bool actif = true,
  }) {
    return Opacity(
      opacity: actif ? 1.0 : 0.55,
      child: Material(
        color: Nuit.voile(0.04),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: Nuit.bordure),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 54),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(etiquette, style: _mono(9, _etiquette)),
                const SizedBox(height: 2),
                // Nom de ville en entier, la police se réduit si besoin.
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    valeur ?? 'Sélectionner',
                    style: _corps(14),
                    maxLines: 1,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ---------- Sélecteur (feuille du bas) ----------
  Future<String?> _selecteur({
    required String titre,
    required List<String> options,
    required String? selection,
    required Color accent,
  }) {
    return showModalBottomSheet<String>(
      context: context,
      backgroundColor: _surfaceBouton,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(ctx).size.height * 0.6,
        ),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 10),
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Nuit.voile(0.25),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                child: Text(titre.toUpperCase(), style: _mono(11, accent)),
              ),
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: options.length,
                  itemBuilder: (_, i) {
                    final option = options[i];
                    final choisi = option == selection;
                    return ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 20,
                      ),
                      leading: Icon(
                        Icons.place_outlined,
                        color: choisi ? accent : _etiquette,
                        size: 20,
                      ),
                      title: Text(
                        option,
                        style: _corps(
                          15,
                          poids: choisi ? FontWeight.w700 : FontWeight.w500,
                          couleur: choisi ? accent : _texte,
                        ),
                      ),
                      trailing: choisi
                          ? Icon(Icons.check_rounded, color: accent)
                          : null,
                      onTap: () => Navigator.pop(ctx, option),
                    );
                  },
                ),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------- Dessin : traînée de lumière jaune et bleue ----------
class _TraineeLumierePainter extends CustomPainter {
  const _TraineeLumierePainter();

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
        ..color = _jaune.withValues(alpha: 0.18),
    );
    canvas.drawPath(
      _courbe(size, 0),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = _jaune.withValues(alpha: 0.55),
    );
    canvas.drawPath(
      _courbe(size, math.min(26.0, size.height * 0.1)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = _bleuClair.withValues(alpha: 0.25),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
