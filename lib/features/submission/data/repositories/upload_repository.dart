abstract class UploadRepository {
  Future<String> uploadImage(String filePath);
}

class FakeUploadRepository implements UploadRepository {
  @override
  Future<String> uploadImage(String filePath) async {
    await Future<void>.delayed(const Duration(milliseconds: 500));
    return 'https://images.example.com/mock_image.jpg';
  }
}
