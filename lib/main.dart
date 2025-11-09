import 'dart:io';
import 'package:flutter/material.dart';
import 'dart:typed_data';
import 'dart:ui';
import 'package:photo_manager/photo_manager.dart';
import 'package:provider/provider.dart';
import 'gallery_provider.dart';
import 'selected_image_provider.dart';

void main() {
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => GalleryProvider()),
        ChangeNotifierProvider(create: (_) => SelectedImagesProvider()),
      ],
      child: const MyApp(),
    ),
  );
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
  late ScrollController _scrollController;

  @override
  void initState() {
    super.initState();
    final provider = context.read<GalleryProvider>();
    provider.loadImages();

    _scrollController = ScrollController()
      ..addListener(() {
        if (_scrollController.position.pixels >=
            _scrollController.position.maxScrollExtent - 200) {
          provider.loadMoreImages();
        }
      });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _onDonePressed(BuildContext context) async {
    final provider = context.read<GalleryProvider>();
    final paths = <String>[];
    for (var img in provider.selectedImages) {
      final file = await img.file;
      if (file != null) paths.add(file.path);
    }

    final selectedProvider = context.read<SelectedImagesProvider>();
    selectedProvider.setSelectedPaths(paths);

    if (!mounted) return;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => SelectedImagesPage(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<GalleryProvider>();

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text("Photos", style: TextStyle(color: Colors.black)),
        backgroundColor: Colors.white,
        centerTitle: true,
        iconTheme: const IconThemeData(color: Colors.black),
      ),
      body: provider.isLoading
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
              itemCount: provider.images.length,
              itemBuilder: (context, index) {
                final image = provider.images[index];
                final isSelected =
                provider.selectedImages.contains(image);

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
                      onTap: () => provider.toggleSelection(image),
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
                onPressed: provider.selectedImages.isEmpty
                    ? null
                    : () => _onDonePressed(context),
                style: ElevatedButton.styleFrom(
                  backgroundColor: provider.selectedImages.isEmpty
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
          if (provider.isMoreLoading)
            const Positioned(
              bottom: 100,
              left: 0,
              right: 0,
              child: Center(
                child: CircularProgressIndicator(color: Colors.black),
              ),
            ),
        ],
      ),
    );
  }
}

class SelectedImagesPage extends StatelessWidget {

  const SelectedImagesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<SelectedImagesProvider>();
    final selectedPaths = provider.selectedPaths;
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
