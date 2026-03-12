import 'dart:io';
import 'package:firebase_storage/firebase_storage.dart';

class StorageService {
  final FirebaseStorage _storage = FirebaseStorage.instance;

  Future<String> uploadFotoAssistida(String assistidaId, File file) async {
    final nomeArquivo =
        '$assistidaId-${DateTime.now().millisecondsSinceEpoch}.jpg';

    final ref = _storage
        .ref()
        .child('assistidas')
        .child(nomeArquivo);

    final taskSnapshot = await ref.putFile(file);
    return await taskSnapshot.ref.getDownloadURL();
  }

  Future<String> uploadFotoAutor(String autorId, File file) async {
    final nomeArquivo =
        '$autorId-${DateTime.now().millisecondsSinceEpoch}.jpg';

    final ref = _storage
        .ref()
        .child('autores')
        .child(nomeArquivo);

    final taskSnapshot = await ref.putFile(file);
    return await taskSnapshot.ref.getDownloadURL();
  }

  /// Deleta um arquivo no Storage a partir da URL gravada no Firestore.
  Future<void> deletarArquivoPorUrl(String url) async {
    try {
      final ref = _storage.refFromURL(url);
      await ref.delete();
    } catch (_) {
      // Em produção você pode logar o erro. Aqui ignoramos para não travar a exclusão.
    }
  }
}
