import '../../medical_claims/models/ocr_bill_data.dart';

class MlKitOcrService {
  MlKitOcrService();

  Future<OcrBillData> processBillImage(String filePath) async {
    return OcrBillData(localImagePath: filePath);
  }

  void dispose() {}
}
