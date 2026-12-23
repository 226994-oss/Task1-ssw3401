import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:shared_preferences/shared_preferences.dart';

class QuizQuestion {
  final String category;
  final String text;
  final List<String> options;
  final int answerIndex;
  final String explanation;

  const QuizQuestion({
    required this.category,
    required this.text,
    required this.options,
    required this.answerIndex,
    required this.explanation,
  });
}

class QuizScreen extends StatefulWidget {
  const QuizScreen({super.key});

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> {
  static const _bestScoreKey = 'lab3_quiz_best_score';

  static const List<QuizQuestion> _questions = [
    QuizQuestion(
      category: 'Flutter Basics',
      text: 'Which method triggers a UI rebuild inside a StatefulWidget?',
      options: [
        'initState()',
        'setState()',
        'dispose()',
        'didChangeDependencies()',
      ],
      answerIndex: 1,
      explanation: 'setState() marks the widget state as updated so Flutter runs build() again.',
    ),
    QuizQuestion(
      category: 'Layout',
      text: 'Which widget prevents a Text widget from overflowing horizontally inside a Row?',
      options: [
        'Expanded',
        'Spacer',
        'SizedBox(width: 999)',
        'Scaffold',
      ],
      answerIndex: 0,
      explanation: 'Expanded constrains the child to fit within the remaining width of the Row.',
    ),
    QuizQuestion(
      category: 'Local Cache',
      text: 'Which Flutter package stores simple key-value pairs locally across app restarts?',
      options: [
        'http',
        'shared_preferences',
        'flutter_lints',
        'cupertino_icons',
      ],
      answerIndex: 1,
      explanation: 'shared_preferences persists primitive key-value pairs on device storage.',
    ),
    QuizQuestion(
      category: 'Firebase Auth',
      text: 'Which stream notifies the UI automatically when a user logs in or signs out?',
      options: [
        'FirebaseAuth.instance.authStateChanges()',
        'FirebaseFirestore.instance.snapshots()',
        'FirebaseAuth.instance.signOut()',
        'Firebase.initializeApp()',
      ],
      answerIndex: 0,
      explanation: 'authStateChanges() emits the current User? whenever authentication state changes.',
    ),
    QuizQuestion(
      category: 'Cloud Firestore',
      text: 'Which method updates specific fields of an existing Firestore document?',
      options: [
        'collection.add()',
        'collection.doc(id).delete()',
        'collection.doc(id).update()',
        'collection.snapshots()',
      ],
      answerIndex: 2,
      explanation: 'doc(id).update() modifies only the supplied fields without replacing the whole document.',
    ),
    QuizQuestion(
      category: 'Lifecycle',
      text: 'Where should controllers and TTS playback be cleaned up when leaving a screen?',
      options: [
        'build()',
        'initState()',
        'dispose()',
        'main()',
      ],
      answerIndex: 2,
      explanation: 'dispose() runs when the State object is permanently removed, preventing leaks and stray audio.',
    ),
  ];

  final FlutterTts _tts = FlutterTts();

  int _currentIndex = 0;
  int _score = 0;
  int _bestScore = 0;
  int? _selectedIndex;
  bool _answered = false;
  bool _completed = false;
  bool _isSpeaking = false;
  late List<int?> _selectedAnswers;

  @override
  void initState() {
    super.initState();
    _selectedAnswers = List<int?>.filled(_questions.length, null);
    _loadBestScore();
    _setupTts();
  }

  Future<void> _setupTts() async {
    try {
      await _tts.setLanguage('en-US');
      await _tts.setSpeechRate(0.5);
      _tts.setStartHandler(() {
        if (!mounted) return;
        setState(() => _isSpeaking = true);
      });
      _tts.setCompletionHandler(() {
        if (!mounted) return;
        setState(() => _isSpeaking = false);
      });
      _tts.setCancelHandler(() {
        if (!mounted) return;
        setState(() => _isSpeaking = false);
      });
      _tts.setErrorHandler((_) {
        if (!mounted) return;
        setState(() => _isSpeaking = false);
      });
    } catch (_) {
      // Safe fallback in test environments without platform channels.
    }
  }

  Future<void> _loadBestScore() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getInt(_bestScoreKey) ?? 0;
      if (!mounted) return;
      setState(() => _bestScore = saved);
    } catch (_) {}
  }

  Future<void> _saveBestScore(int score) async {
    if (score <= _bestScore) return;
    setState(() => _bestScore = score);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_bestScoreKey, score);
    } catch (_) {}
  }

  Future<void> _readCurrentQuestion() async {
    if (_completed) return;
    final q = _questions[_currentIndex];
    try {
      if (_isSpeaking) {
        await _tts.stop();
        return;
      }
      final buffer = StringBuffer(q.text);
      for (var i = 0; i < q.options.length; i++) {
        final label = String.fromCharCode(65 + i);
        buffer.write(' Option $label: ${q.options[i]}.');
      }
      await _tts.speak(buffer.toString());
    } catch (_) {}
  }

  Future<void> _stopSpeech() async {
    if (!_isSpeaking) return;
    try {
      await _tts.stop();
    } catch (_) {}
    if (mounted) {
      setState(() => _isSpeaking = false);
    }
  }

  void _onSelectOption(int index) {
    if (_answered) return;
    setState(() {
      _selectedIndex = index;
    });
  }

  void _checkAnswer() {
    if (_selectedIndex == null || _answered) return;
    final current = _questions[_currentIndex];
    final correct = _selectedIndex == current.answerIndex;

    setState(() {
      _answered = true;
      _selectedAnswers[_currentIndex] = _selectedIndex;
      if (correct) {
        _score++;
      }
    });
  }

  Future<void> _nextStep() async {
    await _stopSpeech();

    // Guard index bounds before advancing to the next question.
    if (_currentIndex < _questions.length - 1) {
      setState(() {
        _currentIndex++;
        _selectedIndex = null;
        _answered = false;
      });
    } else {
      await _saveBestScore(_score);
      if (!mounted) return;
      setState(() {
        _completed = true;
      });
    }
  }

  Future<void> _resetQuiz() async {
    await _stopSpeech();
    if (!mounted) return;
    setState(() {
      _currentIndex = 0;
      _score = 0;
      _selectedIndex = null;
      _answered = false;
      _completed = false;
      _selectedAnswers = List<int?>.filled(_questions.length, null);
    });
  }

  @override
  void dispose() {
    // Stop TTS playback when leaving the quiz screen.
    _tts.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Interactive Quiz'),
        actions: [
          if (!_completed)
            IconButton(
              tooltip: _isSpeaking ? 'Stop Reading' : 'Read Question',
              onPressed: _readCurrentQuestion,
              icon: Icon(_isSpeaking ? Icons.stop_circle_outlined : Icons.volume_up_outlined),
            ),
          IconButton(
            tooltip: 'Reset Quiz',
            onPressed: _resetQuiz,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: SafeArea(
        child: _completed ? _buildSummary() : _buildQuestionBody(),
      ),
    );
  }

  Widget _buildQuestionBody() {
    final question = _questions[_currentIndex];
    final progress = (_currentIndex + 1) / _questions.length;
    final isLast = _currentIndex == _questions.length - 1;

    return Column(
      children: [
        Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
          color: Colors.teal.shade50,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Question ${_currentIndex + 1} of ${_questions.length}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 15,
                      ),
                    ),
                  ),
                  Text(
                    'Score: $_score',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: Colors.teal.shade800,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              LinearProgressIndicator(
                value: progress,
                minHeight: 7,
                borderRadius: BorderRadius.circular(6),
              ),
            ],
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  question.category,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Colors.teal.shade700,
                  ),
                ),
                const SizedBox(height: 6),
                Card(
                  elevation: 1,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      question.text,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                        height: 1.35,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                for (var i = 0; i < question.options.length; i++)
                  _buildOptionButton(
                    index: i,
                    label: question.options[i],
                    correctIndex: question.answerIndex,
                  ),
                if (_answered) ...[
                  const SizedBox(height: 12),
                  _buildExplanation(question),
                ],
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(16),
          child: SizedBox(
            width: double.infinity,
            height: 48,
            child: _answered
                ? ElevatedButton(
                    onPressed: _nextStep,
                    child: Text(isLast ? 'Finish & View Score' : 'Next Question'),
                  )
                : ElevatedButton(
                    onPressed: _selectedIndex == null ? null : _checkAnswer,
                    child: const Text('Submit Answer'),
                  ),
          ),
        ),
      ],
    );
  }

  Widget _buildOptionButton({
    required int index,
    required String label,
    required int correctIndex,
  }) {
    final isSelected = _selectedIndex == index;
    final isCorrect = index == correctIndex;

    Color borderColor = Colors.grey.shade300;
    Color bgColor = Colors.white;
    IconData? statusIcon;
    Color? iconColor;

    if (!_answered) {
      if (isSelected) {
        borderColor = Colors.teal;
        bgColor = Colors.teal.shade50;
      }
    } else {
      if (isCorrect) {
        borderColor = Colors.green.shade600;
        bgColor = Colors.green.shade50;
        statusIcon = Icons.check_circle_outline;
        iconColor = Colors.green.shade700;
      } else if (isSelected) {
        borderColor = Colors.red.shade600;
        bgColor = Colors.red.shade50;
        statusIcon = Icons.highlight_off;
        iconColor = Colors.red.shade700;
      }
    }

    final letter = String.fromCharCode(65 + index);

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        onTap: _answered ? null : () => _onSelectOption(index),
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: borderColor,
              width: isSelected || (_answered && isCorrect) ? 2 : 1,
            ),
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: 14,
                backgroundColor: Colors.grey.shade200,
                child: Text(
                  letter,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(label, style: const TextStyle(fontSize: 15)),
              ),
              if (statusIcon != null) ...[
                const SizedBox(width: 8),
                Icon(statusIcon, color: iconColor, size: 22),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildExplanation(QuizQuestion question) {
    final isCorrect = _selectedIndex == question.answerIndex;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isCorrect ? Colors.green.shade50 : Colors.amber.shade50,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: isCorrect ? Colors.green.shade200 : Colors.amber.shade300,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            isCorrect ? 'Correct!' : 'Incorrect',
            style: TextStyle(
              fontWeight: FontWeight.w600,
              color: isCorrect ? Colors.green.shade900 : Colors.amber.shade900,
            ),
          ),
          const SizedBox(height: 4),
          Text(question.explanation, style: const TextStyle(fontSize: 13)),
        ],
      ),
    );
  }

  Widget _buildSummary() {
    final total = _questions.length;
    final percent = ((_score / total) * 100).round();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Card(
            elevation: 2,
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  Icon(
                    percent >= 70 ? Icons.emoji_events_outlined : Icons.school_outlined,
                    size: 48,
                    color: Colors.teal.shade700,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Quiz Complete',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '$_score / $total ($percent%)',
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Best Score: $_bestScore / $total',
                    style: TextStyle(color: Colors.grey.shade700),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _resetQuiz,
                      icon: const Icon(Icons.replay),
                      label: const Text('Retake Quiz'),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Review',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          for (var i = 0; i < _questions.length; i++) _buildReviewCard(i),
        ],
      ),
    );
  }

  Widget _buildReviewCard(int index) {
    final q = _questions[index];
    final chosen = _selectedAnswers[index];
    final isCorrect = chosen == q.answerIndex;

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  isCorrect ? Icons.check_circle : Icons.cancel,
                  size: 18,
                  color: isCorrect ? Colors.green : Colors.red,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Q${index + 1}. ${q.text}',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              'Your answer: ${chosen != null ? q.options[chosen] : "None"}',
              style: TextStyle(
                fontSize: 13,
                color: isCorrect ? Colors.green.shade800 : Colors.red.shade800,
              ),
            ),
            if (!isCorrect)
              Text(
                'Correct answer: ${q.options[q.answerIndex]}',
                style: TextStyle(
                  fontSize: 13,
                  color: Colors.green.shade800,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
