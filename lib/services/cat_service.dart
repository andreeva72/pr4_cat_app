import 'package:dio/dio.dart';
import 'package:get_it/get_it.dart';

final service = GetIt.instance;

class CatService {
  Future<List<Map<String, dynamic>>> fetchCats(String name) async {
    try {
      final response = await service<Dio>().get<List<dynamic>>(
        'cats',
        queryParameters: {'name': name.trim()},
      );
      return (response.data ?? [])
          .map((cat) => Map<String, dynamic>.from(cat as Map))
          .toList();
    } on DioException catch (e) {
      if (e.error is String) throw CatException(e.error as String);
      final status = e.response?.statusCode;
      if (status == 401 || status == 403) {
        throw const CatException(
          'API отклонил доступ. Проверьте ключ и доступность Cats API в своём аккаунте.',
        );
      }
      if (status == 429) {
        throw const CatException('Лимит запросов исчерпан. Попробуйте позже.');
      }
      if (status != null) {
        throw CatException(
          'Ошибка сервера ($status). Попробуйте повторить поиск.',
        );
      }
      throw const CatException(
        'Нет ответа от сервера. Проверьте интернет и повторите поиск.',
      );
    } catch (_) {
      throw const CatException('Не удалось прочитать ответ сервера.');
    }
  }
}

class CatException implements Exception {
  const CatException(this.message);
  final String message;
}
