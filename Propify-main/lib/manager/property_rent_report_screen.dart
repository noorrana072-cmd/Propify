import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:share_plus/share_plus.dart';
import 'package:open_file/open_file.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:excel/excel.dart' hide Border;
import 'package:propify/api_constants.dart';
import 'manager_app_bar_actions.dart';

const _kNavy = Color(0xFF394965);
const _kDarkNavy = Color(0xFF212E43);
const _kBg = Color(0xFFF4F9FA);

class PropertyRentReportScreen extends StatefulWidget {
  final String propertyId;
  final Map? propertyInfo;
  final Map? summary;
  final Map? renterData;
  final List? payments;

  const PropertyRentReportScreen({
    super.key,
    required this.propertyId,
    this.propertyInfo,
    this.summary,
    this.renterData,
    this.payments,
  });

  @override
  State<PropertyRentReportScreen> createState() => _PropertyRentReportScreenState();
}

class _PropertyRentReportScreenState extends State<PropertyRentReportScreen> {
  bool loading = true;
  Map propertyInfo = {};
  Map summary = {};
  Map leasePeriod = {};
  String renterName = "";
  List payments = [];

  @override
  void initState() {
    super.initState();
    // Always fetch fresh data from the dedicated report API
    // (it auto-injects missing months as unpaid)
    fetchReport();

  }

  double toDouble(dynamic v) {
    if (v is int) return v.toDouble();
    if (v is double) return v;
    if (v is String) return double.tryParse(v) ?? 0;
    return 0;
  }

  String fmt(dynamic val) {
    double amount = toDouble(val);
    String s = amount.toStringAsFixed(0);
    final parts = <String>[];
    for (int i = s.length; i > 0; i -= 3) {
      parts.insert(0, s.substring((i - 3 < 0) ? 0 : i - 3, i));
    }
    return parts.join(",");
  }

  Future fetchReport() async {
    var url = Uri.parse(
        "${ApiConstants.apiUrl}manager/property-rent-report?property_id=${widget.propertyId}");
    var response = await http.get(url);
    if (response.statusCode == 200) {
      var data = jsonDecode(response.body);
      if (data["status"] == true) {
        setState(() {
          propertyInfo = data["property"] ?? {};
          summary = data["summary"] ?? {};
          leasePeriod = data["lease_period"] ?? {};
          renterName = data["renter_name"] ?? "N/A";
          payments = data["payments"] ?? [];
          loading = false;
        });
      } else {
        setState(() => loading = false);
      }
    } else {
      setState(() => loading = false);
    }
  }

  // ── PERMISSIONS & UNIVERSAL FILE SAVING ──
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

  // â”€â”€ EXPORT PDF â”€â”€
  Future<void> exportPDF() async {
    try {
      if (!await requestPermission()) return;
      final pdf = pw.Document();
      String title = propertyInfo["title"] ?? "Property";

      pdf.addPage(pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        build: (ctx) => [
          pw.Header(level: 0, child: pw.Text("Rent Collection Report", style: pw.TextStyle(fontSize: 22, fontWeight: pw.FontWeight.bold))),
          pw.SizedBox(height: 6),
          pw.Text("Property: $title", style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
          pw.Text("Renter: $renterName", style: const pw.TextStyle(fontSize: 12)),
          pw.Text("Lease: ${leasePeriod["start"] ?? "N/A"} to ${leasePeriod["end"] ?? "N/A"}"),
          pw.SizedBox(height: 12),
          pw.Container(
            padding: const pw.EdgeInsets.all(10),
            decoration: pw.BoxDecoration(border: pw.Border.all(), borderRadius: pw.BorderRadius.circular(4)),
            child: pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
              pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
                pw.Text("Total Collected", style: const pw.TextStyle(fontSize: 10)),
                pw.Text("PKR ${fmt(summary["total_paid"])}", style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold, color: PdfColors.green800)),
              ]),
              pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.end, children: [
                pw.Text("Months Paid: ${summary["months_paid"] ?? 0}  |  Unpaid: ${summary["months_unpaid"] ?? 0}"),
                pw.Text("Total Months: ${summary["total_months"] ?? 0}"),
              ]),
            ]),
          ),
          pw.SizedBox(height: 16),
          pw.Text("Payment History", style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 8),
          pw.Table.fromTextArray(
            headers: ["#", "Month", "Date", "Amount", "Method", "Status"],
            data: List.generate(payments.length, (i) {
              var p = payments[i];
              return [
                "${i + 1}",
                p["month"]?.toString() ?? "",
                p["payment_date"]?.toString() ?? "",
                "PKR ${fmt(p["amount"])}",
                p["payment_method"]?.toString() ?? "N/A",
                (p["status"] ?? "").toString().toUpperCase(),
              ];
            }),
            headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, color: PdfColors.white, fontSize: 10),
            headerDecoration: const pw.BoxDecoration(color: PdfColors.green800),
            cellStyle: const pw.TextStyle(fontSize: 9),
            cellAlignments: {0: pw.Alignment.center, 4: pw.Alignment.center, 5: pw.Alignment.center},
          ),
          pw.SizedBox(height: 16),
          pw.Text("Generated: ${DateTime.now().toString().split('.')[0]}", style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey)),
        ],
      ));

      final file = await getSaveFile('rent_report_${widget.propertyId}_${DateTime.now().millisecondsSinceEpoch}.pdf');
      await file.writeAsBytes(await pdf.save());
      _showFileOptions(file.path, "PDF");
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("PDF Error: $e")));
    }
  }

  // ── EXPORT EXCEL ──
  Future<void> exportExcel() async {
    try {
      await requestPermission();
      var excel = Excel.createExcel();
      Sheet sheet = excel['Rent Report'];

      sheet.cell(CellIndex.indexByString("A1")).value = TextCellValue("Property: ${propertyInfo["title"] ?? ""}");
      sheet.cell(CellIndex.indexByString("A2")).value = TextCellValue("Renter: $renterName");
      sheet.cell(CellIndex.indexByString("A3")).value = TextCellValue("Total Collected: PKR ${fmt(summary["total_paid"])}");
      sheet.cell(CellIndex.indexByString("C3")).value = TextCellValue("Months Paid: ${summary["months_paid"] ?? 0}");

      // Headers
      var headers = ["#", "Month", "Date", "Amount (PKR)", "Method", "Status"];
      for (int c = 0; c < headers.length; c++) {
        sheet.cell(CellIndex.indexByColumnRow(columnIndex: c, rowIndex: 4)).value = TextCellValue(headers[c]);
      }

      for (int i = 0; i < payments.length; i++) {
        var p = payments[i];
        int row = i + 5;
        sheet.cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: row)).value = TextCellValue("${i + 1}");
        sheet.cell(CellIndex.indexByColumnRow(columnIndex: 1, rowIndex: row)).value = TextCellValue(p["month"]?.toString() ?? "");
        sheet.cell(CellIndex.indexByColumnRow(columnIndex: 2, rowIndex: row)).value = TextCellValue(p["payment_date"]?.toString() ?? "");
        sheet.cell(CellIndex.indexByColumnRow(columnIndex: 3, rowIndex: row)).value = TextCellValue(p["amount"]?.toString() ?? "0");
        sheet.cell(CellIndex.indexByColumnRow(columnIndex: 4, rowIndex: row)).value = TextCellValue(p["payment_method"]?.toString() ?? "N/A");
        sheet.cell(CellIndex.indexByColumnRow(columnIndex: 5, rowIndex: row)).value = TextCellValue((p["status"] ?? "").toString().toUpperCase());
      }

      final file = await getSaveFile('rent_report_${widget.propertyId}_${DateTime.now().millisecondsSinceEpoch}.xlsx');
      final filePath = file.path;
      final fileBytes = excel.save();
      if (fileBytes != null) {
        File(filePath)..createSync(recursive: true)..writeAsBytesSync(fileBytes);
        _showFileOptions(filePath, "Excel");
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Excel Error: $e")));
    }
  }

  void _showFileOptions(String filePath, String type) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(2))),
          const SizedBox(height: 16),
          Text("$type file saved!", style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          Text(filePath, style: TextStyle(fontSize: 11, color: Colors.grey[600]), textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis),
          const SizedBox(height: 20),
          SizedBox(width: double.infinity, child: ElevatedButton.icon(
            onPressed: () { Navigator.pop(context); OpenFile.open(filePath); },
            icon: const Icon(Icons.open_in_new), label: const Text("Open File"),
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF333D47), foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 12), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
          )),
          const SizedBox(height: 10),
          SizedBox(width: double.infinity, child: OutlinedButton.icon(
            onPressed: () { Navigator.pop(context); Share.shareXFiles([XFile(filePath)], subject: "Rent Report", text: "Rent collection report"); },
            icon: const Icon(Icons.share), label: const Text("Share File"),
            style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 12), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
          )),
          const SizedBox(height: 10),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _kBg,
      appBar: buildManagerAppBar(context, "Rent Report"),
      body: loading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF394965)))
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                // â”€â”€ PROPERTY INFO CARD â”€â”€
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white, borderRadius: BorderRadius.circular(16),
                    boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10, offset: const Offset(0, 4))],
                    border: Border.all(color: Colors.grey.shade100),
                  ),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(propertyInfo["title"] ?? "Property", style: const TextStyle(color: Color(0xFF394965), fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Icon(Icons.location_on_outlined, size: 14, color: Colors.grey[500]),
                        const SizedBox(width: 4),
                        Text(propertyInfo["city"] ?? "", style: TextStyle(color: Colors.grey[600], fontSize: 12)),
                        const Spacer(),
                        Icon(Icons.payments_outlined, size: 14, color: Colors.grey[500]),
                        const SizedBox(width: 4),
                        Text("Rent: PKR ${fmt(propertyInfo["rent_amount"])}", style: TextStyle(color: Colors.grey[600], fontSize: 12, fontWeight: FontWeight.w600)),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(children: [
                      Icon(Icons.person_outline, size: 14, color: Colors.grey[500]),
                      const SizedBox(width: 4),
                      Text("Renter: $renterName", style: TextStyle(color: Colors.grey[600], fontSize: 12, fontWeight: FontWeight.w600)),
                      const Spacer(),
                      if (leasePeriod.isNotEmpty) ...[
                        Icon(Icons.calendar_today_outlined, size: 12, color: Colors.grey[500]),
                        const SizedBox(width: 4),
                        Text("${leasePeriod["start"] ?? ""} to ${leasePeriod["end"] ?? ""}", style: TextStyle(color: Colors.grey[600], fontSize: 11)),
                      ],
                    ]),
                  ]),
                ),

                const SizedBox(height: 16),

                // â”€â”€ SUMMARY CARDS â”€â”€
                Row(children: [
                  _statCard("PKR ${fmt(summary["total_paid"])}", "Total Collected", _kNavy, Icons.account_balance_wallet),
                  const SizedBox(width: 8),
                  _statCard("PKR ${fmt(summary["total_pending"])}", "Total Pending", Colors.red[700]!, Icons.pending_actions),
                ]),

                const SizedBox(height: 20),

                // â”€â”€ PAYMENT TABLE â”€â”€
                const Text("Payment Records", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Color(0xFF394965))),
                const SizedBox(height: 10),

                if (payments.isEmpty)
                  Container(
                    width: double.infinity, padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.grey.shade200)),
                    child: Column(children: [
                      Icon(Icons.receipt_long_outlined, color: Colors.grey[400], size: 40),
                      const SizedBox(height: 8),
                      Text("No payment records found", style: TextStyle(color: Colors.grey[500], fontWeight: FontWeight.bold)),
                    ]),
                  )
                else
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white, borderRadius: BorderRadius.circular(16),
                      boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10, offset: const Offset(0, 4))],
                      border: Border.all(color: Colors.grey.shade100),
                    ),
                    child: Column(children: [
                      // Table Header
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        decoration: BoxDecoration(
                          color: const Color(0xFF394965).withOpacity(0.08),
                          borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                        ),
                        child: Row(children: [
                          SizedBox(width: 30, child: Text("#", style: _headerStyle())),
                          Expanded(flex: 3, child: Text("Month", style: _headerStyle())),
                          Expanded(flex: 2, child: Text("Amount", style: _headerStyle())),
                          Expanded(flex: 2, child: Text("Method", style: _headerStyle())),
                          Expanded(flex: 2, child: Text("Status", style: _headerStyle())),
                        ]),
                      ),
                      // Table Rows
                      ...List.generate(payments.length, (i) {
                        var p = payments[i];
                        bool isPaid = p["status"] == "paid";
                        return Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          decoration: BoxDecoration(
                            border: Border(bottom: BorderSide(color: Colors.grey.shade100)),
                            color: i % 2 == 0 ? Colors.white : const Color(0xFFFAFCFB),
                          ),
                          child: Row(children: [
                            SizedBox(width: 30, child: Text("${i + 1}", style: TextStyle(color: Colors.grey[600], fontSize: 11))),
                            Expanded(flex: 3, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text(p["month"]?.toString() ?? "", style: TextStyle(color: isPaid ? const Color(0xFF394965) : Colors.red[700], fontWeight: FontWeight.bold, fontSize: 12)),
                              Text(p["payment_date"]?.toString() ?? "", style: TextStyle(color: Colors.grey[500], fontSize: 10)),
                            ])),
                            Expanded(flex: 2, child: Text("PKR ${fmt(p["amount"])}", style: TextStyle(color: isPaid ? const Color(0xFF394965) : Colors.red[700], fontWeight: FontWeight.bold, fontSize: 12))),
                            Expanded(flex: 2, child: Text((p["payment_method"] ?? "N/A").toString().toUpperCase(), style: TextStyle(color: Colors.grey[600], fontSize: 10, fontWeight: FontWeight.w600))),
                            Expanded(flex: 2, child: _statusBadge(p["status"]?.toString() ?? "unpaid")),
                          ]),
                        );
                      }),
                    ]),
                  ),

                const SizedBox(height: 20),

                // â”€â”€ EXPORT BUTTONS â”€â”€
                Row(children: [
                  Expanded(child: ElevatedButton.icon(
                    onPressed: exportPDF,
                    icon: const Icon(Icons.picture_as_pdf, size: 18),
                    label: const Text("Download PDF"),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF212E43), foregroundColor: Colors.white, elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                  )),
                  const SizedBox(width: 10),
                  Expanded(child: ElevatedButton.icon(
                    onPressed: exportExcel,
                    icon: const Icon(Icons.table_chart, size: 18),
                    label: const Text("Export Excel"),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF394965), foregroundColor: Colors.white, elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                  )),
                ]),

                const SizedBox(height: 10),

                // Share Button
                SizedBox(width: double.infinity, child: OutlinedButton.icon(
                  onPressed: exportPDF,
                  icon: const Icon(Icons.share, size: 18),
                  label: const Text("Share Report"),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF394965), side: const BorderSide(color: Color(0xFF394965)),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                )),

                const SizedBox(height: 20),
              ]),
            ),
    );
  }

  TextStyle _headerStyle() => TextStyle(color: const Color(0xFF394965), fontWeight: FontWeight.bold, fontSize: 11);

  Widget _statCard(String value, String label, Color color, IconData icon) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: color.withOpacity(0.08), borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withOpacity(0.15)),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(height: 6),
          Text(value, style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 13), maxLines: 1, overflow: TextOverflow.ellipsis),
          const SizedBox(height: 2),
          Text(label, style: TextStyle(color: color.withOpacity(0.75), fontSize: 10, fontWeight: FontWeight.w600)),
        ]),
      ),
    );
  }

  Widget _statusBadge(String status) {
    bool isPaid = status == "paid";
    Color color = isPaid ? const Color(0xFF394965) : Colors.red[700]!;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12), borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Text(status.toUpperCase(), style: TextStyle(color: color, fontSize: 9, fontWeight: FontWeight.bold)),
    );
  }
}
