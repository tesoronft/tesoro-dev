import 'dart:developer';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:tesoro_nft_app/consts/app_colors.dart';
import 'package:tesoro_nft_app/consts/app_strings.dart';
import 'package:tesoro_nft_app/consts/app_text_styles.dart';
import 'package:tesoro_nft_app/controllers/post_treasure_controller.dart';
import 'package:tesoro_nft_app/custom_widgets/custom_btn.dart';
import 'package:tesoro_nft_app/custom_widgets/custom_scaffold.dart';
import 'package:tesoro_nft_app/custom_widgets/custom_snackbar.dart';
import 'package:tesoro_nft_app/custom_widgets/custom_text_field.dart';
import 'package:tesoro_nft_app/custom_widgets/dialogs/treasure_properties.dart';
import 'package:tesoro_nft_app/custom_widgets/go_to_camera.dart';
import 'package:tesoro_nft_app/custom_widgets/loader_widget.dart';
import 'package:tesoro_nft_app/custom_widgets/permission_enable_component.dart';
import 'package:tesoro_nft_app/enums/snack_bar_enums.dart';
import 'package:tesoro_nft_app/models/treasures/treasure_post_model.dart';
import 'package:tesoro_nft_app/providers/camera_provider.dart';
import 'package:tesoro_nft_app/routes/routes.dart';
import 'package:tesoro_nft_app/utils/form_validator.dart';

import '../../../../providers/api_provider.dart';
import '../../../../providers/preferences_provider.dart';
import '../../../../services/analytics_service.dart';
import '../../../../utils/app_permissions.dart';

class PostTreasureView extends StatefulWidget {
  const PostTreasureView({super.key});

  @override
  State<PostTreasureView> createState() => _PostTreasureViewState();
}

class _PostTreasureViewState extends State<PostTreasureView>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    Future.microtask(() {
      if (!mounted) return;
      _postTreasureController.title.clear();
      _postTreasureController.location.clear();
      context.read<CameraProvider>().clearImages();
      context.read<AppPermissions>().clearPhotoCaptureLocation();
      _locationResolutionStarted = false;
      treasurePostModel = TreasurePostModel();
    });
  }

  double? longitude, latitude;
  TreasurePostModel treasurePostModel = TreasurePostModel();
  final PostTreasureController _postTreasureController =
      PostTreasureController();
  final _formKey = GlobalKey<FormState>();
  bool _locationResolutionStarted = false;

  Future<void> _resolveLocationAfterPhoto() async {
    if (_locationResolutionStarted) return;

    final camera = context.read<CameraProvider>();
    if (camera.cameraImages.isEmpty) return;

    _locationResolutionStarted = true;
    await context.read<AppPermissions>().capturePhotoLocation();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _postTreasureController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return CustomScaffold(
      isAppbarRequired: true,
      appBarTitle: AppStrings.postYourItem,
      backgroundColor: AppColors.light,
      child: Stack(
        children: [
          SafeArea(
            minimum: EdgeInsets.symmetric(horizontal: 10),
            child: Form(
              key: _formKey,
              child: Column(
                spacing: 15,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    AppStrings.title,
                    style: AppTextStyles.bodySmall,
                  ),
                  CustomTextField(
                    hintText: AppStrings.enterTitle,
                    keyboardType: TextInputType.text,
                    fillColors: Colors.grey[100],
                    editingController: _postTreasureController.title,
                    validation: FormValidators.validateTreasureTitle(
                        _postTreasureController.title.text),
                  ),
                  Text(
                    AppStrings.location,
                    style: AppTextStyles.bodySmall,
                  ),
                  Consumer<AppPermissions>(
                    builder: (context, permissions, child) {
                      final hasCapturedLocation =
                          permissions.photoCapturePosition != null;
                      final hasLocationError =
                          permissions.photoLocationError != null;

                      if (hasCapturedLocation &&
                          permissions.photoCapturePlacemark != null &&
                          _postTreasureController.location.text.isEmpty) {
                        final placemark = permissions.photoCapturePlacemark!;
                        WidgetsBinding.instance.addPostFrameCallback((_) {
                          if (!mounted) return;
                          _postTreasureController.location.text =
                              '${placemark.street ?? ''} ${placemark.subLocality ?? ''}, ${placemark.locality ?? ''}, ${placemark.administrativeArea ?? ''}, ${placemark.country ?? ''}, ${placemark.postalCode ?? ''}'
                                  .replaceAll(RegExp(r'\s+,'), ',')
                                  .trim();
                        });
                      }

                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          CustomTextField(
                            enabled: hasLocationError ||
                                hasCapturedLocation ||
                                context
                                    .read<CameraProvider>()
                                    .cameraImages
                                    .isEmpty,
                            hintText: hasLocationError
                                ? 'Enter location manually'
                                : AppStrings.addLocation,
                            keyboardType: TextInputType.text,
                            fillColors: Colors.grey[100],
                            editingController: _postTreasureController.location,
                            validation: FormValidators.validateTreasureLocation(
                                _postTreasureController.location.text),
                          ),
                          if (hasLocationError)
                            Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: AppColors.error.withAlpha(20),
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: AppColors.error.withAlpha(80),
                                  ),
                                ),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Icon(Icons.error_outline,
                                        color: AppColors.error, size: 20),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        '${permissions.photoLocationError}\nYou can add the location manually below.',
                                        style: AppTextStyles.bodySmall.copyWith(
                                          color: AppColors.error,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                  Text(
                    AppStrings.addPhotos,
                    style: AppTextStyles.bodySmall,
                  ),
                  Consumer<CameraProvider>(
                    builder: (context, camera, child) {
                      if (camera.cameraImages.isNotEmpty &&
                          !_locationResolutionStarted) {
                        WidgetsBinding.instance.addPostFrameCallback((_) {
                          _resolveLocationAfterPhoto();
                        });
                      }
                      return Row(
                        spacing: 10,
                        children: [
                          if (camera.cameraImages.isNotEmpty)
                            Expanded(
                              child: SizedBox(
                                height: 150,
                                child: GridView.builder(
                                  gridDelegate:
                                      SliverGridDelegateWithMaxCrossAxisExtent(
                                          maxCrossAxisExtent: 120,
                                          crossAxisSpacing: 10),
                                  scrollDirection: Axis.horizontal,
                                  itemCount: camera.cameraImages.length,
                                  itemBuilder: (context, index) => Padding(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 6),
                                    child: Stack(
                                      alignment: Alignment.topRight,
                                      children: [
                                        Container(
                                            decoration: BoxDecoration(
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                            ),
                                            clipBehavior: Clip.antiAlias,
                                            child: Image.file(
                                              File(camera
                                                  .cameraImages[index].path),
                                              width: 150,
                                              height: 150,
                                              fit: BoxFit.cover,
                                            )),
                                        GestureDetector(
                                          // InkWell works too, but GestureDetector is lighter for simple icons
                                          onTap: () {
                                            camera.removeImage(index);
                                            _locationResolutionStarted = false;
                                            context
                                                .read<AppPermissions>()
                                                .clearPhotoCaptureLocation();
                                          },
                                          child: Container(
                                            margin: const EdgeInsets.all(4),
                                            decoration: const BoxDecoration(
                                              color: Color(0xffE4E4E4),
                                              shape: BoxShape.circle,
                                            ),
                                            child: const Icon(Icons.close,
                                                size: 16),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          Expanded(
                            child: GoToCamera(onWidgetTap: () async {
                              await AnalyticsService.logEvent(
                                  'treasure_properties_dialog');
                              final result = await showDialog(
                                barrierDismissible: true,
                                context: context,
                                builder: (context) => TreasureProperties(),
                              );
                              if (result == true) {
                                await AnalyticsService.logEvent(
                                    'go_to_camera_view');
                                context.push(Routes.cameraView);
                              }
                            }),
                          ),
                        ],
                      );
                    },
                  ),
                  Consumer2<AppPermissions, ApiProvider>(
                    builder: (context, permission, apiProvider, child) =>
                        CustomBtn(
                      text: AppStrings.next,
                      onBtnTap: () async {
                        if (permission.isPhotoLocationLoading) return;
                        if (permission.photoLocationError != null &&
                            permission.photoCapturePosition == null) {
                          final resolved =
                              await permission.setManualPhotoLocation(
                                  _postTreasureController.location.text);
                          if (!resolved) return;
                        }
                        if (_formKey.currentState!.validate()) {
                          treasurePostModel.location ??= Location();
                          treasurePostModel.photos ??= [];

                          treasurePostModel.location?.coordinates = [
                            permission.photoCapturePosition?.longitude ?? 0.0,
                            permission.photoCapturePosition?.latitude ?? 0.0,
                          ];

                          final capturePlacemark =
                              permission.photoCapturePlacemark;
                          if (capturePlacemark != null) {
                            _postTreasureController.location.text =
                                '${capturePlacemark.street ?? ''} ${capturePlacemark.subLocality ?? ''}, ${capturePlacemark.locality ?? ''}, ${capturePlacemark.administrativeArea ?? ''}, ${capturePlacemark.country ?? ''}, ${capturePlacemark.postalCode ?? ''}'
                                    .replaceAll(RegExp(r'\s+,'), ',')
                                    .trim();
                          }

                          treasurePostModel.location!.address =
                              _postTreasureController.location.text;
                          treasurePostModel.title =
                              _postTreasureController.title.text;
                          final allImages = await apiProvider.getImageUrls(
                              context.read<CameraProvider>().cameraImages,
                              'treasures',
                              context.read<PreferencesProvider>().accessToken ??
                                  '');
                          treasurePostModel.photos = allImages;
                          log(longitude.toString());
                          log(latitude.toString());
                          if (allImages.isNotEmpty) {
                            context.push(Routes.itemDetails,
                                extra: treasurePostModel);
                          } else {
                            CustomSnackbar().showSnackbar(
                              SnackBarEnums.failed,
                              apiProvider.responseTxt,
                              context,
                            );
                          }
                        }
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
          Consumer<AppPermissions>(
            builder: (context, permissions, child) {
              if (!permissions.isPhotoLocationLoading) {
                return const SizedBox.shrink();
              }
              return Positioned.fill(
                child: AbsorbPointer(
                  absorbing: true,
                  child: Container(
                    color: AppColors.light.withAlpha(220),
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const LoaderWidget(),
                          const SizedBox(height: 16),
                          Text(
                            'Fetching your location…',
                            style: AppTextStyles.bodyMedium.copyWith(
                              color: AppColors.dark,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
          Consumer<ApiProvider>(
            builder: (context, apis, child) => apis.isLoading
                ? Positioned.fill(
                    child: AbsorbPointer(
                      absorbing: true,
                      child: Container(
                        color: AppColors.light.withAlpha(220),
                        child: const Center(child: LoaderWidget()),
                      ),
                    ),
                  )
                : const SizedBox.shrink(),
          ),
          Consumer<AppPermissions>(
            builder: (context, permissions, child) =>
                !permissions.isLocationAllowed
                    ? Align(
                        alignment: Alignment.bottomCenter,
                        child: PermissionEnableComponent())
                    : SizedBox.shrink(),
          ),
        ],
      ),
    );
  }
}
