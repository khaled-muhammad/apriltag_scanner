import 'package:flutter/material.dart';
import 'package:apriltag_scanner/apriltag_scanner.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'AprilTag Scanner Example',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        useMaterial3: true,
      ),
      home: const ScannerScreen(),
    );
  }
}

class ScannerScreen extends StatefulWidget {
  const ScannerScreen({super.key});

  @override
  State<ScannerScreen> createState() => _ScannerScreenState();
}

class _ScannerScreenState extends State<ScannerScreen> {
  final _scanner = ApriltagScanner();
  List<MarkerDetection> _detections = [];
  bool _scanning = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _scanner.detections.listen((markers) {
      if (mounted) {
        setState(() => _detections = markers);
      }
    });
  }

  Future<void> _toggleScanning() async {
    if (_scanning) {
      await _scanner.stopScanner();
      setState(() {
        _scanning = false;
        _detections = [];
        _error = null;
      });
    } else {
      setState(() {
        _error = null;
        _scanning = true;
      });
      try {
        await _scanner.startScanner();
        if (mounted) setState(() => _scanning = true);
      } catch (e) {
        if (mounted) {
          setState(() {
            _scanning = false;
            _error = e.toString();
          });
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('AprilTag Scanner'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Camera preview area
          Expanded(
            flex: 3,
            child: _scanning
                ? const ClipRect(child: ApriltagScannerPreview())
                : Container(
                    color: Colors.black87,
                    child: const Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.videocam_off,
                            size: 64,
                            color: Colors.white38,
                          ),
                          SizedBox(height: 12),
                          Text(
                            'Camera preview will appear here',
                            style: TextStyle(color: Colors.white38),
                          ),
                        ],
                      ),
                    ),
                  ),
          ),

          // Controls + detections
          Expanded(
            flex: 2,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  FilledButton.icon(
                    onPressed: _toggleScanning,
                    icon: Icon(_scanning ? Icons.stop : Icons.play_arrow),
                    label: Text(_scanning ? 'Stop Scanner' : 'Start Scanner'),
                  ),
                  if (_error != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Text(
                        _error!,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ),
                  const SizedBox(height: 12),
                  Text(
                    'Detections (${_detections.length})',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  Expanded(
                    child: ListView.builder(
                      itemCount: _detections.length,
                      itemBuilder: (context, i) {
                        final m = _detections[i];
                        return Card(
                          child: ListTile(
                            title: Text('Student ${m.id} → ${m.answer}'),
                            subtitle: Text(
                              'rotation: ${m.rotation.toStringAsFixed(1)}°, '
                              'confidence: ${(m.confidence * 100).toStringAsFixed(0)}%',
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
