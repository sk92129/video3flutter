import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class PredictScreen extends StatefulWidget {
  const PredictScreen({super.key});

  @override
  State<PredictScreen> createState() => _PredictScreenState();
}

class _PredictScreenState extends State<PredictScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _dateController = TextEditingController();

  bool _isLoading = false;
  String? _errorMessage;
  Map<String, dynamic>? _prediction;
  String? _rawApiResponse;

  @override
  void dispose() {
    _dateController.dispose();
    super.dispose();
  }

  Future<void> _submitPrediction() async {
    final isValid = _formKey.currentState?.validate() ?? false;
    if (!isValid) {
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _prediction = null;
      _rawApiResponse = null;
    });

    try {
      final response = await http.post(
        Uri.parse('http://192.168.1.22:8000/api/predict'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'date': _dateController.text.trim()}),
      );

      if (!mounted) {
        return;
      }

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final dynamic decoded = jsonDecode(response.body);
        debugPrint(decoded.toString());
        if (decoded is Map<String, dynamic> && decoded['prediction'] is Map) {
          setState(() {
            _prediction = Map<String, dynamic>.from(
              decoded['prediction'] as Map,
            );
          });
        } else {
          final encoder = const JsonEncoder.withIndent('  ');
          setState(() {
            _rawApiResponse = encoder.convert(decoded);
          });
        }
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

  String? _validateDate(String? value) {
    final raw = value?.trim() ?? '';
    final dateRegex = RegExp(r'^\d{4}-\d{2}-\d{2}$');

    if (raw.isEmpty) {
      return 'Date is required';
    }
    if (!dateRegex.hasMatch(raw)) {
      return 'Use format YYYY-mm-dd';
    }
    if (DateTime.tryParse(raw) == null) {
      return 'Enter a valid date';
    }

    return null;
  }

  double _toDouble(dynamic value) {
    if (value is num) {
      return value.toDouble();
    }
    return double.tryParse(value?.toString() ?? '') ?? 0.0;
  }

  Widget _buildWindDirection(double directionDeg) {
    return Row(
      children: [
        Container(
          width: 64,
          height: 64,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: Colors.blueGrey.shade200),
          ),
          child: Center(
            child: Transform.rotate(
              angle: directionDeg * math.pi / 180.0,
              child: const Icon(Icons.navigation, size: 30, color: Colors.blue),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            '${directionDeg.toStringAsFixed(2)} deg',
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final prediction = _prediction;

    return Scaffold(
      appBar: AppBar(title: const Text('Predict')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _dateController,
                decoration: const InputDecoration(
                  labelText: 'Date (YYYY-mm-dd)',
                  border: OutlineInputBorder(),
                ),
                keyboardType: TextInputType.datetime,
                validator: _validateDate,
              ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: _isLoading ? null : _submitPrediction,
                child: _isLoading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Submit'),
              ),
              const SizedBox(height: 16),
              if (_errorMessage != null)
                Text(
                  _errorMessage!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              if (prediction != null) ...[
                const Text(
                  'Miami Weather Prediction:',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                Chip(
                  avatar: const Icon(Icons.calendar_today, size: 16),
                  label: Text('${prediction['date'] ?? 'Unknown date'}'),
                ),
                const SizedBox(height: 8),
                _WeatherStatCard(
                  title: 'Humidity',
                  valueText:
                      '${_toDouble(prediction['predicted_humidity_pct']).toStringAsFixed(2)}%',
                  icon: Icons.water_drop,
                  color: Colors.blue,
                  progress:
                      (_toDouble(prediction['predicted_humidity_pct']) / 100)
                          .clamp(0.0, 1.0),
                ),
                const SizedBox(height: 10),
                _WeatherStatCard(
                  title: 'Hurricane Probability 🌀',
                  valueText:
                      '${(_toDouble(prediction['predicted_hurricane_probability']) * 100).toStringAsFixed(2)}%',
                  icon: Icons.warning_amber_rounded,
                  color: Colors.deepOrange,
                  progress: _toDouble(
                    prediction['predicted_hurricane_probability'],
                  ).clamp(0.0, 1.0),
                ),
                const SizedBox(height: 10),
                _WeatherStatCard(
                  title: 'Rainfall',
                  valueText:
                      '${_toDouble(prediction['predicted_rain_mm']).toStringAsFixed(2)} mm',
                  icon: Icons.umbrella,
                  color: Colors.indigo,
                  progress: (_toDouble(prediction['predicted_rain_mm']) / 100)
                      .clamp(0.0, 1.0),
                ),
                const SizedBox(height: 10),
                _WeatherStatCard(
                  title: 'Temperature',
                  valueText:
                      '${_toDouble(prediction['predicted_temperature_c']).toStringAsFixed(2)} C',
                  icon: Icons.thermostat,
                  color: Colors.redAccent,
                  progress:
                      ((_toDouble(prediction['predicted_temperature_c']) + 10) /
                              55)
                          .clamp(0.0, 1.0),
                ),
                const SizedBox(height: 10),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Icon(Icons.air, color: Colors.teal),
                            SizedBox(width: 8),
                            Text(
                              'Wind',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 16,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        _buildWindDirection(
                          _toDouble(prediction['predicted_wind_direction_deg']),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Speed: ${_toDouble(prediction['predicted_wind_speed_mps']).toStringAsFixed(2)} m/s',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 6),
                        LinearProgressIndicator(
                          value:
                              (_toDouble(
                                        prediction['predicted_wind_speed_mps'],
                                      ) /
                                      20)
                                  .clamp(0.0, 1.0),
                          minHeight: 8,
                          borderRadius: BorderRadius.circular(6),
                          color: Colors.teal,
                          backgroundColor: Colors.teal.withOpacity(0.2),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              if (_rawApiResponse != null) ...[
                const SizedBox(height: 8),
                SelectableText(_rawApiResponse!),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _WeatherStatCard extends StatelessWidget {
  const _WeatherStatCard({
    required this.title,
    required this.valueText,
    required this.icon,
    required this.color,
    required this.progress,
  });

  final String title;
  final String valueText;
  final IconData icon;
  final Color color;
  final double progress;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: color),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                    ),
                  ),
                ),
                Text(
                  valueText,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ],
            ),
            const SizedBox(height: 8),
            LinearProgressIndicator(
              value: progress,
              minHeight: 8,
              borderRadius: BorderRadius.circular(6),
              color: color,
              backgroundColor: color.withOpacity(0.2),
            ),
          ],
        ),
      ),
    );
  }
}
