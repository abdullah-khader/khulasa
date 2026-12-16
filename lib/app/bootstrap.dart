import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/config/supabase_config.dart';
import '../features/authentication/data/repositories/supabase_auth_repository.dart';
import 'app.dart';

Future<KhulasaApp> bootstrap() async {
  WidgetsFlutterBinding.ensureInitialized();

  SupabaseConfig.validate();

  await Supabase.initialize(
    url: SupabaseConfig.url,
    publishableKey: SupabaseConfig.publishableKey,
  );

  final authRepository = SupabaseAuthRepository(Supabase.instance.client);

  return KhulasaApp(authRepository: authRepository);
}
