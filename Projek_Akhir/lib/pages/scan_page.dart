import 'dart:typed_data';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'scan_result_page.dart';

class ScanPage extends StatefulWidget {
  const ScanPage({super.key});

  @override
  State<ScanPage> createState() => _ScanPageState();
}

class _ScanPageState extends State<ScanPage> {
  Uint8List? imageBytes;
  bool isLoading = false;
  final ImagePicker _picker = ImagePicker();

  // Send to Server
  Future<Map<String, dynamic>> sendToServer(Uint8List bytes) async {
    try {
      final urls = [
        "http://127.0.0.1:8000/api/predict-image/", // Ganti IP kamu
        "http://10.0.2.2:8000/api/predict-image/", // Android Emulator
      ];

      for (var url in urls) {
        try {
          final uri = Uri.parse(url);
          final request = http.MultipartRequest("POST", uri);
          request.files.add(
            http.MultipartFile.fromBytes('image', bytes, filename: "upload.jpg"),
          );

          final response = await request.send().timeout(Duration(seconds: 30));
          final resBody = await response.stream.bytesToString();

          if (response.statusCode == 200) {
            final json = jsonDecode(resBody);
            return {
              'success': true,
              'prediction': json["prediction"] is Map 
                  ? json["prediction"]["prediction"] 
                  : json["prediction"],
            };
          }
        } catch (e) {
          continue;
        }
      }
      return {'success': false, 'error': 'Tidak bisa terhubung ke server'};
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  // Pick/Take Image
  Future<void> pickImage(ImageSource source) async {
    if (isLoading) return;

    try {
      final XFile? image = await _picker.pickImage(
        source: source,
        imageQuality: 85,
      );

      if (image == null) {
        _showSnackBar("Tidak ada gambar yang dipilih", Colors.red);
        return;
      }

      setState(() => isLoading = true);
      final bytes = await image.readAsBytes();
      setState(() => imageBytes = bytes);

      final result = await sendToServer(bytes);
      setState(() => isLoading = false);

      if (result['success'] == true) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ScanResultPage(
              imageBytes: bytes,
              hasil: result['prediction'],
            ),
          ),
        );
      } else {
        _showSnackBar(result['error'], Colors.red);
      }
    } catch (e) {
      setState(() => isLoading = false);
      _showSnackBar("Error: $e", Colors.red);
    }
  }

  void _showSnackBar(String message, Color color) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: color),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Color(0xFFFFF9E6),
      appBar: AppBar(
        title: Text("Scan Pisang", style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.amber[800],
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Stack(
        children: [
          SingleChildScrollView(
            padding: EdgeInsets.all(20),
            child: Column(
              children: [
                // Info Box
                _buildInfoBox(),
                SizedBox(height: 24),

                // Preview Image
                if (imageBytes != null && !isLoading) _buildPreview(),

                // Buttons
                _buildButton(
                  icon: Icons.upload_file,
                  label: imageBytes == null ? 'Pilih dari Galeri' : 'Pilih Lain',
                  onPressed: () => pickImage(ImageSource.gallery),
                  isPrimary: true,
                ),
                SizedBox(height: 16),
                _buildButton(
                  icon: Icons.camera_alt,
                  label: 'Ambil Foto',
                  onPressed: () => pickImage(ImageSource.camera),
                  isPrimary: false,
                ),
                SizedBox(height: 32),

                // Tips
                _buildTips(),
              ],
            ),
          ),

          // Loading
          if (isLoading) _buildLoading(),
        ],
      ),
    );
  }

  Widget _buildInfoBox() {
    return Container(
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.amber[50],
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.amber[200]!),
      ),
      child: Row(
        children: [
          Icon(Icons.info_outline, color: Colors.amber[800]),
          SizedBox(width: 12),
          Expanded(
            child: Text(
              'Upload foto pisang untuk identifikasi tingkat kematangan',
              style: TextStyle(color: Colors.amber[900], fontSize: 14),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPreview() {
    return Container(
      height: 250,
      margin: EdgeInsets.only(bottom: 24),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 10)],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.memory(imageBytes!, fit: BoxFit.cover),
            Positioned(
              bottom: 12,
              right: 12,
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.check_circle, color: Colors.green, size: 16),
                    SizedBox(width: 6),
                    Text('Siap', style: TextStyle(fontWeight: FontWeight.bold)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildButton({
    required IconData icon,
    required String label,
    required VoidCallback onPressed,
    required bool isPrimary,
  }) {
    return SizedBox(
      width: double.infinity,
      child: isPrimary
          ? ElevatedButton.icon(
              onPressed: isLoading ? null : onPressed,
              icon: Icon(icon, size: 24),
              label: Padding(
                padding: EdgeInsets.symmetric(vertical: 18),
                child: Text(label, style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.amber[700],
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
            )
          : OutlinedButton.icon(
              onPressed: isLoading ? null : onPressed,
              icon: Icon(icon, size: 24),
              label: Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Text(label, style: TextStyle(fontSize: 16)),
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.amber[800],
                side: BorderSide(color: Colors.amber[700]!, width: 2),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
            ),
    );
  }

  Widget _buildTips() {
    final tips = [
      'Pastikan pencahayaan cukup',
      'Foto pisang secara utuh',
      'Hindari background ramai',
      'Pastikan fokus tajam',
    ];

    return Container(
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 8)],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.lightbulb_outline, color: Colors.amber[700]),
              SizedBox(width: 8),
              Text('Tips Foto yang Baik', style: TextStyle(fontWeight: FontWeight.bold)),
            ],
          ),
          SizedBox(height: 12),
          ...tips.map((tip) => Padding(
                padding: EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    Icon(Icons.check_circle, color: Colors.green, size: 16),
                    SizedBox(width: 8),
                    Expanded(child: Text(tip, style: TextStyle(fontSize: 14))),
                  ],
                ),
              )),
        ],
      ),
    );
  }

  Widget _buildLoading() {
    return Container(
      color: Colors.black87,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(color: Colors.amber[300]),
            SizedBox(height: 24),
            Text(
              "Menganalisis gambar...",
              style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }
}