import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mvst/screens/design_nuit.dart';

/// Détail d'une actualité ou offre du carrousel.
class DetailsImages extends StatelessWidget {
  const DetailsImages({
    super.key,
    this.imageUrl,
    required this.titre,
    required this.description,
  });

  final String? imageUrl;
  final String titre;
  final String description;

  bool get _avecImage => imageUrl != null && imageUrl!.isNotEmpty;

  void _ouvrirPleinEcran(BuildContext context) {
    Navigator.push(
      context,
      PageRouteBuilder(
        opaque: false,
        barrierColor: Colors.black,
        pageBuilder: (_, _, _) => _ImagePleinEcran(url: imageUrl!),
        transitionsBuilder: (_, animation, _, child) =>
            FadeTransition(opacity: animation, child: child),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final double largeur = MediaQuery.of(context).size.width;
    final double basSysteme = MediaQuery.of(context).padding.bottom;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: Nuit.sombre
          ? SystemUiOverlayStyle.light
          : SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: Nuit.fond,
        body: Stack(
          children: [
            const LueurNuit(),
            SafeArea(
              bottom: false,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _entete(context),
                  Container(height: 0.5, color: Nuit.jaune),
                  Expanded(
                    child: ListView(
                      padding: EdgeInsets.fromLTRB(20, 20, 20, basSysteme + 32),
                      children: [
                        if (_avecImage)
                          _image(context, largeur)
                        else
                          _bandeauSansImage(),
                        const SizedBox(height: 22),
                        Text(
                          titre,
                          style: Nuit.titre(22, couleur: Nuit.texte).copyWith(
                            height: 1.25,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: Container(
                            width: 36,
                            height: 3,
                            decoration: BoxDecoration(
                              color: Nuit.jaune,
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        ),
                        const SizedBox(height: 18),
                        Container(
                          padding: const EdgeInsets.all(18),
                          decoration: BoxDecoration(
                            color: Nuit.carte,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: Nuit.bordure),
                          ),
                          child: SelectableText(
                            description,
                            style: Nuit.corps(
                              15,
                              poids: FontWeight.w400,
                              couleur: Nuit.texteDoux,
                            ).copyWith(height: 1.6),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _entete(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 16, 10),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.pop(context),
            icon: Icon(Icons.arrow_back_rounded, color: Nuit.bleuClair),
          ),
          const SizedBox(width: 4),
          Container(
            width: 5,
            height: 5,
            decoration: BoxDecoration(
              color: Nuit.jaune,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 8),
          Text('ACTUALITÉS & OFFRES', style: Nuit.mono(11, Nuit.etiquette)),
        ],
      ),
    );
  }

  Widget _image(BuildContext context, double largeur) {
    return GestureDetector(
      onTap: () => _ouvrirPleinEcran(context),
      child: Hero(
        tag: imageUrl!,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: Stack(
            children: [
              CachedNetworkImage(
                imageUrl: imageUrl!,
                width: double.infinity,
                fit: BoxFit.fitWidth,
                placeholder: (_, _) => Container(
                  height: largeur * 0.6,
                  color: Nuit.voile(0.06),
                  alignment: Alignment.center,
                  child: CircularProgressIndicator(
                    color: Nuit.jaune,
                    strokeWidth: 2,
                  ),
                ),
                errorWidget: (_, _, _) => Container(
                  height: largeur * 0.5,
                  color: Nuit.voile(0.06),
                  alignment: Alignment.center,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.broken_image_outlined,
                        color: Nuit.etiquette,
                        size: 40,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Image non disponible',
                        style: Nuit.corps(13, couleur: Nuit.etiquette),
                      ),
                    ],
                  ),
                ),
              ),
              Positioned(
                right: 10,
                bottom: 10,
                child: Container(
                  padding: const EdgeInsets.all(7),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.45),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.zoom_out_map_rounded,
                    color: Colors.white,
                    size: 16,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _bandeauSansImage() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 26),
      decoration: BoxDecoration(
        color: Nuit.sombre ? Nuit.bleuMvst.withValues(alpha: 0.18) : Nuit.bleuMvst,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: Nuit.sombre
              ? Nuit.bleuClair.withValues(alpha: 0.35)
              : Colors.transparent,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              color: Nuit.jaune,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.campaign_rounded,
              color: Nuit.surJaune,
              size: 28,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              'Information MVST',
              style: Nuit.titre(16, couleur: Colors.white),
            ),
          ),
        ],
      ),
    );
  }
}

/// Image en plein écran, zoomable, fermée par la croix ou un tap.
class _ImagePleinEcran extends StatelessWidget {
  const _ImagePleinEcran({required this.url});

  final String url;

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Stack(
          children: [
            Positioned.fill(
              child: InteractiveViewer(
                minScale: 1,
                maxScale: 5,
                child: Center(
                  child: Hero(
                    tag: url,
                    child: CachedNetworkImage(imageUrl: url, fit: BoxFit.contain),
                  ),
                ),
              ),
            ),
            SafeArea(
              child: Align(
                alignment: Alignment.topRight,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: IconButton.filled(
                    style: IconButton.styleFrom(
                      backgroundColor: Colors.white.withValues(alpha: 0.18),
                    ),
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded, color: Colors.white),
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
