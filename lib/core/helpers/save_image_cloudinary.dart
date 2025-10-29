import 'package:dio/dio.dart';

Future<String> uploadImageToCloudinary(String imagePath) async {
  const cloudName = "dxrgrjjcy";
  const uploadPreset = "sounds";

  final dio = Dio();

  final formData = FormData.fromMap({
    'file': await MultipartFile.fromFile(imagePath),
    'upload_preset': uploadPreset,
  });

  final response = await dio.post(
    "https://api.cloudinary.com/v1_1/$cloudName/image/upload",
    data: formData,
  );

  if (response.statusCode != 200 && response.statusCode != 201) {
    throw Exception("Cloudinary upload failed");
  }

  return response.data['secure_url'];
}
