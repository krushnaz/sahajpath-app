import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:share_plus/share_plus.dart';
import 'package:sahajpath_app/features/parent_reports/domain/entities/report_entities.dart';
import 'package:sahajpath_app/features/parent_reports/presentation/bloc/reports_cubits.dart';
import 'package:sahajpath_app/features/parent_reports/presentation/parent_reports_strings.dart';

/// Download (into the phone's Downloads folder) and Share of a stored weekly report's PDF.
///
/// The PDF comes from a short-lived signed link (`GET /parents/me/reports/:id/pdf-url`); the
/// bytes are fetched once and either written to Downloads through MediaStore
/// (`sahajpath/downloads` in MainActivity) or handed to the Android share sheet.
abstract final class ReportPdfActions {
  static const _downloads = MethodChannel('sahajpath/downloads');

  static Future<void> download(
    BuildContext context,
    StoredReport report,
  ) => _run(context, report, (bytes, name, say) async {
    Future<String?> save() => _downloads.invokeMethod<String>('savePdf', {
      'name': name,
      'bytes': bytes,
    });
    String? saved;
    try {
      saved = await save();
    } on PlatformException {
      // Android 9 and older need the storage permission (10+ save without it).
      if (!Platform.isAndroid ||
          !(await Permission.storage.request()).isGranted) {
        return say(ParentReportsStrings.pdfStorageDenied);
      }
      saved = await save();
    }
    say(ParentReportsStrings.pdfSaved(saved ?? 'Downloads/$name'));
  });

  static Future<void> share(BuildContext context, StoredReport report) =>
      _run(context, report, (bytes, name, say) async {
        final dir = await getTemporaryDirectory();
        final file = File('${dir.path}/$name');
        await file.writeAsBytes(bytes, flush: true);
        await SharePlus.instance.share(
          ShareParams(
            files: [XFile(file.path, mimeType: 'application/pdf')],
            subject: ParentReportsStrings.shareSubject,
            text: ParentReportsStrings.shareSubject,
          ),
        );
      });

  /// File name `Sahajpath-weekly-report-PERIOD.pdf` (no child name: it may be shared).
  @visibleForTesting
  static String fileName(StoredReport report) {
    final period = report.period.replaceAll(RegExp(r'[^A-Za-z0-9-]'), '_');
    return 'Sahajpath-weekly-report-$period.pdf';
  }

  static Future<void> _run(
    BuildContext context,
    StoredReport report,
    Future<void> Function(
      Uint8List bytes,
      String name,
      void Function(String) say,
    )
    action,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    void say(String message) => messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
    if (!report.pdfAvailable) return say(ParentReportsStrings.pdfComingSoon);
    final cubit = context.read<StoredReportCubit>();
    say(ParentReportsStrings.pdfPreparing);
    final result = await cubit.pdfLink();
    final link = result.link;
    if (link == null) {
      final failure = result.failure;
      return say(
        failure?.statusCode == 404 || failure == null
            ? ParentReportsStrings.pdfComingSoon
            : failure.message,
      );
    }
    try {
      final response = await Dio().get<List<int>>(
        link.url,
        options: Options(
          responseType: ResponseType.bytes,
          receiveTimeout: const Duration(seconds: 30),
        ),
      );
      final bytes = Uint8List.fromList(response.data ?? const []);
      if (bytes.isEmpty) return say(ParentReportsStrings.pdfFailed);
      await action(bytes, fileName(report), say);
    } on Exception {
      say(ParentReportsStrings.pdfFailed);
    }
  }
}
