import 'dart:io';

import 'package:liste/screens/talker_flow/inspiration_tab/data/studio_draft.dart';
import 'package:path_provider/path_provider.dart';

class StudioBackup {
  static Future<int> backupDrafts(List<StudioDraft> drafts) async {
    final docs = await getApplicationDocumentsDirectory();
    final dir = Directory('${docs.path}/rawi_studio_backup');
    if (!await dir.exists()) await dir.create(recursive: true);
    var copied = 0;
    for (final draft in drafts) {
      final src = File(draft.path);
      if (!await src.exists()) continue;
      final dest = File('${dir.path}/${draft.id}.m4a');
      await src.copy(dest.path);
      copied++;
    }
    return copied;
  }
}
