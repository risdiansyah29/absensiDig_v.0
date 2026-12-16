import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'core/supabase/supabase_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SupabaseService.initialize();
  runApp(const BinekasMobileApp());
}
