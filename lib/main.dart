import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'core/db/app_database.dart';
import 'core/db/attachments_repository.dart';
import 'core/db/database_provider.dart';
import 'core/db/notes_repository.dart';
import 'core/media/file_store.dart';
import 'core/media/orphan_sweep.dart';
import 'core/notes/demo_seed.dart';
import 'core/notes/open_note_url.dart';
import 'core/theme/app_theme.dart';
import 'l10n/es.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  editorLaunchUrl = openNoteUrl;
  runApp(const _BootstrapApp());
}

class _BootstrapApp extends StatefulWidget {
  const _BootstrapApp();

  @override
  State<_BootstrapApp> createState() => _BootstrapAppState();
}

class _BootstrapAppState extends State<_BootstrapApp> {
  AppDatabase? _database;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _open();
  }

  Future<void> _open() async {
    try {
      final database = AppDatabase();
      await database.ensureOpen();
      final fileStore = FileStore();
      final notes = NotesRepository(database, fileStore: fileStore);
      final attachments = AttachmentsRepository(database);
      await sweepOrphanMedia(
        notes: notes,
        attachments: attachments,
        fileStore: fileStore,
      );
      if (kDebugMode) {
        await seedDemoNotesIfEmpty(notes);
      }
      if (!mounted) return;
      setState(() => _database = database);
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final database = _database;
    if (database != null) {
      return ProviderScope(
        overrides: [databaseProvider.overrideWithValue(database)],
        child: const CuadernoApp(),
      );
    }
    if (_error != null) {
      return const _DatabaseErrorApp();
    }
    return const _LoadingApp();
  }
}

class _LoadingApp extends StatelessWidget {
  const _LoadingApp();

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: Es.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      locale: const Locale('es'),
      home: const Scaffold(
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 16),
              Text(Es.loadingNotebook),
            ],
          ),
        ),
      ),
    );
  }
}

class _DatabaseErrorApp extends StatelessWidget {
  const _DatabaseErrorApp();

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: Es.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      locale: const Locale('es'),
      home: const Scaffold(
        body: Padding(
          padding: EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                Es.dbErrorTitle,
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w600),
              ),
              SizedBox(height: 8),
              Text(Es.dbErrorBody),
            ],
          ),
        ),
      ),
    );
  }
}
