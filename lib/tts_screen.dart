import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';

class TtsScreen extends StatefulWidget {
  const TtsScreen({super.key});

  @override
  State<TtsScreen> createState() => _TtsScreenState();
}

class _TtsScreenState extends State<TtsScreen> {
  final FlutterTts _tts = FlutterTts();
  final TextEditingController _textController = TextEditingController(
    text:
        'Flutter uses StatefulWidget and setState to update the user interface dynamically. Always clean up controllers and audio playback inside dispose.',
  );

  static const List<Map<String, String>> _presets = [
    {
      'title': 'Study Note',
      'body':
          'Flutter uses StatefulWidget and setState to update the user interface dynamically. Always clean up controllers and audio playback inside dispose.',
    },
    {
      'title': 'Quiz Question',
      'body':
          'Question: Which method updates specific fields in a Cloud Firestore document without overwriting the whole document? Answer: doc dot update.',
    },
    {
      'title': 'Short Test',
      'body':
          'Testing on-device text to speech playback with adjustable speech rate.',
    },
  ];

  bool _isSpeaking = false;
  double _speechRate = 0.5;
  double _pitch = 1.0;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _initTts();
  }

  Future<void> _initTts() async {
    try {
      await _tts.setLanguage('en-US');
      await _tts.setSpeechRate(_speechRate);
      await _tts.setPitch(_pitch);

      _tts.setStartHandler(() {
        if (!mounted) return;
        setState(() {
          _isSpeaking = true;
          _errorText = null;
        });
      });

      _tts.setCompletionHandler(() {
        if (!mounted) return;
        setState(() => _isSpeaking = false);
      });

      _tts.setCancelHandler(() {
        if (!mounted) return;
        setState(() => _isSpeaking = false);
      });

      _tts.setErrorHandler((msg) {
        if (!mounted) return;
        setState(() {
          _isSpeaking = false;
          _errorText = 'TTS error: $msg';
        });
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorText = 'TTS unavailable: $e';
      });
    }
  }

  Future<void> _speak() async {
    final text = _textController.text.trim();
    if (text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter some text first.')),
      );
      return;
    }

    try {
      await _tts.setSpeechRate(_speechRate);
      await _tts.setPitch(_pitch);
      await _tts.speak(text);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorText = 'Failed to play speech: $e';
      });
    }
  }

  Future<void> _stop() async {
    try {
      await _tts.stop();
    } catch (_) {}
    if (!mounted) return;
    setState(() => _isSpeaking = false);
  }

  Future<void> _onRateChanged(double value) async {
    setState(() => _speechRate = value);
    try {
      await _tts.setSpeechRate(value);
    } catch (_) {}
  }

  Future<void> _onPitchChanged(double value) async {
    setState(() => _pitch = value);
    try {
      await _tts.setPitch(value);
    } catch (_) {}
  }

  @override
  void dispose() {
    // Stop audio and release text controller when navigating away.
    _tts.stop();
    _textController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Text-to-Speech'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Playback status header
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: _isSpeaking ? Colors.green.shade50 : Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: _isSpeaking
                        ? Colors.green.shade300
                        : Colors.grey.shade300,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      _isSpeaking ? Icons.graphic_eq : Icons.record_voice_over_outlined,
                      color: _isSpeaking ? Colors.green.shade700 : Colors.black54,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _isSpeaking ? 'Speaking...' : 'Ready to play',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ),
              if (_errorText != null) ...[
                const SizedBox(height: 10),
                Text(
                  _errorText!,
                  style: TextStyle(color: Colors.red.shade700, fontSize: 13),
                ),
              ],
              const SizedBox(height: 14),

              // Text input box
              TextField(
                controller: _textController,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: 'Text to read aloud',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),

              // Play and Stop controls
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: _speak,
                      icon: const Icon(Icons.play_arrow),
                      label: const Text('Play'),
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 13),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _isSpeaking ? _stop : null,
                      icon: const Icon(Icons.stop),
                      label: const Text('Stop'),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 13),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Speech rate and pitch sliders
              Card(
                elevation: 1,
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Speech Rate',
                              style: TextStyle(fontWeight: FontWeight.w600),
                            ),
                          ),
                          Text('${_speechRate.toStringAsFixed(2)}x'),
                        ],
                      ),
                      Slider(
                        value: _speechRate,
                        min: 0.2,
                        max: 1.0,
                        divisions: 8,
                        label: '${_speechRate.toStringAsFixed(2)}x',
                        onChanged: _onRateChanged,
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Pitch',
                              style: TextStyle(fontWeight: FontWeight.w600),
                            ),
                          ),
                          Text(_pitch.toStringAsFixed(2)),
                        ],
                      ),
                      Slider(
                        value: _pitch,
                        min: 0.6,
                        max: 1.6,
                        divisions: 10,
                        label: _pitch.toStringAsFixed(2),
                        onChanged: _onPitchChanged,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Quick text presets
              const Text(
                'Quick Presets',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _presets.map((preset) {
                  return ActionChip(
                    label: Text(preset['title']!),
                    onPressed: () {
                      _textController.text = preset['body']!;
                      setState(() {});
                    },
                  );
                }).toList(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
