import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/constants/app_constants.dart';
import '../../../shared/widgets/app_page.dart';

class AcknowledgementsScreen extends StatelessWidget {
  const AcknowledgementsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AppPage(
      appBar: AppBar(title: const Text('Acknowledgements')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          Text(
            'Verse of the Day',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: AppSpacing.md),
          const Text(
            'Qur’an text: The Noble Qur’an Encyclopedia (quranenc.com). '
            'English translation: Umm Muhammad (Saheeh International), '
            'sourced from Tanzil.net.\n\n'
            'Selected verses are provided via quran-json v3.1.2 by '
            'Risan Bagja Pradana, licensed under Creative Commons '
            'Attribution-ShareAlike 4.0 International (CC BY-SA 4.0). '
            'The selected verse dataset and its adaptations are shared '
            'under the same license.\n\n'
            'Changes: selected 45 verses, added closing punctuation to '
            'translations, and removed a leading hizb page-division mark. '
            'The source is provided without warranties.',
          ),
          const SizedBox(height: AppSpacing.md),
          _sourceLink('Qur’an text source', 'https://quranenc.com/en/home'),
          _sourceLink(
            'English translation',
            'https://tanzil.net/trans/en.sahih',
          ),
          _sourceLink(
            'quran-json dataset and attribution',
            'https://github.com/risan/quran-json/tree/v3.1.2',
          ),
          _sourceLink(
            'CC BY-SA 4.0 license',
            'https://creativecommons.org/licenses/by-sa/4.0/',
          ),
          const SizedBox(height: AppSpacing.lg),
          OutlinedButton(
            onPressed: () =>
                showLicensePage(context: context, applicationName: 'Deenified'),
            child: const Text('Open-source software licenses'),
          ),
        ],
      ),
    );
  }

  Widget _sourceLink(String title, String url) => TextButton(
        onPressed: () =>
            launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication),
        child: Text(title),
      );
}
