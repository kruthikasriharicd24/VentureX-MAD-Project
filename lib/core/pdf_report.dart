import 'dart:io';
import 'dart:typed_data';

import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';

import 'package:venturex/data/models.dart';
import 'package:venturex/logic/report.dart';

/// Styled, offline PDF export for an evaluation.
///
/// The PDF is generated entirely on the device with the `pdf` package and is
/// handed to the native share sheet through `share_plus`. No printer service,
/// upload, API key or network permission is involved.
class VxPdfReport {
  VxPdfReport._();

  static final PdfColor _ink = PdfColor.fromHex('#172033');
  static final PdfColor _muted = PdfColor.fromHex('#64748B');
  static final PdfColor _brand = PdfColor.fromHex('#4055D9');
  static final PdfColor _soft = PdfColor.fromHex('#EEF1FF');
  static final PdfColor _line = PdfColor.fromHex('#E2E8F0');

  /// Produces the standalone PDF bytes. Pure enough to unit-test without a
  /// platform channel.
  static Future<Uint8List> bytes(EvaluationEntity entity) async {
    final document = pw.Document();
    final accent = _verdictColor(entity.verdict);
    final generated = DateFormat('dd MMM yyyy, HH:mm').format(
      DateTime.fromMillisecondsSinceEpoch(entity.createdAt),
    );
    final factors = ReportFormatter.factors(entity);
    final factorWidgets = factors.isEmpty
        ? [
            _score(
              'Market demand',
              entity.marketDemand,
              _brand,
              'Based on the category and city estimates available.',
            ),
            _score(
              'Problem match',
              entity.painPointGap,
              _brand,
              'Based on how your description matches common category needs.',
            ),
            _score(
              'Room to stand out',
              100 - entity.competitionSaturation,
              _muted,
              'A higher score means more room among the recorded competitors.',
            ),
            _score(
              'Founder readiness',
              entity.feasibility,
              _brand,
              'Based on budget, team size, problem detail and revenue plan.',
            ),
          ]
        : factors
            .map((factor) => _score(
                  '${factor.name} (${(factor.weight * 100).round()}%)',
                  factor.score,
                  _brand,
                  factor.reason,
                ))
            .toList();
    final bestFitCities = ReportFormatter.bestFitCities(entity);

    document.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(34),
        header: (context) => pw.Padding(
          padding: const pw.EdgeInsets.only(bottom: 10),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(
                _t('VENTUREX  /  LOCAL SCORE REPORT'),
                style: pw.TextStyle(
                  fontSize: 9,
                  fontWeight: pw.FontWeight.bold,
                  color: _brand,
                ),
              ),
              pw.Text(
                _t('Score from your inputs and available feedback'),
                style: pw.TextStyle(fontSize: 8, color: _muted),
              ),
            ],
          ),
        ),
        footer: (context) => pw.Container(
          margin: const pw.EdgeInsets.only(top: 12),
          padding: const pw.EdgeInsets.only(top: 8),
          decoration: pw.BoxDecoration(
              border: pw.Border(top: pw.BorderSide(color: _line))),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(
                _t('Generated on this device - $generated'),
                style: pw.TextStyle(fontSize: 8, color: _muted),
              ),
              pw.Text(
                _t('Page ${context.pageNumber} of ${context.pagesCount}'),
                style: pw.TextStyle(fontSize: 8, color: _muted),
              ),
            ],
          ),
        ),
        build: (context) => <pw.Widget>[
          _hero(entity, accent, generated),
          pw.SizedBox(height: 16),
          _section('Score breakdown', factorWidgets),
          if (bestFitCities.isNotEmpty) ...[
            pw.SizedBox(height: 14),
            _section(
              'Best-fit cities',
              bestFitCities
                  .map((city) => _field(
                        '${city.label} · ${city.score.round()}/100',
                        '${city.reason} Demand ${city.demand}/100; ${city.competitorCount} listed competitors; ecosystem ${city.ecosystem}/100; audience fit ${city.audienceFit}/100.',
                      ))
                  .toList(),
            ),
          ],
          pw.SizedBox(height: 14),
          _section('Idea inputs', [
            _field('Problem', _t(entity.problemStatement)),
            _field('Audience', _t(entity.targetAudience)),
            _field('Revenue', _t(entity.revenueModel)),
            _field('Budget / team',
                _t('${entity.budget.toInt()} / ${entity.teamSize}')),
            _field(
              'Selected city',
              _t(entity.selectedCity.isEmpty
                  ? 'Not selected; best-fit city used'
                  : entity.selectedCity),
            ),
          ]),
          pw.SizedBox(height: 14),
          _section(
            'TAM / SAM / SOM and unit economics',
            ReportFormatter.validationSummary(entity)
                .map(
                  (line) => pw.Padding(
                    padding: const pw.EdgeInsets.only(bottom: 5),
                    child: pw.Text(
                      _t(line),
                      style: pw.TextStyle(fontSize: 9, color: _ink),
                    ),
                  ),
                )
                .toList(),
          ),
          pw.SizedBox(height: 14),
          _section('Recommendations', _bullets(entity.recommendations)),
          pw.SizedBox(height: 14),
          _section('Competitors in the bundled dataset', _competitors(entity)),
          pw.SizedBox(height: 14),
          if (ReportFormatter.themes(entity).isNotEmpty) ...[
            _section('Common review feedback', _themes(entity)),
            pw.SizedBox(height: 14),
          ],
          _section('How input changes affect the score', _sensitivity(entity)),
          if (ReportFormatter.painPoints(entity).isNotEmpty) ...[
            pw.SizedBox(height: 14),
            _section('Common complaints', _painPoints(entity)),
          ],
        ],
      ),
    );
    return document.save();
  }

  /// Writes the report into the app's temporary directory and returns the file.
  /// The file is never uploaded; only the share sheet receives its path.
  static Future<File> write(EvaluationEntity entity) async {
    final directory = await getTemporaryDirectory();
    final name = _t(entity.ideaName)
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
        .replaceAll(RegExp(r'^-+|-+$'), '');
    final file = File(
      '${directory.path}${Platform.pathSeparator}venturex-${name.isEmpty ? 'report' : name}-${entity.id}.pdf',
    );
    await file.writeAsBytes(await bytes(entity), flush: true);
    return file;
  }

  /// Opens the native share sheet with the styled PDF attached.
  static Future<void> share(EvaluationEntity entity) async {
    final file = await write(entity);
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path)],
        text: _t('VentureX report - ${entity.ideaName}'),
        subject: _t('VentureX report - ${entity.ideaName}'),
      ),
    );
  }

  static pw.Widget _hero(
    EvaluationEntity entity,
    PdfColor accent,
    String generated,
  ) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(18),
      decoration: pw.BoxDecoration(
        color: _soft,
        borderRadius: pw.BorderRadius.circular(12),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            _t('${entity.category.toUpperCase()}  /  VERDICT'),
            style: pw.TextStyle(
                fontSize: 9, fontWeight: pw.FontWeight.bold, color: _brand),
          ),
          pw.SizedBox(height: 4),
          pw.Text(
            _t(entity.ideaName),
            style: pw.TextStyle(
                fontSize: 22, fontWeight: pw.FontWeight.bold, color: _ink),
          ),
          pw.SizedBox(height: 10),
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.end,
            children: [
              pw.Text(
                _t('${entity.viabilityScore.toInt()}/100'),
                style: pw.TextStyle(
                    fontSize: 30,
                    fontWeight: pw.FontWeight.bold,
                    color: accent),
              ),
              pw.SizedBox(width: 12),
              pw.Padding(
                padding: const pw.EdgeInsets.only(bottom: 6),
                child: pw.Container(
                  padding: const pw.EdgeInsets.symmetric(
                      horizontal: 10, vertical: 4),
                  decoration: pw.BoxDecoration(
                    color: accent,
                    borderRadius: pw.BorderRadius.circular(20),
                  ),
                  child: pw.Text(
                    _t(entity.verdict.toUpperCase()),
                    style: const pw.TextStyle(
                        fontSize: 10, color: PdfColors.white),
                  ),
                ),
              ),
            ],
          ),
          pw.SizedBox(height: 6),
          pw.Text(
            _t('Confidence: ${entity.confidenceLevel} · estimated score range: '
                '${entity.confidenceLow.toInt()} - '
                '${entity.confidenceHigh.toInt()} / 100. This is a guide, '
                'not a chance of success.'),
            style: pw.TextStyle(fontSize: 9, color: _muted),
          ),
        ],
      ),
    );
  }

  static pw.Widget _section(String title, List<pw.Widget> children) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Row(
          children: [
            pw.Container(width: 4, height: 14, color: _brand),
            pw.SizedBox(width: 8),
            pw.Text(
              _t(title.toUpperCase()),
              style: pw.TextStyle(
                  fontSize: 11, fontWeight: pw.FontWeight.bold, color: _ink),
            ),
          ],
        ),
        pw.SizedBox(height: 8),
        ...children,
      ],
    );
  }

  static pw.Widget _score(
    String label,
    double value,
    PdfColor color,
    String explanation,
  ) {
    final width = (value.clamp(0, 100) / 100 * 360).round();
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 7),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(_t(label), style: pw.TextStyle(fontSize: 9, color: _ink)),
              pw.Text(_t('${value.toInt()}/100'),
                  style: pw.TextStyle(
                      fontSize: 9,
                      fontWeight: pw.FontWeight.bold,
                      color: color)),
            ],
          ),
          pw.SizedBox(height: 3),
          pw.Container(
            height: 5,
            width: width.toDouble(),
            decoration: pw.BoxDecoration(
              color: color,
              borderRadius: pw.BorderRadius.circular(3),
            ),
          ),
          pw.SizedBox(height: 3),
          pw.Text(_t(explanation),
              style: pw.TextStyle(fontSize: 8, color: _muted)),
        ],
      ),
    );
  }

  static pw.Widget _field(String label, String value) => pw.Padding(
        padding: const pw.EdgeInsets.only(bottom: 5),
        child: pw.RichText(
          text: pw.TextSpan(children: [
            pw.TextSpan(
              text: _t('$label: '),
              style: pw.TextStyle(
                  fontSize: 9, fontWeight: pw.FontWeight.bold, color: _ink),
            ),
            pw.TextSpan(
              text: value,
              style: pw.TextStyle(fontSize: 9, color: _muted),
            ),
          ]),
        ),
      );

  static List<pw.Widget> _bullets(String source) {
    final lines = source
        .split('\n')
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty)
        .toList();
    if (lines.isEmpty) {
      return [
        pw.Text(_t('No recommendations recorded.'),
            style: pw.TextStyle(fontSize: 9, color: _muted))
      ];
    }
    return [
      for (final line in lines)
        pw.Padding(
          padding: const pw.EdgeInsets.only(bottom: 4),
          child: pw.Text(_t('- $line'),
              style: pw.TextStyle(fontSize: 9, color: _ink)),
        ),
    ];
  }

  static List<pw.Widget> _competitors(EvaluationEntity entity) {
    final competitors = ReportFormatter.competitors(entity).take(3).toList();
    if (competitors.isEmpty) {
      return [
        pw.Text(_t('No competitor snapshots are listed in this category.'),
            style: pw.TextStyle(fontSize: 9, color: _muted))
      ];
    }
    return [
      for (var i = 0; i < competitors.length; i++)
        pw.Padding(
          padding: const pw.EdgeInsets.only(bottom: 5),
          child: pw.Text(
            _t('${i + 1}. ${competitors[i].name} - '
                '${competitors[i].category}'
                '${competitors[i].city.isEmpty ? '' : ', ${competitors[i].city}'}'
                '${competitors[i].stage.isEmpty ? '' : ', ${competitors[i].stage}'}'
                '${competitors[i].foundedYear == null ? '' : ', founded ${competitors[i].foundedYear}'}'
                '${competitors[i].localReviewCount == 0 ? '' : ', ${competitors[i].localReviewCount} matching local reviews'}'
                '${competitors[i].description.isEmpty ? '' : '. ${competitors[i].description}'}'),
            style: pw.TextStyle(fontSize: 9, color: _ink),
          ),
        ),
    ];
  }

  static List<pw.Widget> _themes(EvaluationEntity entity) {
    final themes = ReportFormatter.themes(entity).take(3).toList();
    if (themes.isEmpty) {
      return [
        pw.Text(_t('No verified reviewer feedback in this category yet.'),
            style: pw.TextStyle(fontSize: 9, color: _muted))
      ];
    }
    return [
      for (var i = 0; i < themes.length; i++)
        pw.Padding(
          padding: const pw.EdgeInsets.only(bottom: 5),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                _t('${i + 1}. ${themes[i].label} - ${themes[i].mentions} '
                    'mentions in published reviews'),
                style: pw.TextStyle(
                    fontSize: 9, fontWeight: pw.FontWeight.bold, color: _ink),
              ),
              if (themes[i].representative.isNotEmpty)
                pw.Text(_t('"${themes[i].representative}"'),
                    style: pw.TextStyle(fontSize: 8, color: _muted)),
            ],
          ),
        ),
    ];
  }

  static List<pw.Widget> _sensitivity(EvaluationEntity entity) {
    final factors = ReportFormatter.sensitivity(entity).take(4).toList();
    if (factors.isEmpty) {
      return [
        pw.Text(_t('No input comparison is available for this report.'),
            style: pw.TextStyle(fontSize: 9, color: _muted))
      ];
    }
    return [
      for (final factor in factors)
        pw.Padding(
          padding: const pw.EdgeInsets.only(bottom: 4),
          child: pw.Text(
            _t('- ${factor.name}: ${factor.low.toInt()} to '
                '${factor.high.toInt()} (${factor.delta >= 0 ? '+' : ''}'
                '${factor.delta.toInt()} points)'),
            style: pw.TextStyle(fontSize: 9, color: _ink),
          ),
        ),
    ];
  }

  static List<pw.Widget> _painPoints(EvaluationEntity entity) {
    final points = ReportFormatter.painPoints(entity).take(3).toList();
    if (points.isEmpty) {
      return [
        pw.Text(_t('No verified reviewer feedback is available yet.'),
            style: pw.TextStyle(fontSize: 9, color: _muted))
      ];
    }
    return [
      for (var i = 0; i < points.length; i++)
        pw.Padding(
          padding: const pw.EdgeInsets.only(bottom: 4),
          child: pw.Text(
            _t('${i + 1}. ${points[i].aspect} - ${points[i].mentions} '
                'mentions in published reviews'),
            style: pw.TextStyle(fontSize: 9, color: _ink),
          ),
        ),
    ];
  }

  static PdfColor _verdictColor(String verdict) => switch (verdict) {
        'Go' => PdfColor.fromHex('#12805C'),
        'Tweak' => PdfColor.fromHex('#B45309'),
        _ => PdfColor.fromHex('#B42318'),
      };

  /// Base-14 PDF fonts do not include smart punctuation or the rupee glyph.
  static String _t(String value) => value
      .replaceAll('—', ' - ')
      .replaceAll('–', ' - ')
      .replaceAll('•', '-')
      .replaceAll('₹', 'INR ')
      .replaceAll('★', '*')
      .replaceAll(RegExp(r'[\u2018\u2019]'), "'")
      .replaceAll(RegExp(r'[\u201C\u201D]'), '"')
      .replaceAll(RegExp(r'[^\x09\x0A\x0D\x20-\x7E]'), '');
}
