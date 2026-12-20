import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';
import '../theme/app_theme.dart';
import '../widgets/brand_logo.dart';

class AboutLayoutScreen extends StatefulWidget {
  const AboutLayoutScreen({super.key});

  @override
  State<AboutLayoutScreen> createState() => _AboutLayoutScreenState();
}

class _AboutLayoutScreenState extends State<AboutLayoutScreen> {
  final PageController _pageController = PageController();
  int _photoIndex = 0;
  String _selectedPlaceCategory = 'All';

  static const List<_LayoutPhoto> _photos = [
    _LayoutPhoto(
      assetPath: 'assets/images/arkavathi/arkavathi_old_2008.png',
      eraBadge: 'THEN · ~2008',
      title: 'Early BDA Survey & Plot Demarcation',
      caption:
          'Red-earth grid roads and whitewashed concrete corner stones marking freshly surveyed 30×40 and 40×60 residential sites near Jakkur.',
      isHistoric: true,
    ),
    _LayoutPhoto(
      assetPath: 'assets/images/arkavathi/arkavathi_developing_2016.png',
      eraBadge: 'TRANSITION · ~2016',
      title: 'Blacktop Avenues & First Homes',
      caption:
          'Asphalted wide BDA roads, newly planted rain-tree saplings, BESCOM poles, and the first wave of independent family homes rising across Arkavathi Layout.',
      isHistoric: true,
    ),
    _LayoutPhoto(
      assetPath: 'assets/images/arkavathi/arkavathi_now_2026.png',
      eraBadge: 'NOW · 2026',
      title: 'Arkavathi Layout Today',
      caption:
          'Tree-lined paved avenues, contemporary independent homes & duplexes, rooftop solar, LED street lighting, and a peaceful morning-walk neighborhood.',
      isHistoric: false,
    ),
    _LayoutPhoto(
      assetPath: 'assets/images/arkavathi/jakkur_lake_park.png',
      eraBadge: 'NEARBY · 1.2 KM',
      title: 'Jakkur Lake & Morning Walking Trail',
      caption:
          'One of North Bengaluru’s finest rejuvenated lakes just minutes away — a 4.5 km landscaped jogging loop, bird wetland island, and serene sunrise views.',
      isHistoric: false,
    ),
  ];

  static const List<_HistoryMilestone> _milestones = [
    _HistoryMilestone(
      year: '2003–2004',
      title: 'BDA Formation & 16-Village Masterplan',
      detail:
          'Planned by the Bangalore Development Authority (BDA) as a flagship North Bengaluru residential layout spanning 16 villages including Jakkur, Sampigehalli, Rachenahalli, Thanisandra, Amruthahalli, and Venkateshapura — named after the Arkavathi river basin.',
    ),
    _HistoryMilestone(
      year: '2006–2014',
      title: 'Site Allotments & Legal Clearances',
      detail:
          'Following initial plot allotments, the layout underwent landmark re-verification through the Karnataka High Court, Justice Kempanna, and Justice Keshavanarayana committees to finalize clean BDA title boundaries across blocks.',
    ),
    _HistoryMilestone(
      year: '2015–2019',
      title: 'Roads, Power & Early Residents',
      detail:
          'Blocks across the Jakkur–Sampigehalli corridor saw rapid civic groundwork — 30 ft, 40 ft, and 60 ft grid roads, BESCOM power lines, stormwater drains, and the earliest pioneer families constructing homes.',
    ),
    _HistoryMilestone(
      year: '2020–2024',
      title: 'North Bengaluru Growth Corridor',
      detail:
          'Proximity to Manyata Tech Park, Bharatiya City, Jakkur Aerodrome, and the Bellary Road Airport Expressway transformed Arkavathi Layout into one of North Bengaluru’s most sought-after BDA residential addresses.',
    ),
    _HistoryMilestone(
      year: '2025–2026',
      title: 'Arkavathi Layout Today — Modern Civic Living',
      detail:
          'Active BBMP e-Khata transition, BWSSB Cauvery Stage V water pipeline & UGD rollout, upgraded LED streetlights, rejuvenated Jakkur Lake access, and a connected community of Plot Owners & Rental Tenants.',
    ),
  ];

  static const List<_AmenityItem> _amenities = [
    _AmenityItem(
      icon: Icons.add_road_rounded,
      title: 'Wide BDA Grid Roads',
      subtitle: 'Planned 30 ft, 40 ft & 60 ft avenues with storm-water drains & footpaths.',
    ),
    _AmenityItem(
      icon: Icons.water_drop_outlined,
      title: 'Cauvery Stage V & UGD',
      subtitle: 'BWSSB Cauvery water supply lines & underground drainage across Arkavathi Layout.',
    ),
    _AmenityItem(
      icon: Icons.park_outlined,
      title: 'CA Sites & Green Parks',
      subtitle: 'Dedicated Civic Amenity zones, neighborhood parks & lush avenue trees.',
    ),
    _AmenityItem(
      icon: Icons.lightbulb_outline_rounded,
      title: 'BESCOM & LED Lighting',
      subtitle: 'Reliable power grid with energy-efficient BBMP LED streetlamps.',
    ),
    _AmenityItem(
      icon: Icons.wifi_rounded,
      title: 'High-Speed Fiber Ready',
      subtitle: 'ACT Fibernet, Airtel Xstream & JioFiber available across all cross roads.',
    ),
    _AmenityItem(
      icon: Icons.local_hospital_outlined,
      title: 'Daily Needs & Clinics',
      subtitle: 'Supermarkets, pharmacies, clinics & Jakkur post office within 5 mins.',
    ),
  ];

  static const List<String> _placeCategories = [
    'All',
    'IT & Tech',
    'Transit',
    'Nature',
    'Hospitals',
    'Schools',
    'Shopping',
  ];

  static const List<_NearbyPlace> _nearbyPlaces = [
    _NearbyPlace(
      category: 'Nature',
      name: 'Jakkur Lake & Walking Trail',
      distance: '1.2 km · 4 min',
      note: '4.5 km lakeside jogging track, bird sanctuary island & open gym',
      icon: Icons.water_outlined,
    ),
    _NearbyPlace(
      category: 'Nature',
      name: 'Rachenahalli Lake Park',
      distance: '2.5 km · 7 min',
      note: 'Peaceful morning walk park adjacent to Manyata back gate',
      icon: Icons.park_outlined,
    ),
    _NearbyPlace(
      category: 'Nature',
      name: 'Jakkur Aerodrome & GKVK',
      distance: '2.8 – 4.2 km',
      note: 'Historic flying school & 1,300-acre green botanical campus',
      icon: Icons.flight_outlined,
    ),
    _NearbyPlace(
      category: 'IT & Tech',
      name: 'Bharatiya City & IT SEZ',
      distance: '3.2 km · 9 min',
      note: 'Integrated township, offices, central park & dining plaza',
      icon: Icons.business_outlined,
    ),
    _NearbyPlace(
      category: 'IT & Tech',
      name: 'Manyata Tech Park (Nagawara)',
      distance: '4.5 km · 12 min',
      note: 'Major North Bengaluru IT hub via Thanisandra / Rachenahalli Rd',
      icon: Icons.laptop_mac_outlined,
    ),
    _NearbyPlace(
      category: 'IT & Tech',
      name: 'Kirloskar Business Park',
      distance: '6.5 km · 16 min',
      note: 'Hebbal corporate park right off Bellary Road NH-44',
      icon: Icons.apartment_outlined,
    ),
    _NearbyPlace(
      category: 'Transit',
      name: 'Upcoming Airport Metro (Jakkur Cross)',
      distance: '3.8 km · 10 min',
      note: 'Namma Metro Blue Line (KR Puram – Hebbal – KIA Airport)',
      icon: Icons.train_outlined,
    ),
    _NearbyPlace(
      category: 'Transit',
      name: 'Yelahanka Railway Junction',
      distance: '5.0 km · 12 min',
      note: 'Suburban & intercity rail connectivity',
      icon: Icons.directions_railway_outlined,
    ),
    _NearbyPlace(
      category: 'Transit',
      name: 'Hebbal Flyover & Outer Ring Rd',
      distance: '6.5 km · 15 min',
      note: 'Direct gateway to Central Bengaluru, ORR & Tumkur Rd',
      icon: Icons.alt_route_rounded,
    ),
    _NearbyPlace(
      category: 'Transit',
      name: 'Kempegowda Intl. Airport (BLR)',
      distance: '22 km · 28 min',
      note: 'Signal-free drive via Bellary Road (NH-44) Expressway',
      icon: Icons.flight_takeoff_rounded,
    ),
    _NearbyPlace(
      category: 'Hospitals',
      name: 'Regal Hospital, Thanisandra',
      distance: '2.2 km · 6 min',
      note: '24×7 multi-specialty & emergency care near Chocanhalli',
      icon: Icons.local_hospital_outlined,
    ),
    _NearbyPlace(
      category: 'Hospitals',
      name: 'Aster CMI Hospital, Hebbal',
      distance: '6.0 km · 14 min',
      note: 'Quaternary-care super-specialty hospital on NH-44',
      icon: Icons.medical_services_outlined,
    ),
    _NearbyPlace(
      category: 'Hospitals',
      name: 'Manipal Hospital, Hebbal',
      distance: '6.8 km · 16 min',
      note: 'Full-service tertiary hospital & trauma center',
      icon: Icons.health_and_safety_outlined,
    ),
    _NearbyPlace(
      category: 'Schools',
      name: 'Rashtrotthana Vidya Kendra',
      distance: '1.5 km · 5 min',
      note: 'CBSE school located right in the Arkavathi / Thanisandra belt',
      icon: Icons.school_outlined,
    ),
    _NearbyPlace(
      category: 'Schools',
      name: 'Vidyashilp Academy & DPS North',
      distance: '4.5 – 4.8 km',
      note: 'Renowned ICSE / CBSE campuses along Jakkur–Yelahanka corridor',
      icon: Icons.menu_book_outlined,
    ),
    _NearbyPlace(
      category: 'Schools',
      name: 'Canadian International & Reva Univ.',
      distance: '5.5 – 7.5 km',
      note: 'IB international schooling & university campuses nearby',
      icon: Icons.account_balance_outlined,
    ),
    _NearbyPlace(
      category: 'Shopping',
      name: 'Bharatiya Mall of Bengaluru',
      distance: '3.0 km · 8 min',
      note: 'PVR multiplex, dining courtyard, retail & weekend events',
      icon: Icons.shopping_bag_outlined,
    ),
    _NearbyPlace(
      category: 'Shopping',
      name: 'Phoenix Mall of Asia',
      distance: '4.2 km · 11 min',
      note: 'Flagship luxury mall & entertainment hub on Bellary Rd',
      icon: Icons.storefront_outlined,
    ),
    _NearbyPlace(
      category: 'Shopping',
      name: 'Elements Mall, Nagawara',
      distance: '4.5 km · 12 min',
      note: 'Movies, supermarkets & family restaurants on Thanisandra Rd',
      icon: Icons.local_mall_outlined,
    ),
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _openLightbox(int initialIndex) {
    showDialog<void>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.92),
      builder: (ctx) {
        final photo = _photos[initialIndex];
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.all(12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Align(
                alignment: Alignment.centerRight,
                child: IconButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  icon: const Icon(Icons.close_rounded, color: Colors.white, size: 28),
                ),
              ),
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: InteractiveViewer(
                  minScale: 1,
                  maxScale: 4,
                  child: Image.asset(
                    photo.assetPath,
                    fit: BoxFit.contain,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.accentGold,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  photo.eraBadge,
                  style: AppTypography.uiText(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                photo.title,
                textAlign: TextAlign.center,
                style: AppTypography.displayTitle(
                  fontSize: 17,
                  fontWeight: FontWeight.w500,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 4),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Text(
                  photo.caption,
                  textAlign: TextAlign.center,
                  style: AppTypography.uiText(
                    fontSize: 12.5,
                    color: Colors.white.withValues(alpha: 0.85),
                    height: 1.4,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _openGoogleMaps() async {
    final uri = Uri.parse(
      'https://www.google.com/maps/search/?api=1&query=Arkavathi+Layout+Jakkur+Bengaluru+560064',
    );
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final filteredPlaces = _selectedPlaceCategory == 'All'
        ? _nearbyPlaces
        : _nearbyPlaces
            .where((p) => p.category == _selectedPlaceCategory)
            .toList();

    return Scaffold(
      backgroundColor: AppColors.surfaceBg,
      appBar: AppBar(
        title: const Text('About Arkavathi Layout'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 32),
        children: [
          // 1. Hero Overview Card
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [AppColors.forestHeader, AppColors.forestSoft],
              ),
              borderRadius: BorderRadius.circular(20),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x1E173054),
                  blurRadius: 16,
                  offset: Offset(0, 6),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const ArkavathiCivicGlyph(
                      size: 34,
                      color: Color(0xFFFFE5B8),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Arkavathi Layout (BDA)',
                            style: AppTypography.displayTitle(
                              fontSize: 19,
                              fontWeight: FontWeight.w500,
                              color: Colors.white,
                            ),
                          ),
                          Text(
                            'BDA Planned Layout · North Bengaluru',
                            style: AppTypography.uiText(
                              fontSize: 12,
                              color: Colors.white.withValues(alpha: 0.84),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  'Conceived by the Bangalore Development Authority (BDA) in 2003–2004 along the scenic Jakkur–Thanisandra belt, Arkavathi Layout blends wide BDA-planned roads, clear title plots, and proximity to Jakkur Lake with seamless access to North Bengaluru’s IT parks and Kempegowda International Airport.',
                  style: AppTypography.uiText(
                    fontSize: 12.8,
                    color: Colors.white.withValues(alpha: 0.9),
                    height: 1.48,
                  ),
                ),
                const SizedBox(height: 14),
                const Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _HeroFactChip(icon: Icons.verified_outlined, text: 'BDA Approved'),
                    _HeroFactChip(icon: Icons.location_city_outlined, text: 'BBMP Ward 5 · Jakkur'),
                    _HeroFactChip(icon: Icons.pin_drop_outlined, text: 'PIN 560064'),
                    _HeroFactChip(icon: Icons.square_foot_outlined, text: '30×40 · 40×60 · 50×80'),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // 2. Then & Now Photo Gallery
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Then & Now Gallery',
                      style: AppTypography.displayTitle(
                        fontSize: 18,
                        fontWeight: FontWeight.w500,
                        color: AppColors.ink,
                      ),
                    ),
                    Text(
                      'Swipe through our layout’s transformation · tap photo to zoom',
                      style: AppTypography.uiText(
                        fontSize: 12,
                        color: AppColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.chipBg,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '${_photoIndex + 1} / ${_photos.length}',
                  style: AppTypography.uiText(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.forest,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          Container(
            decoration: AppDecorations.softCard(radius: 18),
            clipBehavior: Clip.antiAlias,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  height: 215,
                  child: PageView.builder(
                    controller: _pageController,
                    itemCount: _photos.length,
                    onPageChanged: (idx) => setState(() => _photoIndex = idx),
                    itemBuilder: (_, idx) {
                      final p = _photos[idx];
                      return GestureDetector(
                        onTap: () => _openLightbox(idx),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            Image.asset(
                              p.assetPath,
                              fit: BoxFit.cover,
                            ),
                            Positioned(
                              top: 12,
                              left: 12,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: p.isHistoric
                                      ? const Color(0xD98B5A1B)
                                      : AppColors.forestHeader.withValues(alpha: 0.88),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  p.eraBadge,
                                  style: AppTypography.uiText(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.white,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                              ),
                            ),
                            Positioned(
                              top: 10,
                              right: 10,
                              child: Container(
                                padding: const EdgeInsets.all(6),
                                decoration: BoxDecoration(
                                  color: Colors.black.withValues(alpha: 0.45),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.zoom_out_map_rounded,
                                  size: 16,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(15, 13, 15, 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _photos[_photoIndex].title,
                        style: AppTypography.displayTitle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w500,
                          color: AppColors.ink,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _photos[_photoIndex].caption,
                        style: AppTypography.uiText(
                          fontSize: 12.5,
                          color: AppColors.muted,
                          height: 1.42,
                        ),
                      ),
                      const SizedBox(height: 12),
                      // Thumbnail Strip Selector
                      SizedBox(
                        height: 54,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: _photos.length,
                          separatorBuilder: (_, _) => const SizedBox(width: 8),
                          itemBuilder: (_, idx) {
                            final selected = idx == _photoIndex;
                            return GestureDetector(
                              onTap: () {
                                _pageController.animateToPage(
                                  idx,
                                  duration: const Duration(milliseconds: 280),
                                  curve: Curves.easeOutCubic,
                                );
                              },
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 180),
                                width: 84,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: selected
                                        ? AppColors.forest
                                        : AppColors.border,
                                    width: selected ? 2.2 : 1,
                                  ),
                                ),
                                clipBehavior: Clip.antiAlias,
                                child: Stack(
                                  fit: StackFit.expand,
                                  children: [
                                    Image.asset(
                                      _photos[idx].assetPath,
                                      fit: BoxFit.cover,
                                    ),
                                    if (!selected)
                                      Container(
                                        color: Colors.black.withValues(alpha: 0.25),
                                      ),
                                    Positioned(
                                      bottom: 2,
                                      left: 4,
                                      right: 4,
                                      child: Text(
                                        _photos[idx].eraBadge.split('·').last.trim(),
                                        textAlign: TextAlign.center,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: AppTypography.uiText(
                                          fontSize: 9.5,
                                          fontWeight: FontWeight.w600,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),

          // 3. History & Evolution Timeline
          Text(
            'History & Milestones',
            style: AppTypography.displayTitle(
              fontSize: 18,
              fontWeight: FontWeight.w500,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'From BDA notification in 2003 to a thriving North Bengaluru enclave',
            style: AppTypography.uiText(fontSize: 12, color: AppColors.muted),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 6),
            decoration: AppDecorations.softCard(radius: 18),
            child: Column(
              children: [
                for (var i = 0; i < _milestones.length; i++)
                  _TimelineRow(
                    milestone: _milestones[i],
                    isLast: i == _milestones.length - 1,
                  ),
              ],
            ),
          ),
          const SizedBox(height: 22),

          // 4. Layout Amenities & Infrastructure
          Text(
            'Layout Amenities & Civic Infra',
            style: AppTypography.displayTitle(
              fontSize: 18,
              fontWeight: FontWeight.w500,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Key advantages of living in a BDA-planned residential block',
            style: AppTypography.uiText(fontSize: 12, color: AppColors.muted),
          ),
          const SizedBox(height: 12),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _amenities.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 1.24,
            ),
            itemBuilder: (_, idx) {
              final item = _amenities[idx];
              return Container(
                padding: const EdgeInsets.all(13),
                decoration: AppDecorations.softCard(radius: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: AppColors.chipBg,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(item.icon, size: 19, color: AppColors.forest),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      item.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.displayTitle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w500,
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Expanded(
                      child: Text(
                        item.subtitle,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.uiText(
                          fontSize: 11.3,
                          color: AppColors.muted,
                          height: 1.32,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 22),

          // 5. Nearby Landmarks & Connectivity
          Text(
            'Nearby Places & Connectivity',
            style: AppTypography.displayTitle(
              fontSize: 18,
              fontWeight: FontWeight.w500,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Approximate distances from Arkavathi Layout, North Bengaluru',
            style: AppTypography.uiText(fontSize: 12, color: AppColors.muted),
          ),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final cat in _placeCategories) ...[
                  ChoiceChip(
                    label: Text(cat),
                    selected: _selectedPlaceCategory == cat,
                    onSelected: (_) => setState(() => _selectedPlaceCategory = cat),
                    selectedColor: AppColors.forest,
                    backgroundColor: Colors.white,
                    labelStyle: AppTypography.uiText(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                      color: _selectedPlaceCategory == cat
                          ? Colors.white
                          : AppColors.ink,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                      side: BorderSide(
                        color: _selectedPlaceCategory == cat
                            ? AppColors.forest
                            : AppColors.border,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),

          Container(
            decoration: AppDecorations.softCard(radius: 18),
            child: Column(
              children: [
                for (var i = 0; i < filteredPlaces.length; i++) ...[
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 13,
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: AppColors.chipBg,
                            borderRadius: BorderRadius.circular(11),
                          ),
                          child: Icon(
                            filteredPlaces[i].icon,
                            size: 19,
                            color: AppColors.forest,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      filteredPlaces[i].name,
                                      style: AppTypography.displayTitle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w500,
                                        color: AppColors.ink,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.paidBg,
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Text(
                                      filteredPlaces[i].distance,
                                      style: AppTypography.uiText(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.paidText,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 3),
                              Text(
                                filteredPlaces[i].note,
                                style: AppTypography.uiText(
                                  fontSize: 12,
                                  color: AppColors.muted,
                                  height: 1.35,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (i < filteredPlaces.length - 1)
                    const Divider(
                      height: 1,
                      indent: 64,
                      endIndent: 14,
                      color: AppColors.border,
                    ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 18),

          // Open on Google Maps CTA
          OutlinedButton.icon(
            onPressed: _openGoogleMaps,
            icon: const Icon(Icons.map_outlined, size: 19),
            label: const Text('Explore Arkavathi Layout on Google Maps'),
          ),
        ],
      ),
    );
  }
}

class _HeroFactChip extends StatelessWidget {
  final IconData icon;
  final String text;
  const _HeroFactChip({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: const Color(0xFFFFE5B8)),
          const SizedBox(width: 5),
          Text(
            text,
            style: AppTypography.uiText(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}

class _TimelineRow extends StatelessWidget {
  final _HistoryMilestone milestone;
  final bool isLast;

  const _TimelineRow({required this.milestone, required this.isLast});

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 24,
            child: Column(
              children: [
                Container(
                  width: 12,
                  height: 12,
                  margin: const EdgeInsets.only(top: 4),
                  decoration: BoxDecoration(
                    color: isLast ? AppColors.accentGold : AppColors.forest,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: AppColors.chipBg,
                      width: 2,
                    ),
                  ),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 2,
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      color: AppColors.border,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: isLast ? AppColors.dueBg : AppColors.chipBg,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      milestone.year,
                      style: AppTypography.uiText(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: isLast ? AppColors.dueText : AppColors.forest,
                      ),
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    milestone.title,
                    style: AppTypography.displayTitle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w500,
                      color: AppColors.ink,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    milestone.detail,
                    style: AppTypography.uiText(
                      fontSize: 12.3,
                      color: AppColors.muted,
                      height: 1.42,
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
}

class _LayoutPhoto {
  final String assetPath;
  final String eraBadge;
  final String title;
  final String caption;
  final bool isHistoric;

  const _LayoutPhoto({
    required this.assetPath,
    required this.eraBadge,
    required this.title,
    required this.caption,
    required this.isHistoric,
  });
}

class _HistoryMilestone {
  final String year;
  final String title;
  final String detail;

  const _HistoryMilestone({
    required this.year,
    required this.title,
    required this.detail,
  });
}

class _AmenityItem {
  final IconData icon;
  final String title;
  final String subtitle;

  const _AmenityItem({
    required this.icon,
    required this.title,
    required this.subtitle,
  });
}

class _NearbyPlace {
  final String category;
  final String name;
  final String distance;
  final String note;
  final IconData icon;

  const _NearbyPlace({
    required this.category,
    required this.name,
    required this.distance,
    required this.note,
    required this.icon,
  });
}
