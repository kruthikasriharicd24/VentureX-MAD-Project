import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:venturex/core/routes.dart';
import 'package:venturex/core/theme.dart';
import 'package:venturex/data/database.dart';
import 'package:venturex/data/repository.dart';
import 'package:venturex/state/app_state.dart';
import 'package:venturex/state/directory_state.dart';
import 'package:venturex/state/evaluation_state.dart';
import 'package:venturex/state/review_state.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final app = AppState(AppRepository(AppDatabase.instance));
  await app.initialize();
  runApp(VentureXApp(app: app));
}

class VentureXApp extends StatefulWidget {
  const VentureXApp({super.key, required this.app});

  final AppState app;

  @override
  State<VentureXApp> createState() => _VentureXAppState();
}

class _VentureXAppState extends State<VentureXApp> {
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    _router = buildRouter(widget.app);
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<AppState>.value(value: widget.app),
        ChangeNotifierProvider(create: (_) => DirectoryState()),
        ChangeNotifierProvider(create: (_) => EvaluationState()),
        ChangeNotifierProvider(create: (_) => ReviewState()),
      ],
      child: MaterialApp.router(
        title: 'VentureX',
        debugShowCheckedModeBanner: false,
        theme: buildVxTheme(),
        routerConfig: _router,
      ),
    );
  }
}
