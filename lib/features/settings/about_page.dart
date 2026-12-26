import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../l10n/es.dart';

class AboutPage extends StatelessWidget {
  const AboutPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(Es.aboutTitle),
        leading: IconButton(
          tooltip: Es.back,
          onPressed: () => context.pop(),
          icon: const Icon(Icons.arrow_back),
        ),
      ),
      body: FutureBuilder<PackageInfo>(
        future: PackageInfo.fromPlatform(),
        builder: (context, snapshot) {
          final version = snapshot.data == null
              ? ''
              : '${snapshot.data!.version} (${snapshot.data!.buildNumber})';
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
            children: [
              Text(
                Es.appName,
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 8),
              Text(
                version.isEmpty
                    ? Es.aboutVersion
                    : '${Es.aboutVersion} $version',
                key: const Key('about-version'),
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 24),
              Text(
                Es.aboutLicenses,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 12),
              Text(
                Es.aboutEditorLicense,
                style: Theme.of(
                  context,
                ).textTheme.titleLarge?.copyWith(fontSize: 18),
              ),
              const SizedBox(height: 4),
              Text(
                Es.aboutEditorLicenseBody,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 4),
              Text(
                Es.aboutEditorLicenseUrl,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 16),
              Text(
                Es.aboutFontsLicense,
                style: Theme.of(
                  context,
                ).textTheme.titleLarge?.copyWith(fontSize: 18),
              ),
              const SizedBox(height: 4),
              Text(
                Es.aboutFontsLicenseBody,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 16),
              ListTile(
                key: const Key('about-notice'),
                contentPadding: EdgeInsets.zero,
                title: const Text(Es.aboutNotice),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const _NoticePage(),
                    ),
                  );
                },
              ),
              ListTile(
                key: const Key('about-package-licenses'),
                contentPadding: EdgeInsets.zero,
                title: const Text(Es.aboutOpenSourceLicenses),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  showLicensePage(
                    context: context,
                    applicationName: Es.appName,
                    applicationVersion: version,
                  );
                },
              ),
            ],
          );
        },
      ),
    );
  }
}

class _NoticePage extends StatelessWidget {
  const _NoticePage();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(Es.aboutNotice),
        leading: IconButton(
          tooltip: Es.back,
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(Icons.arrow_back),
        ),
      ),
      body: FutureBuilder<String>(
        future: rootBundle.loadString('NOTICE'),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(child: Text(Es.aboutNoticeMissing));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
            children: [
              SelectableText(
                snapshot.data!,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ],
          );
        },
      ),
    );
  }
}
