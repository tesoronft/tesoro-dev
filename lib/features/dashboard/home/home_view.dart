import 'dart:developer';

import 'package:flutter/material.dart';

// import 'package:google_navigation_flutter/google_navigation_flutter.dart';
import 'package:provider/provider.dart';
import 'package:tesoro_nft_app/consts/app_colors.dart';
import 'package:tesoro_nft_app/consts/app_images.dart';
import 'package:tesoro_nft_app/consts/app_text_styles.dart';
import 'package:tesoro_nft_app/custom_widgets/home_center_arrow.dart';
import 'package:tesoro_nft_app/custom_widgets/loader_widget.dart';
import 'package:tesoro_nft_app/enums/api_enums.dart';
import 'package:tesoro_nft_app/enums/permission_state_enums.dart';
import 'package:tesoro_nft_app/providers/api_provider.dart';
import 'package:tesoro_nft_app/providers/dashboard_provider.dart';
import 'package:tesoro_nft_app/providers/preferences_provider.dart';
import '../../../custom_widgets/custom_snackbar.dart';
import '../../../custom_widgets/dialogs/treasure_preview.dart';
import '../../../custom_widgets/permission_enable_component.dart';
import '../../../enums/snack_bar_enums.dart';
import '../../../routes/routes.dart';
import '../../../utils/app_permissions.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

class HomeView extends StatefulWidget {
  const HomeView({super.key});

  @override
  State<HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<HomeView> with WidgetsBindingObserver {
  double? longitude, latitude;
  GoogleMapController? _controller; // Official controller
  bool _isPermissionResolved = false;

  /// Prevents overlapping silent refreshes.
  bool _isLiveRefreshing = false;

  Future<void> _refreshMarkersSilently() async {
    if (!mounted || _isLiveRefreshing) return;
    if (latitude == null || longitude == null) return;
    // Skip while another screen (navigation, details...) covers the map.
    if (!(ModalRoute.of(context)?.isCurrent ?? true)) return;

    _isLiveRefreshing = true;
    try {
      await context.read<ApiProvider>().getMarkers(
            context.read<PreferencesProvider>().accessToken ?? '',
            1,
            longitude!,
            latitude!,
            10,
            silent: true,
          );
    } finally {
      _isLiveRefreshing = false;
    }
  }

  Future<void> _initializeHomeData() async {
    final permissions = context.read<AppPermissions>();
    final api = context.read<ApiProvider>();
    final prefs = context.read<PreferencesProvider>();

    PermissionState status = await permissions.checkLocationPermission();

    // Ask the user on first launch if location is not already decided.
    if (status == PermissionState.denied) {
      status = await permissions.requestLocationPermission();
    }

    if (status == PermissionState.granted) {
      final position = await permissions.getCurrentPosition();
      if (position != null) {
        longitude = position.longitude;
        latitude = position.latitude;
        await api.getMarkers(
          prefs.accessToken ?? '',
          1,
          position.longitude,
          position.latitude,
          10,
        );

        await _controller?.animateCamera(
          CameraUpdate.newLatLngZoom(
            LatLng(position.latitude, position.longitude),
            15,
          ),
        );
      }
    }

    if (!mounted) return;
    setState(() => _isPermissionResolved = true);
  }

  Future<void> _recenterOnUser() async {
    final permissions = context.read<AppPermissions>();
    final position = await permissions.getCurrentPosition();

    if (!mounted) return;

    if (position == null) {
      CustomSnackbar().showSnackbar(
        SnackBarEnums.failed,
        'Location access is off. Enable it to center the map on you.',
        context,
      );
      setState(() => _isPermissionResolved = true);
      return;
    }

    longitude = position.longitude;
    latitude = position.latitude;

    await _controller?.animateCamera(
      CameraUpdate.newLatLngZoom(
        LatLng(position.latitude, position.longitude),
        15,
      ),
    );

    if (!mounted) return;
    CustomSnackbar().showSnackbar(
      SnackBarEnums.success,
      'Map centered on your location',
      context,
    );
  }

  double? _toDouble(dynamic value) {
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value);
    return null;
  }

  List<Marker> _buildMarkers(ApiProvider api, PreferencesProvider prefs) {
    final fetchedMarkers = api.allMarkers?.markersModel ?? [];

    return fetchedMarkers
        .map((markerData) {
          final coordinates = markerData.coordinated;
          if (coordinates == null || coordinates.length < 2) return null;

          // Backend provides [longitude, latitude]
          final longitude = _toDouble(coordinates[0]);
          final latitude = _toDouble(coordinates[1]);

          if (longitude == null || latitude == null) return null;

          final markerIdValue = markerData.id ?? '${latitude}_$longitude';
          return Marker(
            // Red pin with a white X; the tip sits on the treasure's spot
            // (the marker's default anchor is bottom-centre).
            icon: AssetMapBitmap(AppImages.mapPin, width: 32, height: 42),
            markerId: MarkerId(markerIdValue),
            position: LatLng(latitude, longitude),
            onTap: () async {
              log(markerIdValue);
              log(markerData.id ?? '');
              final result = await api.getTreasureData(
                  markerData.id ?? '', prefs.accessToken ?? '');
              if (result == ApiEnums.success) {
                CustomSnackbar().showSnackbar(SnackBarEnums.success,
                    api.responseTxt, navigatorKey.currentContext ?? context);

                showDialog(
                    context: navigatorKey.currentContext ?? context,
                    builder: (context) =>
                        TreasurePreview(treasure: api.treasureGetModel!));
              } else {
                CustomSnackbar().showSnackbar(SnackBarEnums.failed,
                    api.responseTxt, navigatorKey.currentContext ?? context);
              }
            },
          );
        })
        .whereType<Marker>()
        .toList();
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initializeHomeData();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // One silent refresh when the user comes back to the app, so items
      // posted or taken meanwhile show up without pressing refresh.
      _refreshMarkersSilently();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final permissions = context.watch<AppPermissions>();
    final api = context.watch<ApiProvider>();
    final prefs = context.watch<PreferencesProvider>();
    final mapMarkers = _buildMarkers(api, prefs);

    final showPermissionBanner =
        _isPermissionResolved && !permissions.isLocationAllowed;
    final showMap = _isPermissionResolved && permissions.isLocationAllowed;

    return Scaffold(
      backgroundColor: AppColors.light,
      appBar: AppBar(
        toolbarHeight: 90,
        backgroundColor: AppColors.primary,
        title: Image.asset(AppImages.transparantLogo, height: 60, width: 60),
        centerTitle: true,
        automaticallyImplyLeading: false,
        leadingWidth: 100,
        leading: InkWell(
          onTap: () => context.read<DashboardProvider>().updateIndex(2),
          child: Container(
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.light,
              borderRadius: BorderRadius.circular(10),
              boxShadow: [
                BoxShadow(
                  color: Colors.grey.withValues(alpha: 0.2),
                  spreadRadius: 3,
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            margin: const EdgeInsets.symmetric(vertical: 25, horizontal: 5),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.paid, color: AppColors.primary, size: 24),
                Text(
                  ' ${api.userProfile?.tipReceived}',
                  style: AppTextStyles.bodyLarge
                      .copyWith(color: const Color(0xff666666)),
                ),
              ],
            ),
          ),
        ),
        actions: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              InkWell(
                onTap: _recenterOnUser,
                child: const Card(
                  color: AppColors.light,
                  elevation: 2,
                  child: Padding(
                    padding: EdgeInsets.all(6),
                    child: Icon(Icons.my_location),
                  ),
                ),
              ),
              InkWell(
                onTap: () async {
                  await api.getMarkers(
                    prefs.accessToken ?? '',
                    1,
                    longitude ?? permissions.position?.longitude ?? 0.0,
                    latitude ?? permissions.position?.latitude ?? 0.0,
                    10,
                  );
                },
                child: const Card(
                  color: AppColors.light,
                  elevation: 2,
                  child: Padding(
                    padding: EdgeInsets.all(6),
                    child: Icon(Icons.loop),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
      body: Stack(
        children: [
          if (showMap) ...[
            StableGoogleMap(
              controllerCallback: (controller) {
                _controller = controller;
                if (latitude != null && longitude != null) {
                  controller.animateCamera(
                    CameraUpdate.newLatLngZoom(
                      LatLng(latitude!, longitude!),
                      15,
                    ),
                  );
                }
              },
              markers: mapMarkers,
            ),
            const Align(
              alignment: Alignment.centerRight,
              child: HomeCenterArrow(isForHome: true),
            ),
          ],
          if (showPermissionBanner)
            Align(
              alignment: Alignment.bottomCenter,
              child: PermissionEnableComponent(
                txt:
                    'Location access is needed to center the map near you and show nearby treasures.',
                buttonText: 'Enable',
                onTap: () async {
                  final messenger = ScaffoldMessenger.of(context);
                  final permissions = context.read<AppPermissions>();
                  final status = await permissions.requestLocationPermission();

                  if (!mounted) return;
                  if (status == PermissionState.granted) {
                    setState(() => _isPermissionResolved = false);
                    _initializeHomeData();
                    return;
                  }

                  messenger.showSnackBar(
                    SnackBar(
                      content: Text(
                        status == PermissionState.deniedForever
                            ? 'Location is blocked. Open Settings to enable location access.'
                            : 'Location permission was not granted. Nearby treasures may be unavailable.',
                      ),
                      backgroundColor: AppColors.error,
                    ),
                  );
                },
              ),
            ),
          if (!_isPermissionResolved) const Center(child: LoaderWidget()),
          Selector<ApiProvider, bool>(
            selector: (_, a) => a.isMarkerLoaded || a.getIsTreasureLoading,
            builder: (_, loading, __) => loading
                ? const Center(child: LoaderWidget())
                : const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }
}

class StableGoogleMap extends StatefulWidget {
  final Function(GoogleMapController) controllerCallback;
  final List<Marker> markers;

  const StableGoogleMap({
    super.key,
    required this.controllerCallback,
    required this.markers,
  });

  @override
  State<StableGoogleMap> createState() => _StableGoogleMapState();
}

class _StableGoogleMapState extends State<StableGoogleMap> {
  bool _mapInitialized = false;
  LatLng? _initialPosition;

  @override
  void initState() {
    super.initState();
    final permissions = context.read<AppPermissions>();
    _initialPosition = LatLng(
      permissions.position?.latitude ?? 0.0,
      permissions.position?.longitude ?? 0.0,
    );
  }

  @override
  Widget build(BuildContext context) {
    return GoogleMap(
      initialCameraPosition: CameraPosition(
        target: _initialPosition ?? const LatLng(0, 0),
        zoom: 15,
      ),
      // Convert List to Set for the official package
      markers: widget.markers.toSet(),
      myLocationEnabled: true,
      myLocationButtonEnabled: false,
      onMapCreated: (GoogleMapController controller) {
        if (_mapInitialized) return;
        _mapInitialized = true;
        widget.controllerCallback(controller);
      },
    );
  }
}
