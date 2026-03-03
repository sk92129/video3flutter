import 'dart:convert';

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
  String? _apiResponse;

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
      _apiResponse = null;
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
        final encoder = const JsonEncoder.withIndent('  ');

        setState(() {
          _apiResponse = encoder.convert(decoded);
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

  @override
  Widget build(BuildContext context) {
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
              if (_apiResponse != null) ...[
                const Text(
                  'Miami Weather Prediction:',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                SelectableText(_apiResponse!),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
