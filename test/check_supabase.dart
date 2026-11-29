import 'package:supabase_flutter/supabase_flutter.dart';

void main() async {
  const url = 'https://rzctidqkprksrzrxewvn.supabase.co';
  const key = 'sb_publishable_yDthVFBaYvea9Bt-dgomPw_l8j22GEu';

  final client = SupabaseClient(url, key);
  try {
    final res = await client.from('iconic_moments').select();
    print('ALL MOMENTS IN SUPABASE:');
    print(res);
  } catch (e) {
    print('ERROR QUERYING SUPABASE: $e');
  }
}
