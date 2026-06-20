import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../db/database.dart'; // To get MachinePart and Profit logs
import 'format_helper.dart';

class PdfExportHelper {
  static Future<void> exportMaintenanceLog(List<MachinePart> logs, double totalCost, double fuelCost, double repairsCost, String operatorName) async {
    final pdf = pw.Document();

    final font = await PdfGoogleFonts.notoSansRegular();
    
    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        build: (pw.Context context) => [
          pw.Header(
            level: 0,
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text('HarvestMate', style: pw.TextStyle(font: font, fontSize: 24, fontWeight: pw.FontWeight.bold, color: PdfColors.green)),
                pw.Text('Maintenance Log', style: pw.TextStyle(font: font, fontSize: 18, color: PdfColors.grey700)),
              ],
            )
          ),
          pw.SizedBox(height: 10),
          pw.Text('Operator: $operatorName', style: pw.TextStyle(font: font, fontSize: 14)),
          pw.Text('Date: ${DateTime.now().toLocal().toString().split(' ')[0]}', style: pw.TextStyle(font: font, fontSize: 14)),
          pw.SizedBox(height: 20),
          
          // Stats row
          pw.Container(
            padding: const pw.EdgeInsets.all(10),
            decoration: pw.BoxDecoration(
              color: PdfColors.grey200,
              borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceEvenly,
              children: [
                _buildStatItem('Total Spend', 'Rs ${FormatHelper.money(totalCost)}', font),
                _buildStatItem('Fuel', 'Rs ${FormatHelper.money(fuelCost)}', font),
                _buildStatItem('Repairs', 'Rs ${FormatHelper.money(repairsCost)}', font),
              ]
            )
          ),
          pw.SizedBox(height: 20),
          
          pw.TableHelper.fromTextArray(
            headerStyle: pw.TextStyle(font: font, fontWeight: pw.FontWeight.bold, color: PdfColors.white),
            headerDecoration: const pw.BoxDecoration(color: PdfColors.orange),
            cellStyle: pw.TextStyle(font: font),
            cellAlignment: pw.Alignment.centerLeft,
            headers: ['Date', 'Category', 'Job/Note', 'Cost (Rs)'],
            data: logs.map((l) {
              String category = 'Other';
              String cleanNote = l.notes;
              if (l.notes.startsWith('[Fuel]')) { category = 'Fuel'; cleanNote = l.notes.replaceFirst('[Fuel]', '').trim(); }
              else if (l.notes.startsWith('[Repair]')) { category = 'Repair'; cleanNote = l.notes.replaceFirst('[Repair]', '').trim(); }
              else if (l.notes.startsWith('[Spare Part]')) { category = 'Spare Part'; cleanNote = l.notes.replaceFirst('[Spare Part]', '').trim(); }
              else if (l.notes.startsWith('[Other]')) { category = 'Other'; cleanNote = l.notes.replaceFirst('[Other]', '').trim(); }
              return [
                l.repairDate.toString().split(' ')[0],
                category,
                cleanNote,
                FormatHelper.money(l.cost),
              ];
            }).toList(),
          )
        ],
      ),
    );

    await Printing.sharePdf(bytes: await pdf.save(), filename: 'Maintenance_Log_${DateTime.now().millisecondsSinceEpoch}.pdf');
  }

  static Future<void> exportProfitLog(List<dynamic> logs, double totalIncome, double totalExpense, double netProfit, String operatorName) async {
    final pdf = pw.Document();
    final font = await PdfGoogleFonts.notoSansRegular();

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        build: (pw.Context context) => [
          pw.Header(
            level: 0,
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text('HarvestMate', style: pw.TextStyle(font: font, fontSize: 24, fontWeight: pw.FontWeight.bold, color: PdfColors.green)),
                pw.Text('Profit Dashboard', style: pw.TextStyle(font: font, fontSize: 18, color: PdfColors.grey700)),
              ],
            )
          ),
          pw.SizedBox(height: 10),
          pw.Text('Operator: $operatorName', style: pw.TextStyle(font: font, fontSize: 14)),
          pw.Text('Date: ${DateTime.now().toLocal().toString().split(' ')[0]}', style: pw.TextStyle(font: font, fontSize: 14)),
          pw.SizedBox(height: 20),
          
          pw.Container(
            padding: const pw.EdgeInsets.all(10),
            decoration: pw.BoxDecoration(
              color: PdfColors.grey200,
              borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceEvenly,
              children: [
                _buildStatItem('Total Income', 'Rs ${FormatHelper.money(totalIncome)}', font, color: PdfColors.green),
                _buildStatItem('Total Expenses', 'Rs ${FormatHelper.money(totalExpense)}', font, color: PdfColors.red),
                _buildStatItem('Net Profit', 'Rs ${FormatHelper.money(netProfit)}', font, color: netProfit >= 0 ? PdfColors.green : PdfColors.red),
              ]
            )
          ),
          pw.SizedBox(height: 20),
        ],
      ),
    );

    await Printing.sharePdf(bytes: await pdf.save(), filename: 'Profit_Report_${DateTime.now().millisecondsSinceEpoch}.pdf');
  }

  static pw.Widget _buildStatItem(String label, String value, pw.Font font, {PdfColor color = PdfColors.black}) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.center,
      children: [
        pw.Text(label, style: pw.TextStyle(font: font, fontSize: 12, color: PdfColors.grey700)),
        pw.SizedBox(height: 4),
        pw.Text(value, style: pw.TextStyle(font: font, fontSize: 16, fontWeight: pw.FontWeight.bold, color: color)),
      ]
    );
  }

  static Future<void> exportJobInvoice(Job job, Farmer farmer, List<Worker> allWorkers, List<JobWorker> jobWorkers, String cropName, String operatorName) async {
    final pdf = pw.Document();
    final font = await PdfGoogleFonts.notoSansRegular();
    final fontBold = await PdfGoogleFonts.notoSansBold();

    final isProfit = job.netProfit >= 0;

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (pw.Context context) => [
          // Header
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text('INVOICE', style: pw.TextStyle(font: fontBold, fontSize: 32, color: PdfColors.green800, letterSpacing: 2)),
                  pw.SizedBox(height: 4),
                  pw.Text('HarvestMate Services', style: pw.TextStyle(font: font, fontSize: 14, color: PdfColors.grey700)),
                  pw.SizedBox(height: 2),
                  pw.Text('Operator: $operatorName', style: pw.TextStyle(font: font, fontSize: 12, color: PdfColors.grey600)),
                ],
              ),
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  pw.Text('Date', style: pw.TextStyle(font: fontBold, fontSize: 12, color: PdfColors.grey600)),
                  pw.Text(job.jobDate.toString().split(' ')[0], style: pw.TextStyle(font: font, fontSize: 12)),
                  pw.SizedBox(height: 8),
                  pw.Text('Status', style: pw.TextStyle(font: fontBold, fontSize: 12, color: PdfColors.grey600)),
                  pw.Text(job.status.toUpperCase(), style: pw.TextStyle(font: fontBold, fontSize: 12, color: job.status == 'completed' ? PdfColors.green : PdfColors.orange)),
                ],
              ),
            ],
          ),
          pw.SizedBox(height: 30),

          // Bill To
          pw.Container(
            padding: const pw.EdgeInsets.all(15),
            decoration: pw.BoxDecoration(
              color: PdfColors.grey100,
              borderRadius: pw.BorderRadius.circular(8),
              border: pw.Border.all(color: PdfColors.grey300),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text('BILL TO', style: pw.TextStyle(font: fontBold, fontSize: 12, color: PdfColors.grey600)),
                    pw.SizedBox(height: 4),
                    pw.Text(farmer.name, style: pw.TextStyle(font: fontBold, fontSize: 16)),
                    pw.Text('+92 ${farmer.phone.replaceAll(RegExp(r"^\+?92"), "")}', style: pw.TextStyle(font: font, fontSize: 12)),
                    if (farmer.address.isNotEmpty)
                      pw.Text(farmer.address, style: pw.TextStyle(font: font, fontSize: 12)),
                  ],
                ),
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                  children: [
                    pw.Text('CROP DETAILS', style: pw.TextStyle(font: fontBold, fontSize: 12, color: PdfColors.grey600)),
                    pw.SizedBox(height: 4),
                    pw.Text(cropName, style: pw.TextStyle(font: fontBold, fontSize: 16)),
                    pw.Text('${job.acres.toStringAsFixed(1)} Acres', style: pw.TextStyle(font: font, fontSize: 12)),
                  ],
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 30),

          // Invoice Items Table
          pw.Text('Service Details', style: pw.TextStyle(font: fontBold, fontSize: 14)),
          pw.SizedBox(height: 10),
          pw.TableHelper.fromTextArray(
            headerStyle: pw.TextStyle(font: fontBold, color: PdfColors.white),
            headerDecoration: const pw.BoxDecoration(color: PdfColors.green700),
            cellStyle: pw.TextStyle(font: font),
            cellAlignment: pw.Alignment.centerRight,
            cellAlignments: {0: pw.Alignment.centerLeft},
            headers: ['Description', 'Rate/Qty', 'Amount (Rs)'],
            data: [
              ['Harvesting Services (${job.acres.toStringAsFixed(1)} Acres)', 'Rs ${job.ratePerAcre.toStringAsFixed(0)}/Acre', FormatHelper.money(job.totalIncome)],
              ['Fuel Cost (${job.fuelLiters.toStringAsFixed(1)} L)', 'Rs ${job.fuelPricePerLiter.toStringAsFixed(0)}/L', '- ${FormatHelper.money(job.fuelCost)}'],
              ['Parts Cost', '-', '- ${FormatHelper.money(job.partsCost)}'],
              ['Other Expenses', '-', '- ${FormatHelper.money(job.otherExpenses)}'],
              ['Worker Wages', '-', '- ${FormatHelper.money(job.workerWages)}'],
            ],
          ),
          pw.SizedBox(height: 20),

          // Total Section
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.end,
            children: [
              pw.Container(
                width: 200,
                child: pw.Column(
                  children: [
                    pw.Row(
                      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                      children: [
                        pw.Text('Total Income:', style: pw.TextStyle(font: fontBold)),
                        pw.Text('Rs ${FormatHelper.money(job.totalIncome)}', style: pw.TextStyle(font: font)),
                      ],
                    ),
                    pw.SizedBox(height: 5),
                    pw.Row(
                      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                      children: [
                        pw.Text('Total Expenses:', style: pw.TextStyle(font: fontBold, color: PdfColors.red)),
                        pw.Text('Rs ${FormatHelper.money(job.totalExpense)}', style: pw.TextStyle(font: font, color: PdfColors.red)),
                      ],
                    ),
                    pw.Divider(color: PdfColors.grey400),
                    pw.Row(
                      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                      children: [
                        pw.Text('Net Profit:', style: pw.TextStyle(font: fontBold, fontSize: 16)),
                        pw.Text('Rs ${FormatHelper.money(job.netProfit)}', style: pw.TextStyle(font: fontBold, fontSize: 16, color: isProfit ? PdfColors.green : PdfColors.red)),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),

          // Workers List (if any)
          if (jobWorkers.isNotEmpty) ...[
            pw.SizedBox(height: 30),
            pw.Text('Workers Involved', style: pw.TextStyle(font: fontBold, fontSize: 14)),
            pw.SizedBox(height: 10),
            pw.TableHelper.fromTextArray(
              headerStyle: pw.TextStyle(font: fontBold, color: PdfColors.white, fontSize: 10),
              headerDecoration: const pw.BoxDecoration(color: PdfColors.grey600),
              cellStyle: pw.TextStyle(font: font, fontSize: 10),
              cellAlignment: pw.Alignment.centerLeft,
              headers: ['Name', 'Days Worked', 'Wages (Rs)'],
              data: jobWorkers.map((jw) {
                final worker = allWorkers.firstWhere((w) => w.id == jw.workerId, orElse: () => allWorkers.first);
                return [
                  worker.name,
                  jw.daysWorked.toString(),
                  FormatHelper.money(jw.wagesAmount),
                ];
              }).toList(),
            ),
          ],

          if (job.notes.isNotEmpty) ...[
            pw.SizedBox(height: 30),
            pw.Text('Notes', style: pw.TextStyle(font: fontBold, fontSize: 12, color: PdfColors.grey600)),
            pw.SizedBox(height: 4),
            pw.Text(job.notes, style: pw.TextStyle(font: font, fontSize: 12)),
          ],

          // Footer
          pw.Spacer(),
          pw.Divider(color: PdfColors.grey300),
          pw.SizedBox(height: 10),
          pw.Center(
            child: pw.Text('Thank you for using HarvestMate!', style: pw.TextStyle(font: font, fontSize: 10, color: PdfColors.grey600)),
          ),
          pw.Center(
            child: pw.Text('Generated on ${DateTime.now().toLocal().toString().split('.')[0]}', style: pw.TextStyle(font: font, fontSize: 8, color: PdfColors.grey500)),
          ),
        ],
      ),
    );

    await Printing.sharePdf(bytes: await pdf.save(), filename: 'Invoice_${farmer.name}_$cropName.pdf');
  }
}
