import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart' hide Config;
import 'package:mvst/bloc/bloc.dart';
import 'package:mvst/bloc/event.dart';
import 'package:mvst/authentification/connection.dart';
import 'package:mvst/mes_services/auth_service.dart';
import 'package:mvst/profil/profil.dart';
import 'package:mvst/screens/accueil2.dart';
import 'package:mvst/screens/annonces_screen.dart';
import 'package:mvst/screens/conditionsDutilisation.dart';
import 'package:mvst/screens/design_nuit.dart';
import 'package:mvst/screens/infos.dart';
import 'package:mvst/screens/mestickets.dart';
import 'package:mvst/screens/suggestions.dart';
import 'package:mvst/screens/tableauDesTickets.dart';
import 'package:mvst/services/api_client.dart';
import 'package:mvst/services/version_check.dart';
import 'dart:convert';

// ════════════════════════════════════════════════════════════════════════════
class Home extends StatefulWidget {
  const Home({super.key, this.ongletInitial = 0});
  final int ongletInitial;

  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  AppUser? _currentUser;
  String _nomUtilisateur = '';
  String _prenomsUtilisateur = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) VersionCheck.verifier(context);
    });
    _tabController = TabController(
      length: 4,
      vsync: this,
      initialIndex: widget.ongletInitial.clamp(0, 3),
    );
    _tabController.addListener(() {
      if (mounted) setState(() {});
    });
    BlocProvider.of<BlocCompteur>(context).add(EventInitialise());

    // Utilisateur Laravel (AuthService), sinon session Firebase.
    final utilisateurConnecte = AuthService.getUtilisateur();
    if (utilisateurConnecte != null) {
      _currentUser = utilisateurConnecte;
      _chargerNomEtPrenoms(utilisateurConnecte.uid);
    } else {
      FirebaseAuth.instance.authStateChanges().listen((User? user) {
        if (mounted) {
          setState(
            () => _currentUser = user != null
                ? AppUser(uid: user.uid, displayName: user.displayName)
                : null,
          );
          if (user != null) _chargerNomEtPrenoms(user.uid);
        }
      });
    }
  }

  Future<void> _chargerNomEtPrenoms(String uid) async {
    try {
      final res = await ApiClient.instance.post(
        'verifierUtilisateur.php',
        body: {'idUtilisateur': uid},
        timeout: const Duration(seconds: 10),
      );
      if (res.statusCode == 200) {
        final data = json.decode(res.body);
        if (data['success'] == true && mounted) {
          setState(() {
            _nomUtilisateur = data['nom'] ?? '';
            _prenomsUtilisateur = data['prenoms'] ?? '';
          });
        }
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  String _initiales() {
    final n = _nomUtilisateur.isNotEmpty
        ? _nomUtilisateur[0].toUpperCase()
        : '';
    final p = _prenomsUtilisateur.isNotEmpty
        ? _prenomsUtilisateur[0].toUpperCase()
        : '';
    if (n.isNotEmpty && p.isNotEmpty) return '$n$p';
    if (n.isNotEmpty) return n;
    final dn = _currentUser?.displayName?.trim();
    if (dn != null && dn.isNotEmpty) {
      final parts = dn.split(RegExp(r'\s+'));
      if (parts.length >= 2) {
        return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
      }
      return parts[0][0].toUpperCase();
    }
    return 'U';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Nuit.fond,
      extendBody: true,
      drawer: _buildDrawer(context),
      body: Stack(
        fit: StackFit.expand,
        children: [
          const LueurNuit(),
          SafeArea(
            bottom: false,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
                  child: Builder(
                    builder: (ctx) => EnteteNuit(
                      initiales: _currentUser != null ? _initiales() : '',
                      onMenu: () => Scaffold.of(ctx).openDrawer(),
                      onProfil: _ouvrirProfil,
                    ),
                  ),
                ),
                // Trait de séparation sous l'en-tête, jaune des initiales.
                Container(height: 0.5, color: Nuit.jaune),
                Expanded(
                  child: TabBarView(
                    controller: _tabController,
                    children: [
                      const Accueil2(pleinEcran: false),
                      _currentUser != null
                          ? MesTickets(idUtilisateur: _currentUser!.uid)
                          : const Login(),
                      _currentUser != null
                          ? TableauDeTickets(idUtilisateur: _currentUser!.uid)
                          : const Login(),
                      Informations(),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 0, 8, 6),
          child: NavigationNuit(
            actif: _tabController.index,
            onTap: (i) => _tabController.animateTo(i),
          ),
        ),
      ),
    );
  }

  void _ouvrirProfil() {
    if (AuthService.estConnecte()) {
      final u = AuthService.getUtilisateur()!;
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) =>
              Profil(idUtilisateur: u.uid, userProfil: u.displayName ?? ''),
        ),
      );
    } else {
      AuthService.afficherSnackNonConnecte(context);
    }
  }

  // ── Drawer ────────────────────────────────────────────────────────────────
  Widget _buildDrawer(BuildContext context) {
    return Drawer(
      backgroundColor: Nuit.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.horizontal(right: Radius.circular(24)),
      ),
      child: Column(
        children: [
          Expanded(
            child: ListView(
              padding: EdgeInsets.zero,
              children: [
                Container(
                  padding: EdgeInsets.fromLTRB(
                    20,
                    MediaQuery.paddingOf(context).top + 28,
                    20,
                    24,
                  ),
                  // En clair : bandeau bleu MVST franc (pas de dégradé pâle).
                  decoration: BoxDecoration(
                    color: Nuit.sombre ? null : Nuit.bleuMvst,
                    gradient: Nuit.sombre
                        ? RadialGradient(
                            center: Alignment.topRight,
                            radius: 1.3,
                            colors: [
                              Nuit.bleuMvst.withValues(alpha: 0.45),
                              Nuit.surface,
                            ],
                          )
                        : null,
                    border: Border(bottom: BorderSide(color: Nuit.bordure)),
                  ),
                  child: Column(
                    children: [
                      Container(
                        width: 84,
                        height: 84,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Nuit.sombre
                              ? Nuit.jaune.withValues(alpha: 0.10)
                              : Nuit.jaune,
                          border: Border.all(
                            color: Nuit.sombre
                                ? Nuit.jaune.withValues(alpha: 0.55)
                                : Colors.white,
                            width: 1.5,
                          ),
                        ),
                        child: Center(
                          child: Text(
                            'MVST',
                            style: GoogleFonts.sora(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 2,
                              color: Nuit.sombre ? Nuit.jaune : Nuit.surJaune,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'MIEUX VOUS SERVIR TRANSPORT',
                        style: Nuit.mono(
                          9,
                          Nuit.sombre ? Nuit.etiquette : Colors.white,
                          espacement: 1.2,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                _buildDrawerItem(
                  icon: Icons.perm_identity_outlined,
                  label: 'Profil',
                  onTap: () {
                    if (AuthService.estConnecte()) {
                      final u = AuthService.getUtilisateur()!;
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => Profil(
                            idUtilisateur: u.uid,
                            userProfil: u.displayName ?? '',
                          ),
                        ),
                      );
                    } else {
                      Navigator.pop(context);
                      AuthService.afficherSnackNonConnecte(context);
                    }
                  },
                ),
                _buildDrawerItem(
                  icon: Icons.notification_add_outlined,
                  label: 'Notification',
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const AnnoncesScreen()),
                    );
                  },
                ),
                _buildDrawerItem(
                  icon: Icons.receipt_long_outlined,
                  label: 'Termes et Conditions',
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const ConditionsDUtilisation(),
                      ),
                    );
                  },
                ),
                _buildDrawerItem(
                  icon: Icons.lightbulb_outlined,
                  label: 'Suggestions',
                  onTap: () async {
                    if (AuthService.estConnecte()) {
                      final uid = AuthService.getUid()!;
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => Suggestions(idUtilisateur: uid),
                        ),
                      );
                    } else {
                      Navigator.pop(context);
                      AuthService.afficherSnackNonConnecte(context);
                    }
                  },
                ),
                _buildThemeSelector(context),
                Divider(
                  color: Nuit.bordure,
                  thickness: 1,
                  indent: 16,
                  endIndent: 16,
                ),
                _buildDrawerItem(
                  icon: _currentUser != null
                      ? Icons.power_settings_new
                      : Icons.login_rounded,
                  label: _currentUser != null ? 'Déconnexion' : 'Se connecter',
                  onTap: _currentUser != null
                      ? () => _deconnexion(context)
                      : () {
                          Navigator.pop(context);
                          Navigator.pushReplacement(
                            context,
                            MaterialPageRoute(builder: (_) => const Login()),
                          );
                        },
                  isDestructive: _currentUser != null,
                ),
              ],
            ),
          ),
          Divider(color: Nuit.bordure, thickness: 1, indent: 16, endIndent: 16),
          _buildDrawerItem(
            icon: Icons.info_outlined,
            label: 'À propos du développeur',
            onTap: () {},
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  Widget _buildThemeSelector(BuildContext context) {
    const choix = [
      (ModeTheme.clair, 'Clair', Icons.light_mode_outlined),
      (ModeTheme.systeme, 'Système', Icons.brightness_auto_outlined),
      (ModeTheme.sombre, 'Sombre', Icons.dark_mode_outlined),
    ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('THÈME', style: Nuit.mono(9.5, Nuit.etiquette)),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: Nuit.voile(0.05),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Nuit.bordure),
            ),
            child: Row(
              children: [
                for (final (mode, libelle, icone) in choix)
                  Expanded(
                    child: GestureDetector(
                      onTap: () => Nuit.choisir(mode),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        decoration: BoxDecoration(
                          color: Nuit.mode.value == mode
                              ? (Nuit.sombre
                                    ? Nuit.jaune.withValues(alpha: 0.16)
                                    : Nuit.jaune)
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: Nuit.mode.value == mode
                                ? (Nuit.sombre
                                      ? Nuit.jaune.withValues(alpha: 0.55)
                                      : Nuit.jaune)
                                : Colors.transparent,
                          ),
                        ),
                        child: Column(
                          children: [
                            Icon(
                              icone,
                              size: 18,
                              color: Nuit.mode.value == mode
                                  ? (Nuit.sombre ? Nuit.jaune : Nuit.surJaune)
                                  : Nuit.etiquette,
                            ),
                            const SizedBox(height: 3),
                            Text(
                              libelle,
                              style: Nuit.corps(
                                11,
                                poids: Nuit.mode.value == mode
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                couleur: Nuit.mode.value == mode
                                    ? (Nuit.sombre
                                          ? Nuit.jauneTexte
                                          : Nuit.surJaune)
                                    : Nuit.etiquette,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDrawerItem({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    bool isDestructive = false,
  }) {
    final couleurIcone = isDestructive
        ? Colors.redAccent
        : (Nuit.sombre ? Nuit.jaune : Nuit.bleuMvst);
    final couleurTexte = isDestructive ? Colors.redAccent : Nuit.texte;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
      child: ListTile(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        hoverColor: Nuit.voile(0.04),
        leading: Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: couleurIcone.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: couleurIcone, size: 19),
        ),
        title: Text(label, style: Nuit.corps(14.5, couleur: couleurTexte)),
        onTap: onTap,
      ),
    );
  }
}

void _deconnexion(BuildContext context) async {
  await AuthService.deconnexion();
  Navigator.pushAndRemoveUntil(
    context,
    MaterialPageRoute(builder: (_) => const Login()),
    (route) => false,
  );
}
