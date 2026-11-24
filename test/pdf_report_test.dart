import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

import 'package:venturex/core/pdf_report.dart';
import 'package:venturex/data/models.dart';

EvaluationEntity _sample() => EvaluationEntity(
      id: 7,
      userId: 1,
      ideaName: 'StudyLoop',
      category: 'Education',
      problemStatement: 'Students lose track of study sessions.',
      targetAudience: 'University students',
      revenueModel: 'Freemium subscription',
      budget: 85000,
      teamSize: 3,
      marketDemand: 72,
      painPointGap: 64,
      competitionSaturation: 55,
      feasibility: 68,
      viabilityScore: 61,
      verdict: 'Tweak',
      recommendations: 'Interview ten students.\nSharpen the positioning.',
      competitors: 'StudyBuddy|0.78|4|Education|12.4|study|sessions',
      painPoints: 'focus|8|0.42',
      createdAt: 1700000000000,
      confidenceLow: 48,
      confidenceHigh: 74,
      stability: 'Medium',
      sensitivity: jsonEncode([
        {'name': 'Budget', 'low': 58, 'high': 65, 'delta': 7, 'detail': 'more budget'}
      ]),
      themes: jsonEncode([
        {
          'label': 'Too many notifications',
          'mentions': 6,
          'share': 0.4,
          'representative': 'Alerts are constant',
          'keywords': ['alerts']
        }
      ]),
    );

void main() {
  test('PDF report is generated offline as valid PDF bytes', () async {
    final Uint8List bytes = await VxPdfReport.bytes(_sample());

    expect(bytes.isNotEmpty, isTrue);
    expect(ascii.decode(bytes.sublist(0, 5)), '%PDF-');
    expect(bytes.length, greaterThan(1000));
  });
}
