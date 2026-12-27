import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/quran_audio_service.dart';

final readerAudioProvider = Provider((ref) => QuranAudioService.instance);
