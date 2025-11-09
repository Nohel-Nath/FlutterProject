import 'package:get/get.dart';
import 'package:photo_manager/photo_manager.dart';

class GalleryController extends GetxController {
  var images = <AssetEntity>[].obs;
  var selectedImages = <AssetEntity>[].obs;
  var isLoading = true.obs;
  var isMoreLoading = false.obs;
  int currentPage = 0;
  final int pageSize = 50;

  Future<void> loadImages() async {
    if (!isLoading.value) isLoading.value = true;
    final albums = await PhotoManager.getAssetPathList(
      onlyAll: true,
      type: RequestType.image,
    );

    final media = await albums[0].getAssetListPaged(
      page: currentPage,
      size: pageSize,
    );

    images.addAll(media);
    isLoading.value = false;
  }

  Future<void> loadMoreImages() async {
    if (isMoreLoading.value) return;
    isMoreLoading.value = true;

    currentPage++;
    final albums = await PhotoManager.getAssetPathList(
      onlyAll: true,
      type: RequestType.image,
    );

    final media = await albums[0].getAssetListPaged(
      page: currentPage,
      size: pageSize,
    );

    images.addAll(media);
    isMoreLoading.value = false;
  }

  void toggleSelection(AssetEntity image) {
    if (selectedImages.contains(image)) {
      selectedImages.remove(image);
    } else {
      selectedImages.add(image);
    }
  }

  void clearSelection() => selectedImages.clear();
}
