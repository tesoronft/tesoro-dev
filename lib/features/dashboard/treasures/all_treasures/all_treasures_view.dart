import 'dart:developer';

import 'package:easy_refresh/easy_refresh.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:provider/provider.dart';
import 'package:tesoro_nft_app/custom_widgets/home_center_arrow.dart';
import 'package:tesoro_nft_app/custom_widgets/shimmer_effect.dart';
import 'package:tesoro_nft_app/custom_widgets/treasures/empty_view.dart';
import 'package:tesoro_nft_app/routes/routes.dart';

import '../../../../consts/app_colors.dart';
import '../../../../consts/app_strings.dart';
import '../../../../consts/app_text_styles.dart';
import '../../../../custom_widgets/custom_scaffold.dart';
import '../../../../custom_widgets/treasure_posted_card.dart';

import '../../../../models/treasures/get_all_treasures_model.dart';
import '../../../../providers/api_provider.dart';
import '../../../../providers/preferences_provider.dart';
import '../../../../utils/app_permissions.dart';

class AllTreasuresView extends StatefulWidget {
  const AllTreasuresView({super.key, required this.isFromHome});
  final bool isFromHome;
  @override
  State<AllTreasuresView> createState() => _AllTreasuresViewState();
}

class _AllTreasuresViewState extends State<AllTreasuresView> {
  static const int _pageSize = 6;
  static const int _minRadiusMiles = 1;
  static const int _maxRadiusMiles = 100;

  GetAllTreasuresModel? getAllTreasureModel;
  final ValueNotifier<int> _radiusMiles = ValueNotifier<int>(10);
  double? _latitude, _longitude;

  @override
  void initState() {
    super.initState();
    // Available (not yet collected) treasures within the chosen radius.
    Future.microtask(() async {
      if (!mounted) return;
      final position =
          await context.read<AppPermissions>().getCurrentPosition();
      if (!mounted) return;
      _latitude = position?.latitude;
      _longitude = position?.longitude;
      await _fetch(page: 1);
    });
  }

  @override
  void dispose() {
    _radiusMiles.dispose();
    super.dispose();
  }

  /// Calls the backend radius search (distance in miles). Without a location
  /// it falls back to all available treasures.
  Future<void> _fetch({required int page}) async {
    final api = context.read<ApiProvider>();
    final hasLocation = _latitude != null && _longitude != null;
    try {
      await api.getAllTreasuresData(
        page,
        _pageSize,
        'available',
        context.read<PreferencesProvider>().accessToken ?? '',
        latitude: hasLocation ? _latitude : null,
        longitude: hasLocation ? _longitude : null,
        distanceMiles: hasLocation ? _radiusMiles.value : null,
      );
    } catch (e) {
      debugPrint('Error loading treasures: $e');
      return;
    }
    if (!mounted) return;
    if (page == 1) {
      getAllTreasureModel = api.getAllTreasureModel;
    } else {
      getAllTreasureModel?.allTreasuresData?.addAll(
        api.getAllTreasureModel?.allTreasuresData ?? [],
      );
      getAllTreasureModel?.pagination = api.getAllTreasureModel?.pagination;
    }
    setState(() {});
  }

  Widget _radiusSlider() {
    return ValueListenableBuilder<int>(
      valueListenable: _radiusMiles,
      builder: (context, miles, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _latitude == null
                ? 'Turn on location to filter by distance'
                : '${AppStrings.distance}: $miles ${miles == 1 ? 'Mile' : 'Miles'}',
            style:
                AppTextStyles.bodySmall.copyWith(fontWeight: FontWeight.bold),
          ),
          Slider(
            padding: const EdgeInsets.symmetric(vertical: 10),
            min: _minRadiusMiles.toDouble(),
            max: _maxRadiusMiles.toDouble(),
            divisions: _maxRadiusMiles - _minRadiusMiles,
            value: miles.toDouble(),
            label: '$miles mi',
            thumbColor: AppColors.primary,
            activeColor: AppColors.primary,
            onChanged: _latitude == null
                ? null
                : (value) => _radiusMiles.value = value.round(),
            // One backend call when the user lets go, not on every tick.
            onChangeEnd: (_) => _fetch(page: 1),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<ApiProvider>(
      builder: (context, api, child) => CustomScaffold(
          backgroundColor: AppColors.light,
          isAppbarRequired: true,
          appBarTitle: AppStrings.allTreasures,
          child: Stack(
            alignment: Alignment.bottomCenter,
            children: [
              SafeArea(
                minimum: EdgeInsets.symmetric(horizontal: 12, vertical: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _radiusSlider(),
                    Expanded(
                      child: EasyRefresh.builder(
                          onRefresh: () => _fetch(page: 1),
                          onLoad: () async {
                            final currentPage =
                                getAllTreasureModel?.pagination?.page ?? 1;
                            final totalPages = getAllTreasureModel
                                    ?.pagination?.totalPages
                                    ?.toInt() ??
                                1;
                            if (currentPage < totalPages) {
                              await _fetch(page: currentPage.toInt() + 1);
                            }
                          },
                          childBuilder: (context, physics) {
                            if (api.isLoading && getAllTreasureModel == null) {
                              return ShimmerEffect();
                            }

                            if (getAllTreasureModel?.allTreasuresData == null) {
                              return SizedBox();
                            }

                            if (getAllTreasureModel
                                    ?.allTreasuresData?.isEmpty ??
                                true) {
                              return EmptyView();
                            }
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: GridView.builder(
                                      physics: physics,
                                      gridDelegate:
                                          SliverGridDelegateWithFixedCrossAxisCount(
                                              crossAxisCount: 2,
                                              crossAxisSpacing: 10,
                                              childAspectRatio: 0.9,
                                              mainAxisSpacing: 10),
                                      itemCount: getAllTreasureModel
                                          ?.allTreasuresData?.length,
                                      itemBuilder: (context, index) {
                                        final thisTreasure = getAllTreasureModel
                                            ?.allTreasuresData?[index];
                                        return GestureDetector(
                                          onTap: () {
                                            log('Navigating to details of treasure id: ${thisTreasure?.postedBy?.rating}');
                                            log('Navigating to details of treasure id: ${thisTreasure?.collectedBy?.name}');
                                            log('Navigating to details of treasure id: ${thisTreasure?.collectedAt}');
                                            log('Navigating to details of treasure id: ${thisTreasure?.collectedBy?.rating}');
                                            context.push(Routes.treasureDetails,
                                                extra: thisTreasure);
                                          },
                                          child: TreasurePostedCard(
                                              isCollected: (thisTreasure
                                                          ?.collectedAt
                                                          ?.isNotEmpty ??
                                                      false) ||
                                                  ((thisTreasure
                                                              ?.collectedBy
                                                              ?.id
                                                              ?.isNotEmpty ??
                                                          false) ||
                                                      (thisTreasure
                                                              ?.collectedBy
                                                              ?.name
                                                              ?.isNotEmpty ??
                                                          false)),
                                              condition: thisTreasure
                                                      ?.condition?.name ??
                                                  '',
                                              imagePath:
                                                  thisTreasure?.photos?.first,
                                              itemName:
                                                  thisTreasure?.title ?? ''),
                                        );
                                      }),
                                ),
                                SizedBox(
                                  height: 10,
                                )
                              ],
                            );
                          }),
                    ),
                  ],
                ),
              ),
              if (widget.isFromHome)
                Align(
                    alignment: Alignment.centerLeft,
                    child: HomeCenterArrow(isForHome: false)),
            ],
          )),
    );
  }
}
