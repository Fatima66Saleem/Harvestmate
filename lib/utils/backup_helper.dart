import 'dart:convert';

import 'dart:io';



import 'package:flutter/material.dart';

import 'package:path_provider/path_provider.dart';

import 'package:share_plus/share_plus.dart';



import 'data_sync_notifier.dart';

import 'operator_data_payload.dart';

import 'phone_normalize.dart';



/// Exports / imports operator data as JSON.

class BackupHelper {

  static Future<File> exportOperatorData(String operatorPhone) async {

    final canonical = normalizePhone(operatorPhone);

    final payload = await OperatorDataPayload.build(canonical);



    final dir = await getApplicationDocumentsDirectory();

    final file = File(

      '${dir.path}/harvestmate_backup_${canonical}_'

      '${DateTime.now().millisecondsSinceEpoch}.json',

    );

    await file.writeAsString(

      const JsonEncoder.withIndent('  ').convert(payload),

    );

    return file;

  }



  static Future<void> shareBackup(String operatorPhone) async {

    final file = await exportOperatorData(operatorPhone);

    await Share.shareXFiles(

      [XFile(file.path)],

      subject: 'HarvestMate Backup',

      text: 'HarvestMate data backup',

    );

  }



  static Future<List<File>> _backupFilesInDocuments() async {

    final dir = await getApplicationDocumentsDirectory();

    if (!dir.existsSync()) return [];

    return dir

        .listSync()

        .whereType<File>()

        .where((f) => f.path.contains('harvestmate_backup_'))

        .toList()

      ..sort((a, b) => b.lastModifiedSync().compareTo(a.lastModifiedSync()));

  }



  /// Shows picker of local backup files and merges into SQLite.

  static Future<String?> restoreFromDocuments(

    BuildContext context,

    String operatorPhone,

  ) async {

    final files = await _backupFilesInDocuments();

    if (!context.mounted) return null;

    if (files.isEmpty) {

      return 'No backup file found. Export backup first.';

    }



    final picked = await showModalBottomSheet<File>(

      context: context,

      builder: (ctx) {

        return SafeArea(

          child: ListView(

            shrinkWrap: true,

            children: [

              const ListTile(

                title: Text('Choose backup file'),

              ),

              ...files.take(15).map(

                    (f) => ListTile(

                      leading: const Icon(Icons.insert_drive_file_outlined),

                      title: Text(f.uri.pathSegments.last),

                      subtitle: Text(

                        f.lastModifiedSync().toString().substring(0, 16),

                      ),

                      onTap: () => Navigator.pop(ctx, f),

                    ),

                  ),

            ],

          ),

        );

      },

    );

    if (picked == null) return null;



    final text = await picked.readAsString();

    final decoded = jsonDecode(text);

    if (decoded is! Map) {

      throw FormatException('Invalid backup file');

    }

    final map = Map<String, dynamic>.from(decoded as Map);

    if (map['app'] != 'HarvestMate') {

      throw FormatException('Not a HarvestMate backup');

    }



    final count = await OperatorDataPayload.apply(map);

    dataSyncNotifier.notifyDataChanged(screenName: 'BackupRestore');

    final canonical = normalizePhone(operatorPhone);

    return 'Restored $count records (+92 $canonical)';

  }



  static Future<int> applyJsonString(String jsonText) async {

    final decoded = jsonDecode(jsonText);

    if (decoded is! Map) {

      throw FormatException('Invalid backup JSON');

    }

    final count =

        await OperatorDataPayload.apply(Map<String, dynamic>.from(decoded as Map));

    dataSyncNotifier.notifyDataChanged(screenName: 'BackupRestore');

    return count;

  }

}

