import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:excel/excel.dart';
import 'package:mommolife/core/config/app_config.dart';
import 'package:mommolife/core/utils/formatters.dart';
import 'package:mommolife/domain/entities/clinic_transaction.dart';

class ExportUtils {
  ExportUtils._();

  static final DateFormat _dateOnly = DateFormat('dd MMM yyyy');
  static final DateFormat _dateTime = DateFormat('dd MMM yyyy - hh:mm a');
  static final DateFormat _timestamp = DateFormat('dd MMM yyyy, hh:mm a');

  // ──────────────────────────────────────────────────────────────
  //  PDF EXPORT
  // ──────────────────────────────────────────────────────────────

  static Future<void> exportPdf({
    required List<ClinicTransaction> transactions,
    required num totalRevenue,
    required int totalTransactions,
    required int uniquePatients,
    DateTime? fromDate,
    DateTime? toDate,
  }) async {
    final pdf = pw.Document();
    final logoBytes = await _loadLogo();
    final theme = pw.ThemeData.withFont(
      base: await PdfGoogleFonts.nunitoRegular(),
      bold: await PdfGoogleFonts.nunitoBold(),
    );

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        theme: theme,
        margin: const pw.EdgeInsets.all(32),
        header: (context) => _buildPdfHeader(
          logoBytes: logoBytes,
          fromDate: fromDate,
          toDate: toDate,
          totalRevenue: totalRevenue,
          totalTransactions: totalTransactions,
          uniquePatients: uniquePatients,
        ),
        footer: (context) => _buildPdfFooter(),
        build: (context) => [
          pw.SizedBox(height: 16),
          _buildTransactionTable(transactions),
        ],
      ),
    );

    await Printing.layoutPdf(
      onLayout: (format) async => pdf.save(),
      name: '${AppConfig.appName}_Report_${DateTime.now().millisecondsSinceEpoch}',
    );
  }

  static pw.Widget _buildPdfHeader({
    required Uint8List? logoBytes,
    DateTime? fromDate,
    DateTime? toDate,
    required num totalRevenue,
    required int totalTransactions,
    required int uniquePatients,
  }) {
    final dateRange = _formatDateRange(fromDate, toDate);

    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.center,
          children: [
            if (logoBytes != null) ...[
              pw.Image(
                pw.MemoryImage(logoBytes),
                width: 48,
                height: 48,
              ),
              pw.SizedBox(width: 12),
            ],
            pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  AppConfig.appName,
                  style: pw.TextStyle(
                    fontSize: 22,
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColor.fromHex('#9A5B53'),
                  ),
                ),
                pw.Text(
                  'Transactions Report',
                  style: pw.TextStyle(
                    fontSize: 14,
                    color: PdfColor.fromHex('#5D5D5D'),
                  ),
                ),
              ],
            ),
          ],
        ),
        pw.SizedBox(height: 8),
        pw.Container(
          width: double.infinity,
          padding: const pw.EdgeInsets.all(12),
          decoration: pw.BoxDecoration(
            color: PdfColor.fromHex('#FAF5F2'),
            borderRadius: pw.BorderRadius.circular(8),
          ),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              _statBox('Total Sales', Formatters.currency(totalRevenue)),
              _statBox('Transactions', totalTransactions.toString()),
              _statBox('Patients', uniquePatients.toString()),
              _statBox('Period', dateRange),
            ],
          ),
        ),
        pw.SizedBox(height: 16),
        pw.Divider(color: PdfColor.fromHex('#F3E5DD'), height: 1),
        pw.SizedBox(height: 8),
      ],
    );
  }

  static pw.Widget _statBox(String label, String value) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.center,
      children: [
        pw.Text(
          value,
          style: pw.TextStyle(
            fontSize: 13,
            fontWeight: pw.FontWeight.bold,
            color: PdfColor.fromHex('#9A5B53'),
          ),
        ),
        pw.Text(
          label,
          style: pw.TextStyle(
            fontSize: 9,
            color: PdfColor.fromHex('#8C7777'),
          ),
        ),
      ],
    );
  }

  static pw.Widget _buildTransactionTable(List<ClinicTransaction> transactions) {
    final headers = ['#', 'Receipt', 'Date', 'Patient', 'Description', 'Amount', 'Method', 'Status'];

    final data = transactions.asMap().entries.map((entry) {
      final i = entry.key + 1;
      final t = entry.value;
      return [
        i.toString(),
        t.id,
        _dateOnly.format(t.datetime),
        t.patientName,
        t.description,
        Formatters.currency(t.totalAmount),
        t.paymentMethod,
        t.status,
      ];
    }).toList();

    return pw.TableHelper.fromTextArray(
      headers: headers,
      data: data,
      headerStyle: pw.TextStyle(
        fontSize: 9,
        fontWeight: pw.FontWeight.bold,
        color: PdfColors.white,
      ),
      headerDecoration: pw.BoxDecoration(
        color: PdfColor.fromHex('#9A5B53'),
      ),
      headerAlignment: pw.Alignment.centerLeft,
      cellStyle: const pw.TextStyle(fontSize: 8),
      cellAlignment: pw.Alignment.centerLeft,
      cellHeight: 28,
      cellAlignments: {
        0: pw.Alignment.center,
        5: pw.Alignment.centerRight,
        7: pw.Alignment.center,
      },
      cellDecoration: (index, row, column) {
        final bgColor = index.isEven ? PdfColor.fromHex('#FAF5F2') : PdfColors.white;
        return pw.BoxDecoration(color: bgColor);
      },
      columnWidths: {
        0: const pw.FlexColumnWidth(0.6),
        1: const pw.FlexColumnWidth(1.5),
        2: const pw.FlexColumnWidth(1.2),
        3: const pw.FlexColumnWidth(1.3),
        4: const pw.FlexColumnWidth(2),
        5: const pw.FlexColumnWidth(1.1),
        6: const pw.FlexColumnWidth(0.9),
        7: const pw.FlexColumnWidth(0.8),
      },
    );
  }

  static pw.Widget _buildPdfFooter() {
    return pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.only(top: 8),
      decoration: pw.BoxDecoration(
        border: pw.Border(
          top: pw.BorderSide(color: PdfColor.fromHex('#F3E5DD'), width: 0.5),
        ),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            'Generated on ${_timestamp.format(DateTime.now())}',
            style: pw.TextStyle(
              fontSize: 8,
              color: PdfColor.fromHex('#8C7777'),
            ),
          ),
          pw.Text(
            '${AppConfig.appName} v${AppConfig.version}',
            style: pw.TextStyle(
              fontSize: 8,
              color: PdfColor.fromHex('#8C7777'),
            ),
          ),
        ],
      ),
    );
  }

  // ──────────────────────────────────────────────────────────────
  //  EXCEL EXPORT
  // ──────────────────────────────────────────────────────────────

  static Future<void> exportExcel({
    required List<ClinicTransaction> transactions,
    required num totalRevenue,
    required int totalTransactions,
    required int uniquePatients,
    DateTime? fromDate,
    DateTime? toDate,
  }) async {
    final excel = Excel.createExcel();
    final dateRange = _formatDateRange(fromDate, toDate);

    // ── Summary Sheet ──
    final summarySheet = excel['Summary'];

    _setCell(summarySheet, 'A1', 'Report', bold: true, fontSize: 14, fontColorHex: '9A5B53');
    _setCell(summarySheet, 'A3', 'Total Sales:', bold: true);
    _setCell(summarySheet, 'B3', Formatters.currency(totalRevenue));
    _setCell(summarySheet, 'A4', 'Transactions:', bold: true);
    _setCell(summarySheet, 'B4', totalTransactions.toString());
    _setCell(summarySheet, 'A5', 'Unique Patients:', bold: true);
    _setCell(summarySheet, 'B5', uniquePatients.toString());
    _setCell(summarySheet, 'A6', 'Period:', bold: true);
    _setCell(summarySheet, 'B6', dateRange);
    _setCell(summarySheet, 'A7', 'Generated:', bold: true);
    _setCell(summarySheet, 'B7', _timestamp.format(DateTime.now()));

    // ── Transactions Sheet ──
    final txnSheet = excel['Transactions'];

    final headers = ['#', 'Receipt', 'Date & Time', 'Patient', 'Description', 'Amount', 'Payment Method', 'Status', 'Reference'];
    for (var col = 0; col < headers.length; col++) {
      final cell = txnSheet.cell(
        CellIndex.indexByColumnRow(columnIndex: col, rowIndex: 0),
      );
      cell.value = TextCellValue(headers[col]);
      cell.cellStyle = CellStyle(
        bold: true,
        fontColorHex: ExcelColor.fromHexString('FFFFFF'),
        backgroundColorHex: ExcelColor.fromHexString('9A5B53'),
        fontSize: 10,
      );
    }

    for (var i = 0; i < transactions.length; i++) {
      final t = transactions[i];
      final row = i + 1;
      final rowData = [
        (i + 1).toString(),
        t.id,
        _dateTime.format(t.datetime),
        t.patientName,
        t.description,
        Formatters.currency(t.totalAmount),
        t.paymentMethod,
        t.status,
        t.reference ?? '',
      ];

      for (var col = 0; col < rowData.length; col++) {
        final cell = txnSheet.cell(
          CellIndex.indexByColumnRow(columnIndex: col, rowIndex: row),
        );
        cell.value = TextCellValue(rowData[col]);
        cell.cellStyle = CellStyle(
          fontSize: 10,
          backgroundColorHex: row.isEven
              ? ExcelColor.fromHexString('FAF5F2')
              : ExcelColor.fromHexString('FFFFFF'),
        );
      }
    }

    // Auto-fit columns (approximate)
    final colWidths = [5, 18, 22, 16, 30, 14, 14, 12, 16];
    for (var col = 0; col < colWidths.length; col++) {
      txnSheet.setColumnWidth(col, colWidths[col].toDouble());
    }

    // Remove default sheet
    excel.delete('Sheet1');

    // Save
    final fileBytes = excel.save();
    if (fileBytes != null) {
      await Printing.sharePdf(
        bytes: Uint8List.fromList(fileBytes),
        filename: '${AppConfig.appName}_Report_${DateTime.now().millisecondsSinceEpoch}.xlsx',
      );
    }
  }

  static void _setCell(
    Sheet sheet,
    String cellId,
    String value, {
    bool bold = false,
    int fontSize = 10,
    String? fontColorHex,
  }) {
    final cell = sheet.cell(CellIndex.indexByString(cellId));
    cell.value = TextCellValue(value);
    cell.cellStyle = CellStyle(
      bold: bold,
      fontSize: fontSize,
      fontColorHex: fontColorHex != null ? ExcelColor.fromHexString(fontColorHex) : ExcelColor.fromHexString('000000'),
    );
  }

  // ──────────────────────────────────────────────────────────────
  //  CSV EXPORT
  // ──────────────────────────────────────────────────────────────

  static String generateCsv(List<ClinicTransaction> transactions) {
    final buffer = StringBuffer();
    buffer.writeln('Receipt,Date & Time,Patient,Description,Amount,Payment Method,Status,Reference');

    for (final t in transactions) {
      final description = t.description.replaceAll(',', ';');
      buffer.writeln(
        '"${t.id}","${_dateTime.format(t.datetime)}","${t.patientName}","$description",'
        '"${Formatters.currency(t.totalAmount)}","${t.paymentMethod}","${t.status}","${t.reference ?? ''}"',
      );
    }

    return buffer.toString();
  }

  // ──────────────────────────────────────────────────────────────
  //  HELPERS
  // ──────────────────────────────────────────────────────────────

  static String _formatDateRange(DateTime? from, DateTime? to) {
    if (from == null && to == null) return 'All time';
    if (from != null && to != null) {
      return '${_dateOnly.format(from)} – ${_dateOnly.format(to)}';
    }
    if (from != null) return 'From ${_dateOnly.format(from)}';
    return 'Until ${_dateOnly.format(to!)}';
  }

  static Future<Uint8List?> _loadLogo() async {
    try {
      final data = await rootBundle.load('assets/images/logo.png');
      return data.buffer.asUint8List();
    } catch (_) {
      return null;
    }
  }
}
