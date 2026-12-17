import 'package:easy_refresh/easy_refresh.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:tesoro_nft_app/consts/app_colors.dart';
import 'package:tesoro_nft_app/consts/app_images.dart';
import 'package:tesoro_nft_app/consts/app_text_styles.dart';
import 'package:tesoro_nft_app/custom_widgets/custom_scaffold.dart';
import 'package:tesoro_nft_app/custom_widgets/shimmer_effect.dart';
import 'package:tesoro_nft_app/custom_widgets/treasure_posted_card.dart';
import 'package:tesoro_nft_app/custom_widgets/treasures/empty_view.dart';
import 'package:tesoro_nft_app/models/treasures/treasure_get_model.dart';
import 'package:tesoro_nft_app/providers/api_provider.dart';
import 'package:tesoro_nft_app/providers/preferences_provider.dart';
import 'package:tesoro_nft_app/routes/routes.dart';

/// Upper bound for one item's estimated value; matches the backend's
/// MAX_TREASURE_ESTIMATED_VALUE so the fallback total agrees with it.
const num _maxEstimatedValue = 10000;

/// Treasure chest (second dashboard tab): every treasure collected through
/// the app, by all users, with no location filter, and the accrued estimated
/// value of all of them.
class CollectedTreasuresView extends StatefulWidget {
  const CollectedTreasuresView({super.key});

  @override
  State<CollectedTreasuresView> createState() => _CollectedTreasuresViewState();
}

class _CollectedTreasuresViewState extends State<CollectedTreasuresView> {
  static const int _pageSize = 10;
  static final NumberFormat _currency =
      NumberFormat.currency(locale: 'en_US', symbol: '\$', decimalDigits: 0);

  final List<TreasureGetModel> _items = [];
  num? _totalValue;
  int _page = 1;
  int _totalPages = 1;
  bool _isFirstLoad = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load(refresh: true));
  }

  Future<void> _load({bool refresh = false}) async {
    final api = context.read<ApiProvider>();
    final nextPage = refresh ? 1 : _page + 1;

    // App-wide collected list; the backend ignores location for this scope.
    await api.getAllTreasuresData(
      nextPage,
      _pageSize,
      'collected',
      context.read<PreferencesProvider>().accessToken ?? '',
    );
    if (!mounted) return;

    final data = api.getAllTreasureModel;
    final error = api.treasuresListError;
    setState(() {
      _isFirstLoad = false;
      _error = error;
      // On failure the provider still holds an older list (e.g. the feed),
      // so never show it here.
      if (error != null || data == null) return;
      if (refresh) _items.clear();
      _items.addAll(data.allTreasuresData ?? []);
      _page = data.pagination?.page ?? nextPage;
      _totalPages = data.pagination?.totalPages ?? 1;
      _totalValue = data.totalValue ?? _totalValue;
    });
  }

  /// Backend total for all collected items; until it arrives, the loaded
  /// items, skipping 0, negative and absurdly high estimates.
  num get _accruedValue =>
      _totalValue ??
      _items.fold<num>(0, (sum, item) {
        final price = _asNum(item.price);
        return price > 0 && price <= _maxEstimatedValue ? sum + price : sum;
      });

  static num _asNum(dynamic value) =>
      value is num ? value : num.tryParse('${value ?? ''}') ?? 0;

  String? _priceText(dynamic price) {
    final value = _asNum(price);
    return value <= 0 ? null : _currency.format(value);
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
                  if (_items.isEmpty && _error != null) {
                    return ListView(
                      physics: physics,
                      children: [
                        const SizedBox(height: 60),
                        Text(
                          _error!,
                          textAlign: TextAlign.center,
                          style: AppTextStyles.bodyMedium
                              .copyWith(color: AppColors.error),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Pull down to try again.',
                          textAlign: TextAlign.center,
                          style: AppTextStyles.bodySmall,
                        ),
                      ],
                    );
                  }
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
                        onTap: () => context.push(
                          Routes.treasureDetails,
                          extra: item,
                        ),
                        child: TreasurePostedCard(
                          isCollected: true,
                          condition: item.condition?.name ?? '-',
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
