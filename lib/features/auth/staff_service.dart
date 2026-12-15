import 'package:supabase_flutter/supabase_flutter.dart';

class StaffService {
  final SupabaseClient _client = Supabase.instance.client;

  Future<Map<String, dynamic>> createCashier({
    required String fullName,
    required String email,
    required String password,
  }) async {
    try {
      final response = await _client.functions.invoke(
        'create-cashier',
        body: {
          'full_name': fullName.trim(),
          'email': email.trim(),
          'password': password,
        },
      );

      if (response.data is! Map) {
        throw Exception('Unexpected server response.');
      }

      final result = Map<String, dynamic>.from(response.data as Map);

      if (result['success'] != true) {
        throw Exception(
          result['error']?.toString() ?? 'Cashier creation failed.',
        );
      }

      return result;
    } on FunctionException catch (error) {
      final details = error.details;
      if (details is Map && details['error'] != null) {
        throw Exception(details['error'].toString());
      }
      throw Exception(error.reasonPhrase ?? 'Cashier creation failed.');
    }
  }
}
