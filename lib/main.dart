import 'package:flutter/material.dart';
import 'dart:async';
import 'dart:math' as math;
import 'package:audioplayers/audioplayers.dart';

void main() {
  runApp(const FitnessTimerApp());
}

class FitnessTimerApp extends StatelessWidget {
  const FitnessTimerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Fitness Timer',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        primarySwatch: Colors.blue,
        scaffoldBackgroundColor: const Color(0xFF0A0A0A),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFF00D4FF),
          secondary: Color(0xFF7B2CBF),
          surface: Color(0xFF1A1A1A),
          background: Color(0xFF0A0A0A),
          onPrimary: Colors.black,
          onSecondary: Colors.white,
          onSurface: Colors.white,
          onBackground: Colors.white,
        ),
        textTheme: const TextTheme(
          headlineLarge: TextStyle(
            fontSize: 32,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
          headlineMedium: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
          bodyLarge: TextStyle(fontSize: 18, color: Colors.white70),
        ),
      ),
      home: const FitnessTimerScreen(),
    );
  }
}

class FitnessTimerScreen extends StatefulWidget {
  const FitnessTimerScreen({super.key});

  @override
  State<FitnessTimerScreen> createState() => _FitnessTimerScreenState();
}

class _FitnessTimerScreenState extends State<FitnessTimerScreen>
    with TickerProviderStateMixin {
  final TextEditingController _exerciseTimeController = TextEditingController();
  final TextEditingController _restTimeController = TextEditingController();
  final TextEditingController _cyclesController = TextEditingController();

  Timer? _timer;
  int _currentTime = 0;
  int _totalExerciseTime = 0;
  int _totalRestTime = 0;
  int _totalCycles = 0;
  int _currentCycle = 0;
  bool _isExerciseTime = true;
  bool _isRunning = false;
  bool _isPaused = false;

  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  // Audio players for different sounds
  late AudioPlayer _startAudioPlayer;
  late AudioPlayer _restAudioPlayer;
  late AudioPlayer _overAudioPlayer;

  @override
  void initState() {
    super.initState();

    // Set default values
    _exerciseTimeController.text = '60';
    _restTimeController.text = '15';
    _cyclesController.text = '3';

    _pulseController = AnimationController(
      duration: const Duration(seconds: 2),
      vsync: this,
    );

    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.1).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    // Initialize audio players
    _initializeAudio();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pulseController.dispose();
    _startAudioPlayer.dispose();
    _restAudioPlayer.dispose();
    _overAudioPlayer.dispose();
    _exerciseTimeController.dispose();
    _restTimeController.dispose();
    _cyclesController.dispose();
    super.dispose();
  }

  void _startTimer() {
    if (_exerciseTimeController.text.isEmpty ||
        _restTimeController.text.isEmpty ||
        _cyclesController.text.isEmpty) {
      _showSnackBar('Please fill in all fields');
      return;
    }

    final exerciseTime = int.tryParse(_exerciseTimeController.text);
    final restTime = int.tryParse(_restTimeController.text);
    final cycles = int.tryParse(_cyclesController.text);

    if (exerciseTime == null || restTime == null || cycles == null) {
      _showSnackBar('Please enter valid numbers');
      return;
    }

    if (exerciseTime <= 0 || restTime <= 0 || cycles <= 0) {
      _showSnackBar('All values must be greater than 0');
      return;
    }

    setState(() {
      _totalExerciseTime = exerciseTime;
      _totalRestTime = restTime;
      _totalCycles = cycles;
      _currentCycle = 1;
      _isExerciseTime = true;
      _currentTime = _totalExerciseTime;
      _isRunning = true;
      _isPaused = false;
    });

    _startCountdown();
  }

  void _initializeAudio() async {
    _startAudioPlayer = AudioPlayer();
    _restAudioPlayer = AudioPlayer();
    _overAudioPlayer = AudioPlayer();

    // Load audio files (you'll need to add these audio files to your assets)
    try {
      await _startAudioPlayer.setSource(AssetSource('audio/beep.mp3'));
      await _restAudioPlayer.setSource(AssetSource('audio/beep.mp3'));
      await _overAudioPlayer.setSource(AssetSource('audio/beep.mp3'));
    } catch (e) {
      // If audio files are not available, we'll use text-to-speech or skip
      print('Audio files not found: $e');
    }
  }

  void _playStartSound() async {
    try {
      await _startAudioPlayer.play(AssetSource('audio/beep.mp3'));
    } catch (e) {
      // Fallback: use system text-to-speech or skip
      print('Could not play start sound: $e');
      _showSnackBar('START! 💪');
    }
  }

  void _playRestSound() async {
    try {
      await _restAudioPlayer.play(AssetSource('audio/beep.mp3'));
    } catch (e) {
      print('Could not play rest sound: $e');
      _showSnackBar('REST TIME! 😌');
    }
  }

  void _playOverSound() async {
    try {
      await _overAudioPlayer.play(AssetSource('audio/beep.mp3'));
    } catch (e) {
      print('Could not play over sound: $e');
      _showSnackBar('WORKOUT COMPLETE! 🎉');
    }
  }

  void _startCountdown() {
    _pulseController.repeat(reverse: true);
    _playStartSound(); // Play start sound when workout begins
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() {
        if (_currentTime > 0) {
          _currentTime--;
        } else {
          if (_isExerciseTime) {
            // Exercise time finished, switch to rest
            if (_currentCycle < _totalCycles) {
              _isExerciseTime = false;
              _currentTime = _totalRestTime;
              _playRestSound(); // Play rest sound
              _showSnackBar('Rest time!');
            } else {
              // All cycles completed
              _stopTimer();
              _playOverSound(); // Play completion sound
              _showSnackBar('Workout completed! 🎉');
            }
          } else {
            // Rest time finished, switch to exercise
            _isExerciseTime = true;
            _currentCycle++;
            _currentTime = _totalExerciseTime;
            _playStartSound(); // Play start sound for next exercise
            _showSnackBar('Exercise time!');
          }
        }
      });
    });
  }

  void _pauseTimer() {
    if (_isRunning) {
      _timer?.cancel();
      _pulseController.stop();
      setState(() {
        _isPaused = true;
      });
    }
  }

  void _resumeTimer() {
    if (_isPaused) {
      setState(() {
        _isPaused = false;
      });
      _startCountdown();
    }
  }

  void _stopTimer() {
    _timer?.cancel();
    _pulseController.stop();
    setState(() {
      _isRunning = false;
      _isPaused = false;
      _currentTime = 0;
      _currentCycle = 0;
    });
  }

  void _resetTimer() {
    _stopTimer();
    setState(() {
      _currentTime = 0;
      _currentCycle = 0;
    });
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: _isExerciseTime ? Colors.orange : Colors.green,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  String _formatTime(int seconds) {
    int minutes = seconds ~/ 60;
    int remainingSeconds = seconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${remainingSeconds.toString().padLeft(2, '0')}';
  }

  double _getProgress() {
    if (_isExerciseTime) {
      if (_totalExerciseTime <= 0) return 0.0;
      return (_totalExerciseTime - _currentTime) / _totalExerciseTime;
    } else {
      if (_totalRestTime <= 0) return 0.0;
      return (_totalRestTime - _currentTime) / _totalRestTime;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF0A0A0A), Color(0xFF1A1A1A), Color(0xFF0F0F0F)],
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              children: [
                // Header
                _buildHeader(),
                const SizedBox(height: 40),

                // Timer Display
                _buildTimerDisplay(),
                const SizedBox(height: 40),

                // Progress and Cycle Info
                _buildProgressInfo(),
                const SizedBox(height: 40),

                // Input Fields
                if (!_isRunning) _buildInputFields(),
                const SizedBox(height: 20),

                // Control Buttons
                _buildControlButtons(),

                const SizedBox(height: 40),

                // Footer
                _buildFooter(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            gradient: const LinearGradient(
              colors: [Color(0xFF00D4FF), Color(0xFF7B2CBF)],
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF00D4FF).withOpacity(0.3),
                blurRadius: 20,
                spreadRadius: 5,
              ),
            ],
          ),
          child: const Icon(
            Icons.fitness_center,
            color: Colors.white,
            size: 32,
          ),
        ),
        const SizedBox(width: 16),
        const Text(
          'FITNESS TIMER',
          style: TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.bold,
            color: Colors.white,
            letterSpacing: 2,
          ),
        ),
      ],
    );
  }

  Widget _buildTimerDisplay() {
    return AnimatedBuilder(
      animation: _pulseAnimation,
      builder: (context, child) {
        return Transform.scale(
          scale: _isRunning && !_isPaused ? _pulseAnimation.value : 1.0,
          child: Container(
            width: 280,
            height: 280,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                colors:
                    _isExerciseTime
                        ? [const Color(0xFFFF6B35), const Color(0xFFFF8E53)]
                        : [const Color(0xFF4CAF50), const Color(0xFF66BB6A)],
              ),
              boxShadow: [
                BoxShadow(
                  color: (_isExerciseTime ? Colors.orange : Colors.green)
                      .withOpacity(0.4),
                  blurRadius: 30,
                  spreadRadius: 10,
                ),
              ],
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                // Progress Ring
                SizedBox(
                  width: 280,
                  height: 280,
                  child: CircularProgressIndicator(
                    value: _getProgress(),
                    strokeWidth: 8,
                    backgroundColor: Colors.white24,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      _isExerciseTime ? Colors.white : Colors.white70,
                    ),
                  ),
                ),
                // Timer Text
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      _isExerciseTime ? 'EXERCISE' : 'REST',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                        letterSpacing: 1,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _formatTime(_currentTime),
                      style: const TextStyle(
                        fontSize: 48,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                        fontFamily: 'monospace',
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Cycle $_currentCycle/$_totalCycles',
                      style: const TextStyle(
                        fontSize: 14,
                        color: Colors.white70,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildProgressInfo() {
    if (!_isRunning ||
        _totalExerciseTime <= 0 ||
        _totalRestTime <= 0 ||
        _totalCycles <= 0) {
      return const SizedBox.shrink();
    }

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        color: Colors.white.withOpacity(0.05),
        border: Border.all(color: Colors.white.withOpacity(0.1), width: 1),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildInfoItem(
            'Exercise Time',
            _formatTime(_totalExerciseTime),
            Icons.timer,
            Colors.orange,
          ),
          _buildInfoItem(
            'Rest Time',
            _formatTime(_totalRestTime),
            Icons.bedtime,
            Colors.green,
          ),
          _buildInfoItem(
            'Total Cycles',
            '$_totalCycles',
            Icons.repeat,
            Colors.blue,
          ),
        ],
      ),
    );
  }

  Widget _buildInfoItem(
    String label,
    String value,
    IconData icon,
    Color color,
  ) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: color.withOpacity(0.2),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: color, size: 24),
        ),
        const SizedBox(height: 8),
        Text(
          value,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        Text(
          label,
          style: const TextStyle(fontSize: 12, color: Colors.white70),
        ),
      ],
    );
  }

  Widget _buildInputFields() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        color: Colors.white.withOpacity(0.05),
        border: Border.all(color: Colors.white.withOpacity(0.1), width: 1),
      ),
      child: Column(
        children: [
          _buildInputField(
            controller: _exerciseTimeController,
            label: 'Exercise Time (seconds)',
            icon: Icons.timer,
            color: Colors.orange,
          ),
          const SizedBox(height: 16),
          _buildInputField(
            controller: _restTimeController,
            label: 'Rest Time (seconds)',
            icon: Icons.bedtime,
            color: Colors.green,
          ),
          const SizedBox(height: 16),
          _buildInputField(
            controller: _cyclesController,
            label: 'Number of Cycles',
            icon: Icons.repeat,
            color: Colors.blue,
          ),
        ],
      ),
    );
  }

  Widget _buildInputField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    required Color color,
  }) {
    return TextField(
      controller: controller,
      keyboardType: TextInputType.number,
      style: const TextStyle(color: Colors.white, fontSize: 16),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(color: Colors.white70),
        prefixIcon: Icon(icon, color: color),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.white.withOpacity(0.2)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.white.withOpacity(0.2)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: color, width: 2),
        ),
        filled: true,
        fillColor: Colors.white.withOpacity(0.05),
      ),
    );
  }

  Widget _buildControlButtons() {
    if (!_isRunning) {
      return SizedBox(
        width: double.infinity,
        height: 56,
        child: ElevatedButton(
          onPressed: _startTimer,
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF00D4FF),
            foregroundColor: Colors.black,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            elevation: 8,
            shadowColor: const Color(0xFF00D4FF).withOpacity(0.4),
          ),
          child: const Text(
            'START WORKOUT',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              letterSpacing: 1,
            ),
          ),
        ),
      );
    }

    return Row(
      children: [
        Expanded(
          child: _buildControlButton(
            onPressed: _isPaused ? _resumeTimer : _pauseTimer,
            icon: _isPaused ? Icons.play_arrow : Icons.pause,
            label: _isPaused ? 'RESUME' : 'PAUSE',
            color: _isPaused ? Colors.green : Colors.orange,
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: _buildControlButton(
            onPressed: _stopTimer,
            icon: Icons.stop,
            label: 'STOP',
            color: Colors.red,
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: _buildControlButton(
            onPressed: _resetTimer,
            icon: Icons.refresh,
            label: 'RESET',
            color: Colors.grey,
          ),
        ),
      ],
    );
  }

  Widget _buildControlButton({
    required VoidCallback onPressed,
    required IconData icon,
    required String label,
    required Color color,
  }) {
    return SizedBox(
      height: 56,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: color.withOpacity(0.2),
          foregroundColor: color,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          side: BorderSide(color: color, width: 1),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 20),
            const SizedBox(height: 2),
            Text(
              label,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFooter() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        color: Colors.white.withOpacity(0.05),
      ),
      child: const Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.fitness_center, color: Color(0xFF00D4FF), size: 20),
          SizedBox(width: 8),
          Text(
            'Stay Strong, Stay Focused',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 14,
              fontStyle: FontStyle.italic,
            ),
          ),
        ],
      ),
    );
  }
}
