import 'package:flutter/foundation.dart';
import 'package:photo_manager/photo_manager.dart';
import 'dart:typed_data';

class GalleryProvider extends ChangeNotifier {
  List<AssetEntity> images = [];
  List<AssetEntity> selectedImages = [];
  bool isLoading = true;
  bool isMoreLoading = false;
  int currentPage = 0;
  final int pageSize = 50;

  Future<void> loadImages() async {
    if (!isLoading) isLoading = true;
    final albums = await PhotoManager.getAssetPathList(
      onlyAll: true,
      type: RequestType.image,
    );

    final media = await albums[0].getAssetListPaged(
      page: currentPage,
      size: pageSize,
    );

    images.addAll(media);
    isLoading = false;
    notifyListeners();
  }

  Future<void> loadMoreImages() async {
    if (isMoreLoading) return;
    isMoreLoading = true;
    notifyListeners();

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
    isMoreLoading = false;
    notifyListeners();
  }

  void toggleSelection(AssetEntity image) {
    if (selectedImages.contains(image)) {
      selectedImages.remove(image);
    } else {
      selectedImages.add(image);
    }
    notifyListeners();
  }

  void clearSelection() {
    selectedImages.clear();
    notifyListeners();
  }
}