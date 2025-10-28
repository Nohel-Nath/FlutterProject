import 'dart:io';

import 'package:flutter/material.dart';
import 'dart:typed_data';
import 'dart:ui';
import 'package:photo_manager/photo_manager.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Custom Gallery 4x4',
      theme: ThemeData(primarySwatch: Colors.teal),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  Future<void> _requestPermissionAndOpenGallery(BuildContext context) async {
    final PermissionState ps = await PhotoManager.requestPermissionExtend();

    if (ps.isAuth) {
      // ✅ Permission granted → go to gallery page
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => const CustomGalleryPage()),
      );
    } else {
      // ❌ Permission denied → open settings
      PhotoManager.openSetting();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text(''),
        centerTitle: false,
        backgroundColor: Colors.white,
      ),
      body: Center(
        child: SingleChildScrollView(
          child: Column(
            children: [
              // --- ImageView equivalent ---
              Container(
                width: 123,
                height: 149,
                decoration: const BoxDecoration(
                  image: DecorationImage(
                    image: AssetImage('assets/image.png'),
                    // same as @drawable/image
                    fit: BoxFit.cover,
                  ),
                ),
              ),

              // --- "Require Permission" text ---
              const Text(
                'Require Permission',
                style: TextStyle(
                  fontSize: 20,
                  color: Color(0xFF212020),
                  fontWeight: FontWeight.w500,
                ),
              ),

              const SizedBox(height: 8),

              // --- Description text ---
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 50),
                child: Text(
                  'To show your black and white photos we just need your folder permission. '
                  'We promise, we don’t take your photos.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 14, color: Color(0xFF676767)),
                ),
              ),

              const SizedBox(height: 40),

              // --- Grant Access button (replaces Pick Images) ---
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 40),
                child: SizedBox(
                  width: double.infinity,
                  height: 47,
                  child: ElevatedButton(
                    onPressed: () => _requestPermissionAndOpenGallery(context),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF66FFB6),
                      foregroundColor: Colors.black,
                      textStyle: const TextStyle(fontSize: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: const Text('Grant Access'),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class CustomGalleryPage extends StatefulWidget {
  const CustomGalleryPage({super.key});

  @override
  State<CustomGalleryPage> createState() => _CustomGalleryPageState();
}

class _CustomGalleryPageState extends State<CustomGalleryPage> {
  List<AssetEntity> _images = [];
  List<AssetEntity> _selectedImages = [];
  bool _isLoading = true;
  bool _isMoreLoading = false;
  int _currentPage = 0;
  final int _pageSize = 50;
  late ScrollController _scrollController;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController()..addListener(_scrollListener);
    _loadImages();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  // প্রথমবার load করার জন্য
  Future<void> _loadImages() async {
    final albums = await PhotoManager.getAssetPathList(
      onlyAll: true,
      type: RequestType.image,
    );

    final media = await albums[0].getAssetListPaged(
      page: _currentPage,
      size: _pageSize,
    );

    setState(() {
      _images.addAll(media);
      _isLoading = false;
    });
  }

  // scroll listener
  void _scrollListener() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      _loadMoreImages();
    }
  }

  // lazy load
  Future<void> _loadMoreImages() async {
    if (_isMoreLoading) return;
    setState(() => _isMoreLoading = true);

    _currentPage++;

    final albums = await PhotoManager.getAssetPathList(
      onlyAll: true,
      type: RequestType.image,
    );

    final media = await albums[0].getAssetListPaged(
      page: _currentPage,
      size: _pageSize,
    );

    setState(() {
      _images.addAll(media);
      _isMoreLoading = false;
    });
  }

  void _toggleSelection(AssetEntity image) {
    setState(() {
      if (_selectedImages.contains(image)) {
        _selectedImages.remove(image);
      } else {
        _selectedImages.add(image);
      }
    });
  }

  void _onDonePressed() async {
    final paths = <String>[];
    for (var img in _selectedImages) {
      final file = await img.file;
      if (file != null) paths.add(file.path);
    }

    if (!mounted) return;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => SelectedImagesPage(selectedPaths: paths),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text("Photos", style: TextStyle(color: Colors.black)),
        backgroundColor: Colors.white,
        centerTitle: true,
        iconTheme: const IconThemeData(color: Colors.black),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Stack(
              children: [
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: GridView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.all(4),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 4,
                          crossAxisSpacing: 4,
                          mainAxisSpacing: 4,
                        ),
                    itemCount: _images.length,
                    itemBuilder: (context, index) {
                      final image = _images[index];
                      final isSelected = _selectedImages.contains(image);

                      return FutureBuilder<Uint8List?>(
                        future: image.thumbnailDataWithSize(
                          const ThumbnailSize(200, 200),
                        ),
                        builder: (context, snapshot) {
                          final bytes = snapshot.data;
                          if (bytes == null) {
                            return Container(color: Colors.grey[300]);
                          }

                          return GestureDetector(
                            onTap: () => _toggleSelection(image),
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(6),
                                  child: Image.memory(bytes, fit: BoxFit.cover),
                                ),
                                if (isSelected)
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(6),
                                    child: BackdropFilter(
                                      filter: ImageFilter.blur(
                                        sigmaX: 2,
                                        sigmaY: 2,
                                      ),
                                      child: Container(
                                        color: Colors.black26,
                                        alignment: Alignment.center,
                                        child: const Icon(
                                          Icons.check_circle,
                                          color: Colors.tealAccent,
                                          size: 30,
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),

                Align(
                  alignment: Alignment.bottomCenter,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 33.0,
                      vertical: 40.0,
                    ),
                    child: ElevatedButton(
                      onPressed: _selectedImages.isEmpty
                          ? null
                          : _onDonePressed,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _selectedImages.isEmpty
                            ? Colors.grey[500]
                            : const Color(0xFF65FF81),
                        foregroundColor: Colors.black,
                        textStyle: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                        minimumSize: const Size(double.infinity, 50),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(44),
                        ),
                      ),
                      child: const Text("Download"),
                    ),
                  ),
                ),
                if (_isMoreLoading)
                  Positioned(
                    bottom: 100,
                    left: 0,
                    right: 0,
                    child: Center(
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.black54,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const CircularProgressIndicator(
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
    );
  }
}

class SelectedImagesPage extends StatelessWidget {
  final List<String> selectedPaths;

  const SelectedImagesPage({super.key, required this.selectedPaths});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text("Selected Images"),
        //automaticallyImplyLeading: false,
        backgroundColor: Colors.white,
        centerTitle: true,
      ),
      body: selectedPaths.isEmpty
          ? const Center(child: Text("No images selected"))
          : GridView.builder(
              padding: const EdgeInsets.all(6),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3, // ✅ 3×3 grid
                crossAxisSpacing: 6,
                mainAxisSpacing: 6,
              ),
              itemCount: selectedPaths.length,
              itemBuilder: (context, index) {
                final path = selectedPaths[index];
                return ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.file(File(path), fit: BoxFit.cover),
                );
              },
            ),
    );
  }
}
