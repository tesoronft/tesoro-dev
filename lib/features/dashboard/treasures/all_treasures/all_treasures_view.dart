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

class AllTreasuresView extends StatefulWidget {
  const AllTreasuresView({super.key, required this.isFromHome});
  final bool isFromHome;
  @override
  State<AllTreasuresView> createState() => _AllTreasuresViewState();
}

class _AllTreasuresViewState extends State<AllTreasuresView> {
  @override
  void initState() {
    super.initState();

    // ✅ Load available treasures and account totals without any radius filter.
    Future.microtask(() async {
      if (!mounted) return;

      final api = context.read<ApiProvider>();
      final token = context.read<PreferencesProvider>().accessToken ?? '';

      try {
        await api.getUserData(token);
        await api.getAllTreasuresData(
          1,
          6,
          'available',
          token,
        );
        getAllTreasureModel = api.getAllTreasureModel;
      } catch (e) {
        debugPrint('Error loading treasures: $e');
      }
    });
  }

  GetAllTreasuresModel? getAllTreasureModel;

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
                child: EasyRefresh.builder(onRefresh: () async {
                  await api.getAllTreasuresData(
                    1,
                    6,
                    'available',
                    context.read<PreferencesProvider>().accessToken ?? '',
                  );
                  getAllTreasureModel = api.getAllTreasureModel;
                }, onLoad: () async {
                  final currentPage =
                      api.getAllTreasureModel?.pagination?.page ?? 1;
                  final totalPages = api
                          .getAllTreasureModel?.pagination?.totalPages
                          ?.toInt() ??
                      1;
                  if (currentPage < totalPages) {
                    await api.getAllTreasuresData(
                      currentPage + 1,
                      6,
                      'available',
                      context.read<PreferencesProvider>().accessToken ?? '',
                    );
                    getAllTreasureModel?.allTreasuresData?.addAll(
                      api.getAllTreasureModel?.allTreasuresData ?? [],
                    );
                    getAllTreasureModel?.pagination =
                        api.getAllTreasureModel?.pagination;
                  }
                }, childBuilder: (context, physics) {
                  if (api.isLoading) {
                    return ShimmerEffect();
                  }

                  if (getAllTreasureModel?.allTreasuresData == null) {
                    return SizedBox();
                  }

                  if (getAllTreasureModel?.allTreasuresData?.isEmpty ?? true) {
                    return EmptyView();
                  }
                  // if (internet.isConnected == false) {
                  //   return OfflineView();
                  // }
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: double.infinity,
                        margin: const EdgeInsets.only(bottom: 14),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.light,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: AppColors.primary.withAlpha(35),
                          ),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x14000000),
                              blurRadius: 8,
                              offset: Offset(0, 3),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: _CollectionStat(
                                icon: Icons.shopping_bag_outlined,
                                label: 'Items Collected',
                                value:
                                    '${api.userProfile?.treasureCollected ?? 0}',
                              ),
                            ),
                            Container(
                              width: 1,
                              height: 46,
                              margin:
                                  const EdgeInsets.symmetric(horizontal: 12),
                              color: AppColors.primary.withAlpha(35),
                            ),
                            Expanded(
                              child: _CollectionStat(
                                icon: Icons.volunteer_activism_outlined,
                                label: 'Tips Collected',
                                value: '\$${api.userProfile?.tipReceived ?? 0}',
                              ),
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: GridView.builder(
                            physics: physics,
                            gridDelegate:
                                SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount: 2,
                                    crossAxisSpacing: 10,
                                    childAspectRatio: 0.9,
                                    mainAxisSpacing: 10),
                            itemCount:
                                getAllTreasureModel?.allTreasuresData?.length,
                            itemBuilder: (context, index) {
                              final thisTreasure =
                                  getAllTreasureModel?.allTreasuresData?[index];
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
                                                ?.collectedAt?.isNotEmpty ??
                                            false) ||
                                        ((thisTreasure?.collectedBy?.id
                                                    ?.isNotEmpty ??
                                                false) ||
                                            (thisTreasure?.collectedBy?.name
                                                    ?.isNotEmpty ??
                                                false)),
                                    condition:
                                        thisTreasure?.condition?.name ?? '',
                                    imagePath: thisTreasure?.photos?.first,
                                    itemName: thisTreasure?.title ?? ''),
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
              if (widget.isFromHome)
                Align(
                    alignment: Alignment.centerLeft,
                    child: HomeCenterArrow(isForHome: false)),
            ],
          )),
    );
  }
}

class _CollectionStat extends StatelessWidget {
  const _CollectionStat({
    Key? key,
    required this.icon,
    required this.label,
    required this.value,
  }) : super(key: key);

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(
          icon,
          size: 28,
          color: AppColors.primary,
        ),
        SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: AppTextStyles.bodySmall
                    .copyWith(fontWeight: FontWeight.bold),
              ),
              Text(
                value,
                style: AppTextStyles.bodyMedium.copyWith(
                  fontWeight: FontWeight.w600,
                  color: AppColors.dark,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
