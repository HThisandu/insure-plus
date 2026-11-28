import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../medical_claims/models/ocr_bill_data.dart';
import '../services/mlkit_ocr_service.dart';
import 'ocr_bill_review_screen.dart';

class OcrBillScannerFlow {
  const OcrBillScannerFlow();

  static bool get _supportsOnDeviceMlKit =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  static Future<OcrBillData?> startOcrFlow(BuildContext context) async {
    final imagePicker = ImagePicker();

    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (!kIsWeb)
                ListTile(
                  leading: const Icon(Icons.camera_alt_outlined),
                  title: const Text('Take Photo with Camera'),
                  onTap: () =>
                      Navigator.of(sheetContext).pop(ImageSource.camera),
                ),
              ListTile(
                leading: const Icon(Icons.photo_library_outlined),
                title: const Text('Choose from Gallery'),
                onTap: () =>
                    Navigator.of(sheetContext).pop(ImageSource.gallery),
              ),
            ],
          ),
        ),
      ),
    );

    if (source == null) return null;

    final picked = await imagePicker.pickImage(
      source: source,
      imageQuality: 90,
      maxWidth: 2048,
    );

    if (picked == null || !context.mounted) return null;

    final bytes = await picked.readAsBytes();
    if (!context.mounted) return null;

    OcrBillData extractedData;

    if (_supportsOnDeviceMlKit) {
      showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (_) => const Center(
          child: Card(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text(
                    'Scanning Medical Bill...',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Extracting bill number, date, amount, and hospital...',
                    style: TextStyle(fontSize: 12),
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      final ocrService = MlKitOcrService();
      try {
        final parsed = await ocrService.processBillImage(picked.path);
        extractedData = OcrBillData(
          hospitalName: parsed.hospitalName,
          billNumber: parsed.billNumber,
          billDate: parsed.billDate,
          amount: parsed.amount,
          localImagePath: picked.path,
          rawText: parsed.rawText,
          imageBytes: bytes,
          fileName: picked.name,
        );
      } catch (e) {
        if (context.mounted) {
          Navigator.of(context, rootNavigator: true).pop();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Failed to read image with OCR: $e')),
          );
        }
        ocrService.dispose();
        return null;
      } finally {
        ocrService.dispose();
      }

      if (!context.mounted) return null;
      Navigator.of(context, rootNavigator: true).pop();
    } else {
      // Web / desktop fallback: open review screen with selected receipt image
      extractedData = OcrBillData(
        localImagePath: picked.path,
        imageBytes: bytes,
        fileName: picked.name,
        rawText:
            'On-device Google ML Kit runs natively on Android & iOS. Verify or enter bill fields below.',
      );
    }

    return Navigator.of(context).push<OcrBillData>(
      MaterialPageRoute(
        builder: (_) => OcrBillReviewScreen(
          initialData: extractedData,
          onRetake: () {
            Navigator.of(context).pop();
            startOcrFlow(context);
          },
        ),
      ),
    );
  }
}
