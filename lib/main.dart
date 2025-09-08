import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:url_launcher/url_launcher.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const BarcodeCompareApp());
}

class BarcodeCompareApp extends StatelessWidget {
  const BarcodeCompareApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Skener zezula produktů',
      theme: ThemeData.dark(),
      home: const BarcodeScannerPage(),
    );
  }
}

class BarcodeScannerPage extends StatefulWidget {
  const BarcodeScannerPage({super.key});

  @override
  State<BarcodeScannerPage> createState() => _BarcodeScannerPageState();
}

class _BarcodeScannerPageState extends State<BarcodeScannerPage> {
  String? firstCode;
  String? secondCode;
  String? result;
  DateTime? lastScan;
  final AudioPlayer _player = AudioPlayer();

  Future<void> _playSound(bool success) async {
    try {
      await _player.stop();
      await _player.play(AssetSource(success ? 'success.mp3' : 'fail.mp3'));
    } catch (e) {
      print('Chyba při přehrávání zvuku: $e');
    }
  }

  void _onDetect(BarcodeCapture capture) {
    final now = DateTime.now();

    // Debounce – čekej 1500 ms
    if (lastScan != null && now.difference(lastScan!).inMilliseconds < 1500) {
      return;
    }
    lastScan = now;

    final List<Barcode> barcodes = capture.barcodes;
    if (barcodes.isEmpty) return;

    final String code = barcodes.first.rawValue ?? "";

    setState(() {
      if (firstCode == null) {
        firstCode = code;
        result = "První kód: $code";
      } else if (secondCode == null) {
        secondCode = code;
        if (firstCode == secondCode) {
          result = "✅ Shodné!";
          _playSound(true);
        } else {
          result = "❌ Neshodné!";
          _playSound(false);
        }

        showDialog(
          context: context,
          builder: (_) => AlertDialog(
            title: Text(firstCode == secondCode ? "✅ Shodné!" : "❌ Neshodné!"),
            content: Text("První kód: $firstCode\nDruhý kód: $secondCode"),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.of(context).pop();
                  resetOrTryAgain();
                },
                child: const Text("OK"),
              ),
            ],
          ),
        );
      }
    });
  }

  void resetOrTryAgain() {
    if (firstCode == secondCode) {
      // Reset po 2 vteřinách, aby se dalo pokračovat
      Future.delayed(const Duration(seconds: 2), () {
        setState(() {
          firstCode = null;
          secondCode = null;
          result = "Naskenuj první kód";
        });
      });
    } else {
      // Ponech první kód, aby uživatel mohl zkusit znovu druhý
      secondCode = null;
      result = "Naskenuj druhý kód znovu";
    }
  }

  void findProduct() async {
    String url = 'https://www.snowboard-zezula.cz/vyhledavani?s=$firstCode';

    try {
      final Uri uri = Uri.parse(url);

      if (await canLaunchUrl(uri)) {
        await launchUrl(
          uri,
          mode: LaunchMode.inAppWebView,
          webViewConfiguration: const WebViewConfiguration(
            enableJavaScript: true,
          ),
        );
      } else {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Nelze otevřít: $url')));
      }
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Chyba: $e')));
    }
  }

  void cancelScan() {
    setState(() {
      firstCode = null;
      secondCode = null;
      result = "Naskenuj první kód";
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Skener zezula produktů")),
      body: Stack(
        children: [
          MobileScanner(
            scanWindow: Rect.fromLTWH(
              MediaQuery.of(context).size.width * 0.1, // odsazení zleva
              MediaQuery.of(context).size.height * 0.3, // odsazení shora
              MediaQuery.of(context).size.width * 0.8, // šířka
              MediaQuery.of(context).size.height * 0.2, // výška
            ),
            onDetect: _onDetect,
          ),

          Center(
            child: Container(
              width: MediaQuery.of(context).size.width * 0.8,
              height: MediaQuery.of(context).size.height * 0.2,
              decoration: BoxDecoration(
                border: Border.all(color: Colors.green, width: 3),
                color: Colors.transparent,
              ),
            ),
          ),

          if (firstCode != null && secondCode == null)
            Align(
              alignment: Alignment.lerp(
                Alignment.center,
                Alignment.bottomCenter,
                0.5,
              )!,
              child: Container(
                margin: const EdgeInsets.only(top: 16),
                width: MediaQuery.of(context).size.width * 0.6,
                // color: Colors.black54,
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.black,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: GestureDetector(
                    onTap: () => findProduct(),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,

                      children: [
                        const Text(
                          "Najít produkt ",
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        Icon(Icons.find_in_page, size: 48, color: Colors.white),
                      ],
                    ),
                  ),
                ),
              ),
            ),

          if (firstCode != null && secondCode == null)
            Align(
              alignment: Alignment.topRight,
              child: IconButton(
                icon: const Icon(Icons.cancel, size: 50, color: Colors.red),
                onPressed: () => cancelScan(),
              ),
            ),

          Align(
            alignment: Alignment.bottomCenter,
            child: Container(
              color: Colors.black54,
              padding: const EdgeInsets.all(16),
              child: Text(
                result ?? "Naskenuj první kód",
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
