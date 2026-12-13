import 'dart:convert';
import 'dart:io'; // âœ… NEW
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:share_plus/share_plus.dart';
import 'package:open_file/open_file.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:excel/excel.dart' hide Border;
import 'package:propify/api_constants.dart';
import 'manager_app_bar_actions.dart'; // âœ… ADDED
import '../utils/api_cache_helper.dart';

class FinancialReportScreen extends StatefulWidget {
  const FinancialReportScreen({super.key});

  @override
  State<FinancialReportScreen> createState() =>
      _FinancialReportScreenState();
}

class _FinancialReportScreenState extends State<FinancialReportScreen> {

  bool loading = true;

  Map summary = {};
  List monthlyChart = [];
  List properties = [];

  @override
  void initState() {
    super.initState();
    fetchReport();
  }

  double getDouble(dynamic val) {
    if (val is int) return val.toDouble();
    if (val is double) return val;
    if (val is String) return double.tryParse(val) ?? 0.0;
    return 0.0;
  }

  Future fetchReport() async {

    SharedPreferences prefs = await SharedPreferences.getInstance();
    String? managerId = prefs.getString("user_id");

    var url = "${ApiConstants.apiUrl}manager/financial-report?manager_id=$managerId";

    await ApiCacheHelper.fetchWithCache(
      cacheKey: "manager_financial_report_$managerId",
      apiUrl: url,
      onData: (res) {
        if (mounted && res["status"] == true) {
          setState(() {
            summary = res["summary"];
            monthlyChart = res["monthly_chart"];
            properties = res["properties"];
            loading = false;
          });
        }
      },
      onError: (error) {
        if (mounted) {
          setState(() => loading = false);
        }
      },
    );
  }

  String formatAmount(dynamic value) {
    double v = getDouble(value);
    return "PKR ${v.toStringAsFixed(0)}";
  }

  /// REQUEST PERMISSION
  /// REQUEST PERMISSION WITH GRACEFUL FALLBACK
  Future<bool> requestPermission() async {
    if (Platform.isAndroid) {
      try {
        if (await Permission.storage.isGranted) return true;
        var status = await Permission.storage.request();
        if (status.isGranted) return true;
      } catch (_) {}
    }
    return true;
  }

  /// GET SAVE FILE (Universal Compatibility for Android 6-15 & iOS)
  Future<File> getSaveFile(String fileName) async {
    if (Platform.isAndroid) {
      final downloadDir = Directory('/storage/emulated/0/Download');
      try {
        if (!await downloadDir.exists()) {
          await downloadDir.create(recursive: true);
        }
        return File('${downloadDir.path}/$fileName');
      } catch (_) {
        final appDir = await getApplicationDocumentsDirectory();
        return File('${appDir.path}/$fileName');
      }
    } else {
      final appDir = await getApplicationDocumentsDirectory();
      return File('${appDir.path}/$fileName');
    }
  }

  /// EXPORT PDF
  Future<void> exportPDF() async {
    try {
      await requestPermission();

      final pdf = pw.Document();

      pdf.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          build: (context) => [
            pw.Header(
              level: 0,
              child: pw.Text("Financial Report",
                  style: pw.TextStyle(
                      fontSize: 24, fontWeight: pw.FontWeight.bold)),
            ),
            pw.SizedBox(height: 10),
            pw.Text("Total Collected: ${formatAmount(summary["total_collected"])}",
                style: pw.TextStyle(fontSize: 16, color: PdfColors.deepPurple)),
            pw.SizedBox(height: 20),
            pw.Text("Per Property Breakdown",
                style: pw.TextStyle(
                    fontSize: 14, fontWeight: pw.FontWeight.bold)),
            pw.SizedBox(height: 10),
            pw.Table.fromTextArray(
              headers: ["Property", "Collected", "Pending"],
              data: properties.map((p) {
                return [
                  p["title"]?.toString() ?? "",
                  formatAmount(p["collected"]),
                  formatAmount(p["pending"]),
                ];
              }).toList(),
              headerStyle: pw.TextStyle(
                  fontWeight: pw.FontWeight.bold, color: PdfColors.white),
              headerDecoration: const pw.BoxDecoration(color: PdfColors.blueGrey),
              cellAlignments: {
                0: pw.Alignment.centerLeft,
                1: pw.Alignment.center,
                2: pw.Alignment.center,
              },
            ),
            pw.SizedBox(height: 20),
            pw.Text(
                "Generated: ${DateTime.now().toString().split('.')[0]}",
                style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey)),
          ],
        ),
      );

      final file = await getSaveFile('manager_financial_report_${DateTime.now().millisecondsSinceEpoch}.pdf');
      await file.writeAsBytes(await pdf.save());

      _showFileOptions(file.path, "PDF");
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("PDF Error: $e")),
      );
    }
  }

  /// EXPORT EXCEL
  Future<void> exportExcel() async {
    try {
      await requestPermission();

      var excel = Excel.createExcel();
      Sheet sheet = excel['Financial Report'];

      sheet.cell(CellIndex.indexByString("A1")).value = TextCellValue("Property");
      sheet.cell(CellIndex.indexByString("B1")).value = TextCellValue("Collected (PKR)");
      sheet.cell(CellIndex.indexByString("C1")).value = TextCellValue("Pending (PKR)");

      for (int i = 0; i < properties.length; i++) {
        var p = properties[i];
        int row = i + 2;
        sheet.cell(CellIndex.indexByString("A$row")).value =
            TextCellValue(p["title"]?.toString() ?? "");
        sheet.cell(CellIndex.indexByString("B$row")).value =
            TextCellValue(p["collected"]?.toString() ?? "0");
        sheet.cell(CellIndex.indexByString("C$row")).value =
            TextCellValue(p["pending"]?.toString() ?? "0");
      }

      int totalRow = properties.length + 3;
      sheet.cell(CellIndex.indexByString("A$totalRow")).value =
          TextCellValue("TOTAL COLLECTED");
      sheet.cell(CellIndex.indexByString("B$totalRow")).value =
          TextCellValue(summary["total_collected"]?.toString() ?? "0");

      final file = await getSaveFile('manager_financial_report_${DateTime.now().millisecondsSinceEpoch}.xlsx');
      final filePath = file.path;

      final fileBytes = excel.save();
      if (fileBytes != null) {
        File(filePath)
          ..createSync(recursive: true)
          ..writeAsBytesSync(fileBytes);

        _showFileOptions(filePath, "Excel");
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Excel Error: $e")),
      );
    }
  }

  /// SHOW OPTIONS â€” OPEN or SHARE
  void _showFileOptions(String filePath, String type) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              "$type file saved!",
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            Text(
              filePath,
              style: TextStyle(fontSize: 11, color: Colors.grey[600]),
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () {
                  Navigator.pop(context);
                  OpenFile.open(filePath);
                },
                icon: const Icon(Icons.open_in_new),
                label: const Text("Open File"),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF333D47),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                ),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () {
                  Navigator.pop(context);
                  Share.shareXFiles(
                    [XFile(filePath)],
                    subject: "Financial Report",
                    text: "Sharing my property financial report",
                  );
                },
                icon: const Icon(Icons.share),
                label: const Text("Share File"),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                ),
              ),
            ),
            const SizedBox(height: 10),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {

    return Scaffold(
      backgroundColor: const Color(0xFFF4F9FA),
      appBar: buildManagerAppBar(context, "Financial Reports"),

      body: loading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF2CA363)))
          : RefreshIndicator(
              onRefresh: fetchReport,
              color: const Color(0xFF2CA363),
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [

                  /// SUMMARY
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.04),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        )
                      ],
                      border: Border.all(color: Colors.grey.shade100),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [

                        const Text("Total Collected",
                            style: TextStyle(color: Colors.grey)),

                        const SizedBox(height: 5),

                        Text(
                          formatAmount(summary["total_collected"]),
                          style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF2CA363)),
                        ),

                        const SizedBox(height: 15),

                        /// CHART
                        SizedBox(
                          height: 120,
                          child: SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: monthlyChart.map((e) {

                                double value = getDouble(e["total"]);

                                double height = value == 0
                                    ? 5
                                    : (value / 10000).clamp(5, 100);

                                return Padding(
                                  padding:
                                      const EdgeInsets.symmetric(horizontal: 6),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.end,
                                    children: [

                                      Container(
                                        height: height,
                                        width: 14,
                                        decoration: BoxDecoration(
                                          gradient: LinearGradient(
                                           colors: [const Color(0xFF394965), const Color(0xFF212E43)],
                                           begin: Alignment.bottomCenter,
                                           end: Alignment.topCenter,
                                         ),
                                          borderRadius:
                                              BorderRadius.circular(6),
                                        ),
                                      ),

                                      const SizedBox(height: 5),

                                      Text(
                                        e["label"].toString(),
                                        style: const TextStyle(fontSize: 10),
                                      )
                                    ],
                                  ),
                                );
                              }).toList(),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  const Text("Per Property",
                      style: TextStyle(fontWeight: FontWeight.bold)),

                  const SizedBox(height: 10),

                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.04),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        )
                      ],
                      border: Border.all(color: Colors.grey.shade100),
                    ),
                    child: Column(
                      children: [
                        rowHeader(),
                        ...properties.map((p) => rowData(p)).toList(),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),                   /// BUTTONS
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: exportPDF,
                          icon: const Icon(Icons.picture_as_pdf),
                          label: const Text("Download PDF"),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF212E43),
                            foregroundColor: Colors.white,
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8)),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: exportExcel,
                          icon: const Icon(Icons.table_chart),
                          label: const Text("Export Excel"),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF2CA363),
                            foregroundColor: Colors.white,
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8)),
                          ),
                        ),
                      ),
                    ],
                  )
                ],
              ),
            ),
          ),
    );
  }

  Widget rowHeader() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: Colors.grey.shade100)),
      ),
      child: Row(
        children: [
          Expanded(child: Text("Property", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey[700], fontSize: 13))),
          Expanded(child: Text("Collected", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey[700], fontSize: 13))),
          Expanded(child: Text("Pending", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey[700], fontSize: 13))),
        ],
      ),
    );
  }

  Widget rowData(Map p) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: Colors.grey.shade100)),
      ),
      child: Row(
        children: [
          Expanded(child: Text(p["title"].toString(), style: const TextStyle(fontWeight: FontWeight.w600, color: Colors.black87, fontSize: 13))),

          Expanded(
            child: Text(
              formatAmount(p["collected"]),
              style: const TextStyle(color: Color(0xFF107C41), fontWeight: FontWeight.bold, fontSize: 13),
            ),
          ),

          Expanded(
            child: Text(
              formatAmount(p["pending"]),
              style: const TextStyle(color: Color(0xFF9B1C1C), fontWeight: FontWeight.bold, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}

