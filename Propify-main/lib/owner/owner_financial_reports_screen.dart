import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'package:fl_chart/fl_chart.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:open_file/open_file.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:excel/excel.dart' hide Border;

import 'total_assets_screen.dart';
import 'rental_applications_screen.dart';
import 'package:propify/api_constants.dart';
import 'owner_app_bar_actions.dart';
import 'owner_bottom_nav.dart';
import '../utils/api_cache_helper.dart';
import 'package:propify/utils/badge_helper.dart';

class OwnerFinancialReportsScreen extends StatefulWidget {
  const OwnerFinancialReportsScreen({super.key});

  @override
  State<OwnerFinancialReportsScreen> createState() =>
      _OwnerFinancialReportsScreenState();
}

class _OwnerFinancialReportsScreenState
    extends State<OwnerFinancialReportsScreen> {
  bool isLoading = true;
  String totalIncome = "0";
  List monthlyChart = [];
  List properties = [];

  @override
  void initState() {
    super.initState();
    fetchReports();
    BadgeHelper.clearNotificationsByType(role: 'owner', type: 'report');
  }

  Future<void> fetchReports() async {
    try {
      SharedPreferences prefs =
          await SharedPreferences.getInstance();
      String? ownerId = prefs.getString("user_id");

      final url = "${ApiConstants.apiUrl}owner_financial_reports?owner_id=$ownerId";

      await ApiCacheHelper.fetchWithCache(
        cacheKey: "owner_financial_reports_$ownerId",
        apiUrl: url,
        onData: (data) {
          if (mounted && data["status"] == true) {
            List chart = data["monthly_chart"] ?? [];
            chart.sort((a, b) =>
                int.parse(a["month"].toString())
                    .compareTo(
                        int.parse(b["month"].toString())));

            setState(() {
              totalIncome =
                  data["total_income"]?.toString() ?? "0";
              monthlyChart = chart;
              properties = data["properties"] ?? [];
              isLoading = false;
            });
          } else if (mounted) {
            setState(() => isLoading = false);
          }
        },
        onError: (error) {
          if (mounted) {
            setState(() => isLoading = false);
          }
        },
      );
    } catch (e) {
      debugPrint("FETCH ERROR: $e");
      setState(() => isLoading = false);
    }
  }

  String getMonth(String m) {
    const months = [
      "",
      "Jan", "Feb", "Mar", "Apr", "May", "Jun",
      "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"
    ];
    int idx = int.tryParse(m) ?? 0;
    if (idx < 0 || idx > 12) return "";
    return months[idx];
  }

  List<BarChartGroupData> getBarData() {
    return List.generate(monthlyChart.length, (i) {
      double value = double.tryParse(
              monthlyChart[i]["total"].toString()) ??
          0;
      return BarChartGroupData(
        x: i,
        barRods: [
          BarChartRodData(
            toY: value,
            width: 18,
            color: const Color(0xFF394965),
            borderRadius: BorderRadius.circular(4),
          )
        ],
      );
    });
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
    return true; // Always return true to allow fallback saving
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
                      fontSize: 24,
                      fontWeight: pw.FontWeight.bold)),
            ),
            pw.SizedBox(height: 10),
            pw.Text("Total Income: PKR $totalIncome",
                style: pw.TextStyle(
                    fontSize: 16,
                    color: PdfColors.orange)),
            pw.SizedBox(height: 20),
            pw.Text("Per Property Breakdown",
                style: pw.TextStyle(
                    fontSize: 14,
                    fontWeight: pw.FontWeight.bold)),
            pw.SizedBox(height: 10),
            pw.Table.fromTextArray(
              headers: [
                "Property",
                "Collected",
                "Pending"
              ],
              data: properties.map((p) {
                return [
                  p["title"]?.toString() ?? "",
                  p["collected"]?.toString() ?? "0",
                  p["pending"]?.toString() ?? "0",
                ];
              }).toList(),
              headerStyle: pw.TextStyle(
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.white),
              headerDecoration: const pw.BoxDecoration(
                  color: PdfColors.blueGrey),
              cellAlignments: {
                0: pw.Alignment.centerLeft,
                1: pw.Alignment.center,
                2: pw.Alignment.center,
              },
            ),
            pw.SizedBox(height: 20),
            pw.Text(
                "Generated: ${DateTime.now().toString().split('.')[0]}",
                style: const pw.TextStyle(
                    fontSize: 10,
                    color: PdfColors.grey)),
          ],
        ),
      );

      final file = await getSaveFile('financial_report_${DateTime.now().millisecondsSinceEpoch}.pdf');
      await file.writeAsBytes(await pdf.save());

      /// SHARE + OPEN OPTIONS
      _showFileOptions(file.path, "PDF");
    } catch (e) {
      debugPrint("PDF ERROR: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("PDF Error: $e")),
      );
    }
  }

  /// EXPORT EXCEL
  Future<void> exportExcel() async {
    try {
      bool ok = await requestPermission();
      if (!ok) return;

      var excel = Excel.createExcel();
      Sheet sheet = excel['Financial Report'];

      /// HEADER ROW
      sheet.cell(CellIndex.indexByString("A1")).value =
          TextCellValue("Property");
      sheet.cell(CellIndex.indexByString("B1")).value =
          TextCellValue("Collected (PKR)");
      sheet.cell(CellIndex.indexByString("C1")).value =
          TextCellValue("Pending (PKR)");

      /// DATA ROWS
      for (int i = 0; i < properties.length; i++) {
        var p = properties[i];
        int row = i + 2;
        sheet
            .cell(CellIndex.indexByString("A$row"))
            .value = TextCellValue(
            p["title"]?.toString() ?? "");
        sheet
            .cell(CellIndex.indexByString("B$row"))
            .value = TextCellValue(
            p["collected"]?.toString() ?? "0");
        sheet
            .cell(CellIndex.indexByString("C$row"))
            .value = TextCellValue(
            p["pending"]?.toString() ?? "0");
      }

      /// TOTAL ROW
      int totalRow = properties.length + 3;
      sheet
          .cell(CellIndex.indexByString("A$totalRow"))
          .value =
          TextCellValue("TOTAL INCOME");
      sheet
          .cell(CellIndex.indexByString("B$totalRow"))
          .value = TextCellValue("PKR $totalIncome");

      final file = await getSaveFile('financial_report_${DateTime.now().millisecondsSinceEpoch}.xlsx');
      final filePath = file.path;

      final fileBytes = excel.save();
      if (fileBytes != null) {
        File(filePath)
          ..createSync(recursive: true)
          ..writeAsBytesSync(fileBytes);

        _showFileOptions(filePath, "Excel");
      }
    } catch (e) {
      debugPrint("EXCEL ERROR: $e");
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
        borderRadius:
            BorderRadius.vertical(top: Radius.circular(20)),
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
              style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 6),

            Text(
              filePath,
              style: TextStyle(
                  fontSize: 11, color: Colors.grey[600]),
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),

            const SizedBox(height: 20),

            /// OPEN FILE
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
                  backgroundColor:
                      const Color(0xFF212E43),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                      vertical: 12),
                  shape: RoundedRectangleBorder(
                      borderRadius:
                          BorderRadius.circular(10)),
                ),
              ),
            ),

            const SizedBox(height: 10),

            /// SHARE FILE
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () {
                  Navigator.pop(context);
                  Share.shareXFiles(
                    [XFile(filePath)],
                    subject: "Financial Report",
                    text:
                        "Sharing my property financial report",
                  );
                },
                icon: const Icon(Icons.share),
                label: const Text("Share File"),
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF212E43),
                  side: const BorderSide(color: Color(0xFF212E43)),
                  padding: const EdgeInsets.symmetric(
                      vertical: 12),
                  shape: RoundedRectangleBorder(
                      borderRadius:
                          BorderRadius.circular(10)),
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
      appBar: buildOwnerAppBar(context, "Financial Reports"),
      body: isLoading
          ? const Center(
              child: CircularProgressIndicator(color: Color(0xFF394965)))
          : RefreshIndicator(
              onRefresh: fetchReports,
              color: const Color(0xFF394965),
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,
                  children: [

                  /// TOP CARD
                  Card(
                    shape: RoundedRectangleBorder(
                        borderRadius:
                            BorderRadius.circular(15)),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment:
                            CrossAxisAlignment.start,
                        children: [
                          const Text("Total Income",
                              style: TextStyle(
                                  color: Colors.grey)),
                          const SizedBox(height: 8),
                          Text("PKR $totalIncome",
                              style: const TextStyle(
                                  color: Color(0xFF212E43),
                                  fontSize: 26,
                                  fontWeight:
                                      FontWeight.bold)),
                          const SizedBox(height: 20),

                          if (monthlyChart.isNotEmpty)
                            SizedBox(
                              height: 200,
                              child: BarChart(
                                BarChartData(
                                  barGroups: getBarData(),
                                  borderData:
                                      FlBorderData(
                                          show: false),
                                  titlesData: FlTitlesData(
                                    leftTitles: AxisTitles(
                                        sideTitles:
                                            SideTitles(
                                                showTitles:
                                                    false)),
                                    topTitles: AxisTitles(
                                        sideTitles:
                                            SideTitles(
                                                showTitles:
                                                    false)),
                                    rightTitles:
                                        AxisTitles(
                                            sideTitles:
                                                SideTitles(
                                                    showTitles:
                                                        false)),
                                    bottomTitles:
                                        AxisTitles(
                                      sideTitles:
                                          SideTitles(
                                        showTitles: true,
                                        getTitlesWidget:
                                            (value, meta) {
                                          int idx =
                                              value.toInt();
                                          if (idx >=
                                              monthlyChart
                                                  .length) {
                                            return const Text(
                                                "");
                                          }
                                          return Text(
                                            getMonth(
                                                monthlyChart[
                                                            idx]
                                                        [
                                                        "month"]
                                                    .toString()),
                                            style:
                                                const TextStyle(
                                                    fontSize:
                                                        10),
                                          );
                                        },
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            )
                          else
                            const Center(
                              child: Padding(
                                padding: EdgeInsets.all(20),
                                child: Text(
                                    "No chart data available",
                                    style: TextStyle(
                                        color:
                                            Colors.grey)),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  const Text("PER PROPERTY BREAKDOWN",
                      style: TextStyle(
                          fontWeight: FontWeight.bold)),

                  const SizedBox(height: 10),

                  /// TABLE
                  Card(
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    clipBehavior: Clip.antiAlias,
                    elevation: 1,
                    child: Column(
                      children: [
                        Container(
                          padding:
                              const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: const Color(0xFF394965).withOpacity(0.1),
                          ),
                          child: const Row(
                            mainAxisAlignment:
                                MainAxisAlignment
                                    .spaceBetween,
                            children: [
                              Expanded(
                                  child: Text("Property",
                                      style: TextStyle(
                                          fontWeight:
                                              FontWeight
                                                  .bold))),
                              Text("Collected",
                                  style: TextStyle(
                                      fontWeight:
                                          FontWeight.bold,
                                      color:
                                          Colors.green)),
                              SizedBox(width: 20),
                              Text("Pending",
                                  style: TextStyle(
                                      fontWeight:
                                          FontWeight.bold,
                                      color: Colors.red)),
                            ],
                          ),
                        ),
                        properties.isEmpty
                            ? const Padding(
                                padding:
                                    EdgeInsets.all(20),
                                child: Text(
                                    "No property data",
                                    style: TextStyle(
                                        color:
                                            Colors.grey)),
                              )
                            : ListView.separated(
                                shrinkWrap: true,
                                physics:
                                    const NeverScrollableScrollPhysics(),
                                itemCount:
                                    properties.length,
                                separatorBuilder:
                                    (_, __) => const Divider(
                                        height: 1),
                                itemBuilder:
                                    (context, index) {
                                  var p =
                                      properties[index];
                                  return Padding(
                                    padding:
                                        const EdgeInsets
                                            .all(12),
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment
                                              .spaceBetween,
                                      children: [
                                        Expanded(
                                          child: Text(
                                            p["title"]
                                                    ?.toString() ??
                                                "",
                                            overflow:
                                                TextOverflow
                                                    .ellipsis,
                                          ),
                                        ),
                                        Text(
                                          p["collected"]
                                                  ?.toString() ??
                                              "0",
                                          style: const TextStyle(
                                              color: Colors
                                                  .green,
                                              fontWeight:
                                                  FontWeight
                                                      .w600),
                                        ),
                                        const SizedBox(
                                            width: 20),
                                        Text(
                                          p["pending"]
                                                  ?.toString() ??
                                              "0",
                                          style: const TextStyle(
                                              color:
                                                  Colors.red,
                                              fontWeight:
                                                  FontWeight
                                                      .w600),
                                        ),
                                      ],
                                    ),
                                  );
                                },
                              ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  /// EXPORT BUTTONS
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: exportPDF,
                          icon: const Icon(
                              Icons.picture_as_pdf),
                          label:
                              const Text("Download PDF"),
                          style: ElevatedButton.styleFrom(
                            backgroundColor:
                                Colors.red[700],
                            foregroundColor: Colors.white,
                            padding:
                                const EdgeInsets.symmetric(
                                    vertical: 12),
                            shape: RoundedRectangleBorder(
                                borderRadius:
                                    BorderRadius.circular(
                                        10)),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: exportExcel,
                          icon: const Icon(
                              Icons.table_chart),
                          label: const Text(
                              "Export Excel"),
                          style: ElevatedButton.styleFrom(
                            backgroundColor:
                                Colors.green[700],
                            foregroundColor: Colors.white,
                            padding:
                                const EdgeInsets.symmetric(
                                    vertical: 12),
                            shape: RoundedRectangleBorder(
                                borderRadius:
                                    BorderRadius.circular(
                                        10)),
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 30),
                ],
              ),
            ),
          ),

      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      floatingActionButton: const OwnerFloatingActionButton(),
      bottomNavigationBar: const OwnerBottomNavBar(currentIndex: 3),
    );
  }
}


