import 'package:flutter/foundation.dart';

class SelectedImagesProvider extends ChangeNotifier {
  List<String> _selectedPaths = [];

  List<String> get selectedPaths => _selectedPaths;

  void setSelectedPaths(List<String> paths) {
    _selectedPaths = paths;
    notifyListeners(); // UI update করবে
  }

  void clear() {
    _selectedPaths = [];
    notifyListeners();
  }
}