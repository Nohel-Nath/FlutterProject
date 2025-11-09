import 'package:get/get.dart';

class SelectedImagesController extends GetxController {
  var selectedPaths = <String>[].obs;

  void setSelectedPaths(List<String> paths) {
    selectedPaths.assignAll(paths);
  }

  void clear() => selectedPaths.clear();
}
