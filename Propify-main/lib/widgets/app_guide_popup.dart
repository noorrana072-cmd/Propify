import 'dart:io';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:path_provider/path_provider.dart';
import 'package:open_file/open_file.dart';
import 'package:http/http.dart' as http;
import '../api_constants.dart';

class AppGuidePopup extends StatefulWidget {
  const AppGuidePopup({super.key});

  @override
  State<AppGuidePopup> createState() => _AppGuidePopupState();
}

class _AppGuidePopupState extends State<AppGuidePopup> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  bool _dontShowAgain = false;
  bool _isDownloading = false;

  final Map<String, List<Map<String, String>>> _roleGuides = {
    'Renter': [
      {'title': 'Rent — Property Listing', 'desc': 'Open the app to land on the Rent tab. Use the Search Bar to filter by city, title, or price, and review price, beds/baths, and location.'},
      {'title': 'My Home — Active Leases', 'desc': 'Tap "My Home" from bottom nav to review properties under active lease and check lease badges & due dates.'},
      {'title': 'Property Detail & Rent Due', 'desc': 'Open any active property to check Lease Start/End dates, monthly rent, and the Rent Due card.'},
      {'title': 'Report Issue', 'desc': 'From property details, open Report Issue (Quick Action), select category, enter title/desc, and submit maintenance requests.'},
      {'title': 'Payment Screen', 'desc': 'Tap "Pay" from bottom nav to inspect pending rent due amounts and proceed with secure online payments.'},
      {'title': 'Near You — Geofencing Search', 'desc': 'Tap "Near You" and tap "Update" to fetch your location. Adjust radius (5/10/20/50 km) to find nearby listings.'},
      {'title': 'Messages & Bids', 'desc': 'Chat directly with property managers under "Chat" and track your application & bid status under "Apply".'},
    ],
    'Owner': [
      {'title': 'Dashboard & Revenue Analytics', 'desc': 'Switch to Owner Portal to monitor monthly revenue growth, total portfolio value, and quick asset summaries.'},
      {'title': 'My Properties & Listing', 'desc': 'Tap "My Assets" to filter properties, favorite listings, or tap "+" to onboard new real estate with photos & specs.'},
      {'title': 'Property Controls & Delegation', 'desc': 'From Property Details, choose to Edit, Unlist, Self-Manage, or tap "Assign Mgr" to delegate management.'},
      {'title': 'Assign Manager', 'desc': 'Search available or busy managers by name and tap "Assign Manager" to assign property oversight.'},
      {'title': 'Applications & Bid Review', 'desc': 'Tap "Apps" from bottom nav to filter applicant tabs and evaluate prospective tenant bids.'},
      {'title': 'Financial Reports & Chat', 'desc': 'Access "Reports" for income breakdowns per property, and use "Chat" to communicate directly with assigned managers.'},
    ],
    'Manager': [
      {'title': 'Portfolio Dashboard', 'desc': 'Switch to Manager Portal to oversee assigned properties, portfolio statistics, and financial performance summaries.'},
      {'title': 'Properties Oversight', 'desc': 'Tap "Props" from bottom nav to filter Self-Managed vs Assigned properties and review collection status.'},
      {'title': 'Maintenance & Job Dispatch', 'desc': 'Tap "Jobs" to filter tenant issues by status. Open issue details and tap "Assign Vendor" to dispatch service providers.'},
      {'title': 'Vendor Assignment', 'desc': 'Search available vendors by active/completed job counts and tap "Confirm Assignment" to notify the vendor.'},
      {'title': 'Rent Collection & Tracking', 'desc': 'Tap "Rent" to view Collected/Pending/Total summaries and filter unpaid rental accounts.'},
      {'title': 'Direct Communication', 'desc': 'Use "Chat" from bottom nav to communicate in real time with renters and property owners.'},
    ],
    'Vendor': [
      {'title': 'Dashboard — New Jobs', 'desc': 'Log in as Vendor to view incoming maintenance assignments. Review job details and tap "Accept Job" or "Decline".'},
      {'title': 'Job Specifications', 'desc': 'Open job cards to inspect property address, renter contact details, and issue descriptions before heading on-site.'},
      {'title': 'Active Work Orders', 'desc': 'Under "Active", tap "Start Work" to move jobs to In-Progress. Upon finishing work on-site, tap "Mark Complete".'},
      {'title': 'Job History & Profile', 'desc': 'Review finished or declined jobs under "History", and manage account status & sign-out under "Profile".'},
    ],
  };

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _handleClose() async {
    if (_dontShowAgain) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('hide_app_guide', true);
    }
    if (mounted) Navigator.pop(context);
  }

  Future<void> _downloadPDFManual() async {
    setState(() => _isDownloading = true);
    try {
      File? targetFile;

      // 1. Try fetching official pre-generated PDF from server first
      try {
        final pdfUrl = '${ApiConstants.baseUrl}PROPIFY_Guidelines.pdf';
        final response = await http.get(Uri.parse(pdfUrl)).timeout(const Duration(seconds: 5));
        if (response.statusCode == 200 && response.bodyBytes.isNotEmpty) {
          final outputDir = Platform.isAndroid
              ? Directory('/storage/emulated/0/Download')
              : await getApplicationDocumentsDirectory();
          if (!await outputDir.exists()) {
            await outputDir.create(recursive: true);
          }
          targetFile = File('${outputDir.path}/PROPIFY_Guidelines.pdf');
          await targetFile.writeAsBytes(response.bodyBytes);
        }
      } catch (e) {
        debugPrint("Server PDF fetch skipped, generating locally: $e");
      }

      // 2. Generate crisp local PDF if server download fails or offline
      if (targetFile == null || !await targetFile.exists()) {
        final pdf = pw.Document();

        pdf.addPage(
          pw.MultiPage(
            pageFormat: PdfPageFormat.a4,
            margin: const pw.EdgeInsets.all(32),
            build: (pw.Context context) {
              return [
                pw.Header(
                  level: 0,
                  child: pw.Text('PROPIFY — Official Application Guidelines',
                      style: pw.TextStyle(fontSize: 22, fontWeight: pw.FontWeight.bold, color: PdfColors.blue900)),
                ),
                pw.Paragraph(
                  text: 'Official screen-by-screen reference manual for Propify users across Renter, Owner, Manager, and Vendor portals.',
                ),
                pw.SizedBox(height: 15),
                ..._roleGuides.entries.map((entry) {
                  return pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text('${entry.key} Portal Manual',
                          style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold, color: PdfColors.blueGrey800)),
                      pw.Divider(thickness: 1),
                      pw.SizedBox(height: 8),
                      ...entry.value.map((step) {
                        return pw.Padding(
                          padding: const pw.EdgeInsets.only(bottom: 8),
                          child: pw.Row(
                            crossAxisAlignment: pw.CrossAxisAlignment.start,
                            children: [
                              pw.Container(
                                width: 5,
                                height: 5,
                                margin: const pw.EdgeInsets.only(top: 5, right: 8),
                                decoration: const pw.BoxDecoration(color: PdfColors.blueGrey500, shape: pw.BoxShape.circle),
                              ),
                              pw.Expanded(
                                child: pw.RichText(
                                  text: pw.TextSpan(
                                    children: [
                                      pw.TextSpan(
                                        text: '${step['title']}: ',
                                        style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                                      ),
                                      pw.TextSpan(text: step['desc']),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                      pw.SizedBox(height: 14),
                    ],
                  );
                }).toList(),
              ];
            },
          ),
        );

        final outputDir = Platform.isAndroid
            ? Directory('/storage/emulated/0/Download')
            : await getApplicationDocumentsDirectory();
        if (!await outputDir.exists()) {
          await outputDir.create(recursive: true);
        }
        targetFile = File('${outputDir.path}/PROPIFY_Guidelines.pdf');
        await targetFile.writeAsBytes(await pdf.save());
      }

      setState(() => _isDownloading = false);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('PROPIFY Guidelines PDF saved to ${targetFile.path}',
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontFamily: 'Poppins')),
            backgroundColor: const Color(0xFF047857),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        );
      }

      // Open the downloaded PDF
      await OpenFile.open(targetFile.path);
    } catch (e) {
      setState(() => _isDownloading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to download PDF: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  Color _getRoleColor(int index) {
    switch (index) {
      case 0: return const Color(0xFF047857); // Renter Dark Emerald
      case 1: return const Color(0xFF71717A); // Owner Zinc
      case 2: return const Color(0xFF394965); // Manager Navy
      case 3: return const Color(0xFF00ACC1); // Vendor Cyan
      default: return const Color(0xFF394965);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 500, maxHeight: 680),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(color: Colors.black.withOpacity(0.15), blurRadius: 20, offset: const Offset(0, 10))
          ],
        ),
        child: Column(
          children: [
            // Header
            Container(
              padding: const EdgeInsets.fromLTRB(24, 20, 16, 20),
              decoration: const BoxDecoration(
                color: Color(0xFF394965),
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(color: Colors.white.withOpacity(0.15), shape: BoxShape.circle),
                    child: const Icon(Icons.menu_book_rounded, color: Colors.white, size: 24),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      "PROPIFY App Guidelines",
                      style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold, fontFamily: 'Poppins'),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, color: Colors.white70),
                    onPressed: _handleClose,
                  ),
                ],
              ),
            ),

            // Intro Text
            const Padding(
              padding: EdgeInsets.fromLTRB(24, 16, 24, 10),
              child: Text(
                "Official screen-by-screen guide from E: PROPIFY_Guidelines_Compact. Select a role tab to view detailed steps.",
                textAlign: TextAlign.center,
                style: TextStyle(color: Color(0xFF7A8899), fontSize: 12.5, height: 1.4, fontFamily: 'Poppins'),
              ),
            ),

            // Tabs
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Container(
                decoration: BoxDecoration(
                  color: const Color(0xFFF4F9FA),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: TabBar(
                  controller: _tabController,
                  indicator: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(10),
                    boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 4, offset: const Offset(0, 2))],
                  ),
                  indicatorPadding: const EdgeInsets.all(4),
                  indicatorSize: TabBarIndicatorSize.tab,
                  labelColor: const Color(0xFF212E43),
                  unselectedLabelColor: const Color(0xFF7A8899),
                  labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, fontFamily: 'Poppins'),
                  unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w500, fontSize: 12, fontFamily: 'Poppins'),
                  onTap: (index) => setState(() {}),
                  tabs: const [
                    Tab(text: "Renter"),
                    Tab(text: "Owner"),
                    Tab(text: "Manager"),
                    Tab(text: "Vendor"),
                  ],
                ),
              ),
            ),

            // Tab Views
            Expanded(
              child: TabBarView(
                controller: _tabController,
                physics: const BouncingScrollPhysics(),
                children: _roleGuides.keys.map((role) {
                  final color = _getRoleColor(_roleGuides.keys.toList().indexOf(role));
                  return ListView.separated(
                    padding: const EdgeInsets.all(20),
                    itemCount: _roleGuides[role]!.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 14),
                    itemBuilder: (context, i) {
                      final step = _roleGuides[role]![i];
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 26,
                            height: 26,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(color: color.withOpacity(0.15), shape: BoxShape.circle),
                            child: Text("${i + 1}", style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 12)),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(step['title']!, style: const TextStyle(color: Color(0xFF212E43), fontWeight: FontWeight.bold, fontSize: 13.5, fontFamily: 'Poppins')),
                                const SizedBox(height: 3),
                                Text(step['desc']!, style: const TextStyle(color: Color(0xFF7A8899), fontSize: 12, height: 1.4, fontFamily: 'Poppins')),
                              ],
                            ),
                          ),
                        ],
                      );
                    },
                  );
                }).toList(),
              ),
            ),

            // Bottom Actions
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: const BorderRadius.vertical(bottom: Radius.circular(24)),
                boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 10, offset: const Offset(0, -4))],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton.icon(
                      onPressed: _isDownloading ? null : _downloadPDFManual,
                      icon: _isDownloading
                          ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                          : const Icon(Icons.picture_as_pdf_rounded, size: 20),
                      label: Text(_isDownloading ? "Downloading PDF..." : "Download PDF Guidelines"),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF394965),
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        textStyle: const TextStyle(fontWeight: FontWeight.bold, fontFamily: 'Poppins'),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SizedBox(
                        width: 24,
                        height: 24,
                        child: Checkbox(
                          value: _dontShowAgain,
                          activeColor: const Color(0xFF394965),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                          onChanged: (val) => setState(() => _dontShowAgain = val ?? false),
                        ),
                      ),
                      const SizedBox(width: 8),
                      GestureDetector(
                        onTap: () => setState(() => _dontShowAgain = !_dontShowAgain),
                        child: const Text("Don't show this again", style: TextStyle(color: Color(0xFF7A8899), fontSize: 12.5, fontFamily: 'Poppins')),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
