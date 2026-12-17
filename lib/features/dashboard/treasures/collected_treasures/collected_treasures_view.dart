import 'package:easy_refresh/easy_refresh.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:tesoro_nft_app/consts/app_colors.dart';
import 'package:tesoro_nft_app/consts/app_images.dart';
import 'package:tesoro_nft_app/consts/app_text_styles.dart';
import 'package:tesoro_nft_app/custom_widgets/custom_scaffold.dart';
import 'package:tesoro_nft_app/custom_widgets/custom_snackbar.dart';
import 'package:tesoro_nft_app/custom_widgets/shimmer_effect.dart';
import 'package:tesoro_nft_app/custom_widgets/treasure_posted_card.dart';
import 'package:tesoro_nft_app/custom_widgets/treasures/empty_view.dart';
import 'package:tesoro_nft_app/enums/api_enums.dart';
import 'package:tesoro_nft_app/enums/snack_bar_enums.dart';
import 'package:tesoro_nft_app/models/treasures/get_posted_treasure_model.dart';
import 'package:tesoro_nft_app/providers/api_provider.dart';
import 'package:tesoro_nft_app/providers/preferences_provider.dart';
import 'package:tesoro_nft_app/routes/routes.dart';

/// Upper bound for one item's estimated value; matches the backend's
/// MAX_TREASURE_ESTIMATED_VALUE so the fallback total agrees with it.
const num _maxEstimatedValue = 10000;

/// Treasure chest (second dashboard tab): the items this user collected and
/// the accrued estimated value of all of them.
class CollectedTreasuresView extends StatefulWidget {
  const CollectedTreasuresView({super.key});

  @override
  State<CollectedTreasuresView> createState() => _CollectedTreasuresViewState();
}

class _CollectedTreasuresViewState extends State<CollectedTreasuresView> {
  static const int _pageSize = 10;
  static final NumberFormat _currency =
      NumberFormat.currency(locale: 'en_US', symbol: '\$', decimalDigits: 0);

  final List<GetCollectedTreasureModel> _items = [];
  num? _totalValue;
  int _page = 1;
  int _totalPages = 1;
  bool _isFirstLoad = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load(refresh: true));
  }

  Future<void> _load({bool refresh = false}) async {
    final api = context.read<ApiProvider>();
    final prefs = context.read<PreferencesProvider>();
    final nextPage = refresh ? 1 : _page + 1;

    final result = await api.getTreasureCollectedByUser(
      nextPage,
      prefs.accessToken ?? '',
      prefs.userId ?? '',
      limit: _pageSize,
    );
    if (!mounted) return;

    final data = api.allCollectedTreasure;
    setState(() {
      _isFirstLoad = false;
      if (result != ApiEnums.success || data == null) return;
      if (refresh) _items.clear();
      _items.addAll(data.listOfPostedTreasures ?? []);
      _page = data.pagination?.page?.toInt() ?? nextPage;
      _totalPages = data.pagination?.totalPages?.toInt() ?? 1;
      _totalValue = data.totalValue;
    });
  }

  /// Backend total when available; otherwise the loaded items, skipping 0,
  /// negative and absurdly high estimates.
  num get _accruedValue =>
      _totalValue ??
      _items.fold<num>(0, (sum, item) {
        final price = item.price ?? 0;
        return price > 0 && price <= _maxEstimatedValue ? sum + price : sum;
      });

  String? _priceText(num? price) =>
      price == null || price <= 0 ? null : _currency.format(price);

  Future<void> _openDetails(GetCollectedTreasureModel item) async {
    final api = context.read<ApiProvider>();
    final result = await api.getTreasureData(
      item.treasureId ?? '',
      context.read<PreferencesProvider>().accessToken ?? '',
    );
    if (!mounted) return;
    if (result == ApiEnums.success && api.treasureGetModel != null) {
      context.push(Routes.treasureDetails, extra: api.treasureGetModel);
    } else {
      CustomSnackbar()
          .showSnackbar(SnackBarEnums.failed, api.responseTxt, context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return CustomScaffold(
      backgroundColor: AppColors.light,
      isAppbarRequired: true,
      appBarTitle: 'Treasures Collected',
      child: SafeArea(
        minimum: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
        child: Column(
          children: [
            _AccruedValueCard(value: _currency.format(_accruedValue)),
            const SizedBox(height: 16),
            Expanded(
              child: EasyRefresh.builder(
                onRefresh: () => _load(refresh: true),
                onLoad: _page < _totalPages ? () => _load() : null,
                childBuilder: (context, physics) {
                  if (_isFirstLoad) return const ShimmerEffect();
                  if (_items.isEmpty) return const EmptyView();

                  return GridView.builder(
                    physics: physics,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 10,
                      mainAxisSpacing: 10,
                      childAspectRatio: 0.9,
                    ),
                    itemCount: _items.length,
                    itemBuilder: (context, index) {
                      final item = _items[index];
                      final photos = item.photos ?? const [];
                      return GestureDetector(
                        onTap: () => _openDetails(item),
                        child: TreasurePostedCard(
                          isCollected: true,
                          condition: item.conditionName ?? '-',
                          imagePath: photos.isNotEmpty ? '${photos.first}' : '',
                          itemName: item.title ?? '',
                          priceText: _priceText(item.price),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AccruedValueCard extends StatelessWidget {
  const _AccruedValueCard({required this.value});
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      decoration: BoxDecoration(
        color: const Color(0xFFF2F2F2),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Image.asset(AppImages.chest, height: 32, width: 32),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Accrued Value',
              style: AppTextStyles.bodyLarge.copyWith(
                fontWeight: FontWeight.w600,
                color: AppColors.dark,
              ),
            ),
          ),
          Container(
            width: 1,
            height: 32,
            margin: const EdgeInsets.symmetric(horizontal: 12),
            color: Colors.grey.shade400,
          ),
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                value,
                style: AppTextStyles.headingMedium.copyWith(
                  fontWeight: FontWeight.w800,
                  color: const Color(0xFF7A0E0E),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
