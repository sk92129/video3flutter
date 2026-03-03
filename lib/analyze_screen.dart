import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class AnalyzeScreen extends StatefulWidget {
  const AnalyzeScreen({super.key});

  @override
  State<AnalyzeScreen> createState() => _AnalyzeScreenState();
}

class _AnalyzeScreenState extends State<AnalyzeScreen> {
  bool _isLoading = false;
  String? _errorMessage;
  String? _rawSummaryMarkdown;
  Map<String, List<_AccuracyMetricRow>> _metricsBySection = {};

  Future<void> _fetchAccuracy() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _rawSummaryMarkdown = null;
      _metricsBySection = {};
    });

    try {
      final response = await http.get(
        Uri.parse('http://192.168.1.22:8000/api/accuracy'),
      );

      if (!mounted) {
        return;
      }

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final dynamic decoded = jsonDecode(response.body);
        final String? summaryMarkdown = decoded is Map<String, dynamic>
            ? decoded['accuracy_summary_markdown'] as String?
            : null;

        setState(() {
          if (summaryMarkdown != null && summaryMarkdown.trim().isNotEmpty) {
            _rawSummaryMarkdown = summaryMarkdown;
            _metricsBySection = _parseAccuracyTables(summaryMarkdown);
          } else {
            _rawSummaryMarkdown = const JsonEncoder.withIndent(
              '  ',
            ).convert(decoded);
          }
        });
      } else {
        setState(() {
          _errorMessage =
              'Request failed (${response.statusCode}): ${response.body}';
        });
      }
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _errorMessage = 'Failed to connect to API: $error';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Map<String, List<_AccuracyMetricRow>> _parseAccuracyTables(String markdown) {
    final Map<String, List<_AccuracyMetricRow>> parsed = {};
    final lines = markdown.split('\n');
    String? currentSection;
    final rowRegex = RegExp(
      r'^- ([^:]+): MAE \*\*([0-9.\-]+)\*\*, RMSE \*\*([0-9.\-]+)\*\*, R2 \*\*([0-9.\-]+)\*\*$',
    );

    for (final line in lines) {
      if (line.startsWith('## ') && line.contains('Backtest')) {
        currentSection = line.replaceFirst('## ', '').trim();
        parsed.putIfAbsent(currentSection, () => []);
        continue;
      }

      if (currentSection == null) {
        continue;
      }

      final match = rowRegex.firstMatch(line.trim());
      if (match != null) {
        parsed[currentSection]!.add(
          _AccuracyMetricRow(
            metricName: match.group(1)!,
            mae: match.group(2)!,
            rmse: match.group(3)!,
            r2: match.group(4)!,
          ),
        );
      }
    }

    return parsed;
  }

  Widget _buildMetricTable(String sectionTitle, List<_AccuracyMetricRow> rows) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          sectionTitle,
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
        ),
        const SizedBox(height: 8),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: DataTable(
            columns: const [
              DataColumn(label: Text('Metric')),
              DataColumn(label: Text('MAE')),
              DataColumn(label: Text('RMSE')),
              DataColumn(label: Text('R2')),
            ],
            rows: rows
                .map(
                  (row) => DataRow(
                    cells: [
                      DataCell(Text(row.metricName)),
                      DataCell(Text(row.mae)),
                      DataCell(Text(row.rmse)),
                      DataCell(Text(row.r2)),
                    ],
                  ),
                )
                .toList(),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Analyze')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FilledButton(
              onPressed: _isLoading ? null : _fetchAccuracy,
              child: _isLoading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Fetch'),
            ),
            const SizedBox(height: 16),
            if (_errorMessage != null)
              Text(
                _errorMessage!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            if (_rawSummaryMarkdown != null) ...[
              const Text(
                'Prediction Accuracy (2020-2025):',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              if (_metricsBySection.isNotEmpty)
                ..._metricsBySection.entries.expand((entry) {
                  return [
                    _buildMetricTable(entry.key, entry.value),
                    const SizedBox(height: 16),
                  ];
                }),
              if (_metricsBySection.isEmpty)
                SelectableText(_rawSummaryMarkdown!),
            ],
          ],
        ),
      ),
    );
  }
}

class _AccuracyMetricRow {
  const _AccuracyMetricRow({
    required this.metricName,
    required this.mae,
    required this.rmse,
    required this.r2,
  });

  final String metricName;
  final String mae;
  final String rmse;
  final String r2;
}
