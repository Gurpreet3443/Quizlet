// lib/main.dart
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  runApp(const QuizletPlusApp());
}

class QuizletPlusApp extends StatefulWidget {
  const QuizletPlusApp({super.key});

  @override
  State<QuizletPlusApp> createState() => _QuizletPlusAppState();
}

class _QuizletPlusAppState extends State<QuizletPlusApp> {
  bool _darkMode = false;
  void _toggleTheme(bool v) => setState(() => _darkMode = v);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Quizlet+ (Modern)',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: Colors.blue,
        brightness: Brightness.light,
        visualDensity: VisualDensity.adaptivePlatformDensity,
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: Colors.blue,
        brightness: Brightness.dark,
      ),
      themeMode: _darkMode ? ThemeMode.dark : ThemeMode.light,
      home: SplashScreen(onFinish: (loggedIn) async {
        // wait until first frame built to avoid navigator context issues
        if (loggedIn) {
          Navigator.pushReplacement(
            navigatorKey.currentContext!,
            MaterialPageRoute(
              builder: (_) => BottomNavScreen(toggleTheme: _toggleTheme, isDark: _darkMode),
            ),
          );
        } else {
          Navigator.pushReplacement(
            navigatorKey.currentContext!,
            MaterialPageRoute(
              builder: (_) => AuthScreen(onAuthSuccess: (username) {
                Navigator.pushReplacement(
                  navigatorKey.currentContext!,
                  MaterialPageRoute(
                    builder: (_) => BottomNavScreen(toggleTheme: _toggleTheme, isDark: _darkMode, username: username),
                  ),
                );
              }),
            ),
          );
        }
      }),
      navigatorKey: navigatorKey,
    );
  }
}

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

// ---------------- SPLASH ----------------
class SplashScreen extends StatefulWidget {
  final void Function(bool loggedIn) onFinish;
  const SplashScreen({super.key, required this.onFinish});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _ctl;
  late final Animation<double> _fade;

  @override
  void initState() {
    super.initState();
    _ctl =
        AnimationController(vsync: this, duration: const Duration(seconds: 2));
    _fade = CurvedAnimation(parent: _ctl, curve: Curves.easeOut);
    _ctl.forward();

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      // small delay to let splash show
      await Future.delayed(const Duration(seconds: 2));
      final prefs = await SharedPreferences.getInstance();
      final loggedIn = prefs.getBool('loggedIn') ?? false;
      widget.onFinish(loggedIn);
    });
  }

  @override
  void dispose() {
    _ctl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final primary = Theme
        .of(context)
        .colorScheme
        .primary;
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF2196F3), Color(0xFF0D47A1)], // Blue gradient
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SafeArea(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: const [
              Icon(Icons.school, size: 100, color: Colors.white),
              SizedBox(height: 20),
              Text(
                "Quizlet+",
                style: TextStyle(
                  fontSize: 48,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              SizedBox(height: 12),
              Text(
                "Learn • Practice • Master",
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 18,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------- AUTH (Login / Signup) ----------------
class AuthScreen extends StatefulWidget {
  final void Function(String username) onAuthSuccess;
  const AuthScreen({super.key, required this.onAuthSuccess});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  bool _isSignup = false;
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();

  Widget _buildBackground(BuildContext context) {
    // soft decorative background using network blurred image (picsum) + overlay
    return Positioned.fill(
      child: Opacity(
        opacity: 0.12,
        child: Image.network(
          'https://picsum.photos/800/600?blur=3&grayscale=0',
          fit: BoxFit.cover,
        ),
      ),
    );
  }

  Future<void> _signup() async {
    final name = _nameCtrl.text.trim();
    final email = _emailCtrl.text.trim();
    final pass = _passCtrl.text;
    if (name.isEmpty || email.isEmpty || pass.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please fill all fields')));
      return;
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('demo_name', name);
    await prefs.setString('demo_email', email);
    await prefs.setString('demo_pass', pass);
    // do not auto-mark logged in; let user login to confirm
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Signup successful — please login')));
    setState(() => _isSignup = false);
  }

  Future<void> _login() async {
    final email = _emailCtrl.text.trim();
    final pass = _passCtrl.text;
    if (email.isEmpty || pass.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Enter email & password')));
      return;
    }
    final prefs = await SharedPreferences.getInstance();
    final storedEmail = prefs.getString('demo_email');
    final storedPass = prefs.getString('demo_pass');
    final storedName = prefs.getString('demo_name') ?? 'Student';
    if (storedEmail == null || storedPass == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('No account found; please sign up')));
      return;
    }
    if (email == storedEmail && pass == storedPass) {
      await prefs.setBool('loggedIn', true);
      await prefs.setString('username', storedName);
      widget.onAuthSuccess(storedName);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Invalid credentials')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    return Scaffold(
      body: Stack(children: [
        _buildBackground(context),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18.0),
            child: Center(
              child: SingleChildScrollView(
                child: Card(
                  elevation: 8,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  child: Padding(
                    padding: const EdgeInsets.all(18.0),
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      // header with cartoon avatar
                      Row(children: [
                        Container(
                          width: 72,
                          height: 72,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(colors: [primary.withOpacity(0.9), primary.withOpacity(0.6)]),
                            shape: BoxShape.circle,
                            boxShadow: [BoxShadow(color: primary.withOpacity(0.3), blurRadius: 8, offset: const Offset(0, 6))],
                          ),
                          child: const Center(child: Icon(Icons.school, color: Colors.white, size: 36)),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(_isSignup ? 'Create account' : 'Welcome back',
                                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                            const SizedBox(height: 4),
                            Text(_isSignup ? 'Sign up to save your progress' : 'Login to continue',
                                style: TextStyle(color: Colors.grey[600])),
                          ]),
                        )
                      ]),
                      const SizedBox(height: 16),
                      if (_isSignup)
                        TextField(controller: _nameCtrl, decoration: const InputDecoration(prefixIcon: Icon(Icons.person), labelText: 'Name')),
                      const SizedBox(height: 8),
                      TextField(controller: _emailCtrl, decoration: const InputDecoration(prefixIcon: Icon(Icons.email), labelText: 'Email')),
                      const SizedBox(height: 8),
                      TextField(controller: _passCtrl, obscureText: true, decoration: const InputDecoration(prefixIcon: Icon(Icons.lock), labelText: 'Password')),
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.tonalIcon(
                          icon: Icon(_isSignup ? Icons.person_add : Icons.login),
                          label: Text(_isSignup ? 'Sign up' : 'Login'),
                          onPressed: _isSignup ? _signup : _login,
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextButton(
                        onPressed: () => setState(() => _isSignup = !_isSignup),
                        child: Text(_isSignup ? 'Have an account? Login' : 'Create new account'),
                      ),
                      const SizedBox(height: 8),
                      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                        IconButton(onPressed: () => _guestLogin(), icon: const Icon(Icons.person_outline)),
                        const SizedBox(width: 6),
                        TextButton(onPressed: () => _guestLogin(), child: const Text('Continue as Guest'))
                      ])
                    ]),
                  ),
                ),
              ),
            ),
          ),
        )
      ]),
    );
  }

  Future<void> _guestLogin() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('loggedIn', true);
    await prefs.setString('username', 'Guest');
    widget.onAuthSuccess('Guest');
  }
}

// ---------------- Hard-coded Question Bank ----------------
class Question {
  final String id;
  final String subject;
  final String difficulty;
  final String text;
  final List<String> options;
  final int correctIndex;

  Question({
    required this.id,
    required this.subject,
    required this.difficulty,
    required this.text,
    required this.options,
    required this.correctIndex,
  });
}

final List<Question> questionBank = [
  // General Knowledge (5)
  Question(id: 'gk1', subject: 'General Knowledge', difficulty: 'Easy', text: 'What is the capital of France?', options: ['Berlin', 'Madrid', 'Paris', 'Rome'], correctIndex: 2),
  Question(id: 'gk2', subject: 'General Knowledge', difficulty: 'Medium', text: 'Who wrote "1984"?', options: ['Aldous Huxley', 'George Orwell', 'JK Rowling', 'Mark Twain'], correctIndex: 1),
  Question(id: 'gk3', subject: 'General Knowledge', difficulty: 'Hard', text: 'The Great Barrier Reef is in which country?', options: ['South Africa', 'Australia', 'USA', 'India'], correctIndex: 1),
  Question(id: 'gk4', subject: 'General Knowledge', difficulty: 'Easy', text: 'Which language is spoken in Brazil?', options: ['Spanish', 'Portuguese', 'English', 'French'], correctIndex: 1),
  Question(id: 'gk5', subject: 'General Knowledge', difficulty: 'Medium', text: 'Which continent is the Sahara Desert on?', options: ['Asia', 'Africa', 'Australia', 'South America'], correctIndex: 1),

  // Science (5)
  Question(id: 's1', subject: 'Science', difficulty: 'Easy', text: 'Which planet is called the Red Planet?', options: ['Venus', 'Mars', 'Jupiter', 'Mercury'], correctIndex: 1),
  Question(id: 's2', subject: 'Science', difficulty: 'Medium', text: 'Chemical symbol for Sodium?', options: ['S', 'Na', 'So', 'N'], correctIndex: 1),
  Question(id: 's3', subject: 'Science', difficulty: 'Hard', text: 'Which particle has negative charge?', options: ['Proton', 'Electron', 'Neutron', 'Photon'], correctIndex: 1),
  Question(id: 's4', subject: 'Science', difficulty: 'Easy', text: 'Water freezes at (°C)?', options: ['0', '32', '-10', '100'], correctIndex: 0),
  Question(id: 's5', subject: 'Science', difficulty: 'Medium', text: 'Most abundant gas in Earth\'s atmosphere?', options: ['Oxygen', 'Nitrogen', 'CO2', 'Hydrogen'], correctIndex: 1),

  // Mathematics (5)
  Question(id: 'm1', subject: 'Mathematics', difficulty: 'Easy', text: '7 + 6 = ?', options: ['12', '13', '14', '11'], correctIndex: 1),
  Question(id: 'm2', subject: 'Mathematics', difficulty: 'Medium', text: '√144 = ?', options: ['10', '11', '12', '13'], correctIndex: 2),
  Question(id: 'm3', subject: 'Mathematics', difficulty: 'Hard', text: 'Derivative of ln(x)?', options: ['1/x', 'ln(x)', 'x', '0'], correctIndex: 0),
  Question(id: 'm4', subject: 'Mathematics', difficulty: 'Easy', text: '9 × 3 = ?', options: ['27', '26', '30', '24'], correctIndex: 0),
  Question(id: 'm5', subject: 'Mathematics', difficulty: 'Medium', text: 'If f(x)=x², f\'(x)= ?', options: ['2x', 'x', 'x²', '1'], correctIndex: 0),

  // Reasoning (5)
  Question(id: 'r1', subject: 'Reasoning', difficulty: 'Easy', text: 'Complete: 2,4,6,__', options: ['7', '8', '9', '10'], correctIndex: 1),
  Question(id: 'r2', subject: 'Reasoning', difficulty: 'Medium', text: 'If all Bloops are Razzies and all Razzies are Lazzies, are all Bloops Lazzies?', options: ['Yes', 'No', 'Insufficient', 'Sometimes'], correctIndex: 0),
  Question(id: 'r3', subject: 'Reasoning', difficulty: 'Hard', text: 'Next number: 1,1,2,3,5,8,?', options: ['11', '12', '13', '9'], correctIndex: 2),
  Question(id: 'r4', subject: 'Reasoning', difficulty: 'Easy', text: 'Odd one out: Apple, Banana, Carrot, Mango', options: ['Apple', 'Banana', 'Carrot', 'Mango'], correctIndex: 2),
  Question(id: 'r5', subject: 'Reasoning', difficulty: 'Medium', text: 'If A > B and B > C then A ? C', options: ['<', '>', '=', 'Cannot determine'], correctIndex: 1),

  // English (5)
  Question(id: 'e1', subject: 'English', difficulty: 'Easy', text: 'Synonym of "Happy"?', options: ['Sad', 'Joyful', 'Angry', 'Tired'], correctIndex: 1),
  Question(id: 'e2', subject: 'English', difficulty: 'Medium', text: 'Which is a noun?', options: ['Run', 'Blue', 'Happiness', 'Quick'], correctIndex: 2),
  Question(id: 'e3', subject: 'English', difficulty: 'Hard', text: 'Correct sentence?', options: ['She don\'t like apples.', 'She doesn\'t like apples.', 'She not like apples.', 'She no like apples.'], correctIndex: 1),
  Question(id: 'e4', subject: 'English', difficulty: 'Easy', text: 'Antonym of "Big"?', options: ['Large', 'Huge', 'Small', 'Gigantic'], correctIndex: 2),
  Question(id: 'e5', subject: 'English', difficulty: 'Medium', text: 'Pick the adverb: "She sings beautifully."', options: ['She', 'Sings', 'Beautifully', 'None'], correctIndex: 2),
];

List<String> getSubjects() {
  final set = questionBank.map((q) => q.subject).toSet();
  final list = set.toList();
  list.sort();
  return list;
}

// ---------------- Bottom Navigation Screen ----------------
class BottomNavScreen extends StatefulWidget {
  final Function(bool) toggleTheme;
  final bool isDark;
  final String? username;
  const BottomNavScreen({super.key, required this.toggleTheme, required this.isDark, this.username});

  @override
  State<BottomNavScreen> createState() => _BottomNavScreenState();
}

class _BottomNavScreenState extends State<BottomNavScreen> {
  int _index = 0;
  late final List<Widget> pages;

  @override
  void initState() {
    super.initState();
    pages = [
      HomeScreen(onStartQuiz: _openQuiz),
      const QuizLanding(),
      ProfileScreen(),
      SettingsScreen(toggleTheme: widget.toggleTheme),
    ];
  }

  void _openQuiz(String subject, String difficulty) {
    // choose up to 5 questions for subject/difficulty (fallback to subject)
    final pool = questionBank.where((q) => q.subject == subject && q.difficulty == difficulty).toList();
    final alt = questionBank.where((q) => q.subject == subject).toList();
    final chosenPool = pool.isNotEmpty ? pool : alt;
    if (chosenPool.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('No questions for this subject')));
      return;
    }
    final rnd = Random();
    final copy = List<Question>.from(chosenPool);
    final take = min(5, copy.length);
    final chosen = <Question>[];
    for (var i = 0; i < take; i++) {
      final idx = rnd.nextInt(copy.length);
      chosen.add(copy.removeAt(idx));
    }
    Navigator.push(context, MaterialPageRoute(builder: (_) => QuizScreen(subject: subject, difficulty: difficulty, questions: chosen, onFinish: _onFinish)));
  }

  Future<void> _onFinish(int score, int total, String subject, String difficulty) async {
    // save score
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList('scores') ?? [];
    raw.insert(0, '$subject|$difficulty|$score|$total|${DateTime.now().toIso8601String()}');
    await prefs.setStringList('scores', raw);
    // push result
    if (!mounted) return;
    Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => ResultScreen(score: score, total: total, subject: subject, difficulty: difficulty)));
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      body: pages[_index],
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          final s = getSubjects();
          if (s.isNotEmpty) _openQuiz(s.first, 'Easy');
        },
        label: const Text('Quick Start'),
        icon: const Icon(Icons.flash_on),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: [
          NavigationDestination(icon: const Icon(Icons.home_outlined), selectedIcon: const Icon(Icons.home), label: 'Home'),
          NavigationDestination(icon: const Icon(Icons.quiz_outlined), selectedIcon: const Icon(Icons.quiz), label: 'Quiz'),
          NavigationDestination(icon: const Icon(Icons.person_outline), selectedIcon: const Icon(Icons.person), label: 'Profile'),
          NavigationDestination(icon: const Icon(Icons.settings_outlined), selectedIcon: const Icon(Icons.settings), label: 'Settings'),
        ],
      ),
    );
  }
}

// ---------------- Home Screen (modern cards + cartoon icons) ----------------
class HomeScreen extends StatefulWidget {
  final void Function(String subject, String difficulty) onStartQuiz;
  const HomeScreen({super.key, required this.onStartQuiz});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String? _selectedSubject;
  String _selectedDifficulty = 'Easy';

  @override
  void initState() {
    super.initState();
    final s = getSubjects();
    if (s.isNotEmpty) _selectedSubject = s.first;
  }

  Widget subjectCard(String subject, IconData icon, List<Color> gradient) {
    final count = questionBank.where((q) => q.subject == subject).length;
    return GestureDetector(
      onTap: () => widget.onStartQuiz(subject, 'Easy'),
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          gradient: LinearGradient(colors: gradient),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [BoxShadow(color: gradient.last.withOpacity(0.25), blurRadius: 12, offset: const Offset(0, 8))],
        ),
        child: Padding(
          padding: const EdgeInsets.all(14.0),
          child: Row(children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(shape: BoxShape.circle, gradient: RadialGradient(colors: [Colors.white.withOpacity(0.4), Colors.white.withOpacity(0.03)])),
              child: CircleAvatar(
                radius: 28,
                backgroundColor: Colors.white.withOpacity(0.12),
                child: Icon(icon, size: 30, color: Colors.white),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(subject, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 6),
                Text('$count Questions • Tap to start', style: TextStyle(color: Colors.white.withOpacity(0.9))),
              ]),
            ),
            FilledButton.tonal(
              onPressed: () => widget.onStartQuiz(subject, _selectedDifficulty),
              child: const Text('Start'),
              style: FilledButton.styleFrom(backgroundColor: Colors.white24),
            )
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final subjects = getSubjects();
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(children: [
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Hello,', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600)),
              const SizedBox(height: 4),
              Text('Ready to learn today?', style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Colors.grey)),
            ]),
            const Spacer(),
            Container(
              decoration: BoxDecoration(shape: BoxShape.circle, gradient: LinearGradient(colors: [cs.primaryContainer, cs.primary.withOpacity(0.6)])),
              padding: const EdgeInsets.all(6),
              child: CircleAvatar(radius: 22, backgroundColor: cs.primary, child: const Icon(Icons.star, color: Colors.white)),
            )
          ]),
          const SizedBox(height: 18),
          Card(
            elevation: 3,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(children: [
                Row(children: [
                  const Icon(Icons.filter_list, size: 20),
                  const SizedBox(width: 8),
                  const Text('Difficulty'),
                  const Spacer(),
                  ToggleButtons(
                    isSelected: ['Easy', 'Medium', 'Hard'].map((d) => d == _selectedDifficulty).toList(),
                    onPressed: (i) => setState(() => _selectedDifficulty = ['Easy', 'Medium', 'Hard'][i]),
                    children: const [Padding(padding: EdgeInsets.symmetric(horizontal: 12), child: Text('Easy')), Padding(padding: EdgeInsets.symmetric(horizontal: 12), child: Text('Medium')), Padding(padding: EdgeInsets.symmetric(horizontal: 12), child: Text('Hard'))],
                  )
                ]),
                const SizedBox(height: 12),
                Row(children: [
                  const Icon(Icons.query_builder, size: 20),
                  const SizedBox(width: 8),
                  const Text('Questions per quiz'),
                  const Spacer(),
                  Text('5', style: TextStyle(fontWeight: FontWeight.bold, color: cs.primary))
                ])
              ]),
            ),
          ),
          const SizedBox(height: 14),
          subjectCard('General Knowledge', Icons.public, [Colors.blue.shade600, Colors.blue.shade400]),
          subjectCard('Science', Icons.science, [Colors.teal.shade600, Colors.green.shade400]),
          subjectCard('Mathematics', Icons.calculate, [Colors.indigo.shade600, Colors.purple.shade400]),
          subjectCard('Reasoning', Icons.psychology, [Colors.orange.shade600, Colors.deepOrange.shade400]),
          subjectCard('English', Icons.menu_book, [Colors.pink.shade600, Colors.purple.shade300]),
          const SizedBox(height: 16),
          Text('Recent Activity', style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Card(
            elevation: 2,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: ListTile(
              leading: const CircleAvatar(child: Icon(Icons.history)),
              title: const Text('No recent quizzes yet'),
              subtitle: const Text('Your last scores will appear here'),
            ),
          )
        ],
      ),
    );
  }
}

// ---------------- Quiz Landing (placeholder) ----------------
class QuizLanding extends StatelessWidget {
  const QuizLanding({super.key});
  @override
  Widget build(BuildContext context) {
    return Center(child: Column(mainAxisSize: MainAxisSize.min, children: [Icon(Icons.play_circle, size: 86, color: Theme.of(context).colorScheme.primary), const SizedBox(height: 10), Text('Tap Quick Start or choose a subject from Home', style: Theme.of(context).textTheme.bodyLarge)]));
  }
}

// ---------------- Profile ----------------
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  String _name = 'Student';
  String _bio = 'Lifelong learner';

  @override
  void initState() {
    super.initState();
    _loadName();
  }

  Future<void> _loadName() async {
    final prefs = await SharedPreferences.getInstance();
    final stored = prefs.getString('username') ?? prefs.getString('demo_name');
    if (stored != null) setState(() => _name = stored);
  }

  void _editProfile() {
    final n = TextEditingController(text: _name);
    final b = TextEditingController(text: _bio);
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Edit Profile'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [TextField(controller: n, decoration: const InputDecoration(labelText: 'Name')), const SizedBox(height: 8), TextField(controller: b, decoration: const InputDecoration(labelText: 'Bio'))]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          FilledButton(onPressed: () { setState(() { _name = n.text.trim(); _bio = b.text.trim(); }); Navigator.pop(context); }, child: const Text('Save')),
        ],
      ),
    );
  }

  void _changePassword() {
    final oldC = TextEditingController();
    final newC = TextEditingController();
    final confirmC = TextEditingController();
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Change Password'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [TextField(controller: oldC, obscureText: true, decoration: const InputDecoration(labelText: 'Old Password')), const SizedBox(height: 8), TextField(controller: newC, obscureText: true, decoration: const InputDecoration(labelText: 'New Password')), const SizedBox(height: 8), TextField(controller: confirmC, obscureText: true, decoration: const InputDecoration(labelText: 'Confirm Password'))]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          FilledButton(onPressed: () async { final prefs = await SharedPreferences.getInstance(); final stored = prefs.getString('demo_pass') ?? ''; if (oldC.text != stored) { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Old password incorrect'))); return; } if (newC.text != confirmC.text) { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Passwords do not match'))); return; } await prefs.setString('demo_pass', newC.text); Navigator.pop(context); ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Password updated'))); }, child: const Text('Change')),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: cs.primaryContainer.withOpacity(0.2), borderRadius: BorderRadius.circular(14)),
            child: Row(children: [
              CircleAvatar(radius: 40, backgroundColor: cs.primary, child: Text(_name.isNotEmpty ? _name[0] : 'S', style: const TextStyle(color: Colors.white, fontSize: 28))),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(_name, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)), const SizedBox(height: 6), Text(_bio, style: const TextStyle(color: Colors.grey))])),
              IconButton(onPressed: _editProfile, icon: const Icon(Icons.edit)),
            ]),
          ),
          const SizedBox(height: 14),
          Card(
            elevation: 2,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: ListTile(leading: const Icon(Icons.bar_chart), title: const Text('Progress'), subtitle: const Text('View your recent scores'), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ScoreHistoryScreen()))),
          ),
          const SizedBox(height: 8),
          Card(
            elevation: 2,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: ListTile(leading: const Icon(Icons.lock), title: const Text('Change Password'), onTap: _changePassword),
          )
        ]),
      ),
    );
  }
}

// ---------------- Settings ----------------
class SettingsScreen extends StatefulWidget {
  final Function(bool) toggleTheme;
  const SettingsScreen({super.key, required this.toggleTheme});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _dark = false;

  @override
  void initState() {
    super.initState();
    // read theme preference? For demo we keep runtime only
  }

  Future<void> _logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('loggedIn', false);
    if (!mounted) return;
    Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => AuthScreen(onAuthSuccess: (username) {
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => BottomNavScreen(toggleTheme: widget.toggleTheme, isDark: _dark, username: username)));
    })));
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ListView(padding: const EdgeInsets.all(12), children: [
        SwitchListTile(
          title: const Text('Dark mode'),
          secondary: const Icon(Icons.dark_mode),
          value: _dark,
          onChanged: (v) {
            setState(() => _dark = v);
            widget.toggleTheme(v);
          },
        ),
        ListTile(leading: const Icon(Icons.info_outline), title: const Text('About'), subtitle: const Text('Quizlet+ modern demo — cartoon-style UI')),
        ListTile(leading: const Icon(Icons.logout), title: const Text('Logout'), onTap: _logout)
      ]),
    );
  }
}

// ---------------- Quiz Screen ----------------
class QuizScreen extends StatefulWidget {
  final String subject;
  final String difficulty;
  final List<Question> questions;
  final void Function(int score, int total, String subject, String difficulty) onFinish;

  const QuizScreen({super.key, required this.subject, required this.difficulty, required this.questions, required this.onFinish});

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> with SingleTickerProviderStateMixin {
  int _index = 0;
  int _score = 0;
  final Map<String, int> _selected = {};
  bool _answered = false;
  late final AnimationController _pulse;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  void _select(int idx) {
    if (_answered) return;
    setState(() {
      _selected[widget.questions[_index].id] = idx;
      _answered = true;
      if (idx == widget.questions[_index].correctIndex) _score++;
    });
    Future.delayed(const Duration(milliseconds: 700), _next);
  }

  void _next() {
    if (_index < widget.questions.length - 1) {
      setState(() {
        _index++;
        _answered = false;
      });
    } else {
      widget.onFinish(_score, widget.questions.length, widget.subject, widget.difficulty);
    }
  }

  @override
  Widget build(BuildContext context) {
    final q = widget.questions[_index];
    final cs = Theme.of(context).colorScheme;
    final progress = (_index + 1) / widget.questions.length;
    return Scaffold(
      appBar: AppBar(title: Text('${widget.subject} • ${widget.difficulty}'), backgroundColor: Colors.transparent, foregroundColor: cs.onBackground, elevation: 0),
      body: Padding(
        padding: const EdgeInsets.all(14.0),
        child: Column(children: [
          Row(children: [
            Expanded(child: LinearProgressIndicator(value: progress, minHeight: 8)),
            const SizedBox(width: 10),
            ScaleTransition(scale: Tween<double>(begin: 1, end: 1.06).animate(CurvedAnimation(parent: _pulse, curve: Curves.easeInOut)), child: CircleAvatar(backgroundColor: cs.primaryContainer, child: Text('${((_score / max(1, widget.questions.length)) * 100).round()}%'))),
          ]),
          const SizedBox(height: 14),
          Card(
            elevation: 6,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(children: [
                Row(children: [
                  Container(
                    decoration: BoxDecoration(shape: BoxShape.circle, gradient: LinearGradient(colors: [cs.primary, cs.primaryContainer])),
                    padding: const EdgeInsets.all(10),
                    child: Icon(_iconForSubject(widget.subject), color: cs.onPrimary),
                  ),
                  const SizedBox(width: 12),
                  Expanded(child: Text(q.text, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600))),
                ]),
                const SizedBox(height: 12),
                Column(children: List.generate(q.options.length, (i) {
                  final sel = _selected[q.id];
                  final isSel = sel != null && sel == i;
                  final isCorrect = q.correctIndex == i;
                  Color? bg;
                  if (_answered) {
                    if (isSel && isCorrect) bg = Colors.green.withOpacity(0.2);
                    else if (isSel && !isCorrect) bg = Colors.red.withOpacity(0.2);
                    else if (!isSel && isCorrect) bg = Colors.green.withOpacity(0.12);
                  }
                  return Container(
                    margin: const EdgeInsets.symmetric(vertical: 6),
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: bg ?? Theme.of(context).colorScheme.surface,
                        foregroundColor: Theme.of(context).colorScheme.onSurface,
                        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        elevation: 0,
                      ),
                      onPressed: () => _select(i),
                      child: Row(children: [
                        CircleAvatar(radius: 16, backgroundColor: Theme.of(context).colorScheme.primaryContainer, child: Text(String.fromCharCode(65 + i), style: TextStyle(color: Theme.of(context).colorScheme.onPrimaryContainer))),
                        const SizedBox(width: 12),
                        Expanded(child: Text(q.options[i])),
                      ]),
                    ),
                  );
                })),
              ]),
            ),
          ),
          const Spacer(),
          Row(children: [
            TextButton(onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ReviewPage(questions: widget.questions, selected: _selected))), child: const Text('Review so far')),
            const Spacer(),
            FilledButton.tonal(onPressed: () { if (!_answered) { setState(() => _answered = true); Future.delayed(const Duration(milliseconds: 200), _next); } else { _next(); } }, child: const Text('Skip')),
          ])
        ]),
      ),
    );
  }

  IconData _iconForSubject(String s) {
    switch (s) {
      case 'Science':
        return Icons.science;
      case 'Mathematics':
        return Icons.calculate;
      case 'Reasoning':
        return Icons.psychology;
      case 'English':
        return Icons.menu_book;
      default:
        return Icons.public;
    }
  }
}

// ---------------- Result ----------------
class ResultScreen extends StatelessWidget {
  final int score;
  final int total;
  final String subject;
  final String difficulty;
  const ResultScreen({super.key, required this.score, required this.total, required this.subject, required this.difficulty});

  @override
  Widget build(BuildContext context) {
    final pct = total == 0 ? 0 : ((score / total) * 100).round();
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Result'), backgroundColor: Colors.transparent, foregroundColor: cs.onBackground, elevation: 0),
      body: Padding(
        padding: const EdgeInsets.all(18.0),
        child: Column(children: [
          const SizedBox(height: 12),
          Text(subject, style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Text('$difficulty • $total questions', style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Colors.grey)),
          const SizedBox(height: 18),
          CircleAvatar(radius: 64, backgroundColor: cs.primaryContainer, child: Text('$pct%', style: Theme.of(context).textTheme.headlineLarge?.copyWith(color: cs.onPrimaryContainer, fontWeight: FontWeight.bold))),
          const SizedBox(height: 16),
          Text('Score: $score / $total', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 20),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            FilledButton.icon(onPressed: () => _retry(context), icon: const Icon(Icons.replay), label: const Text('Retry')),
            const SizedBox(width: 12),
            OutlinedButton.icon(onPressed: () => Navigator.popUntil(context, (route) => route.isFirst), icon: const Icon(Icons.home), label: const Text('Home')),
          ]),
          const SizedBox(height: 16),
          TextButton(onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => AnswerKeyPage(questions: questionBank.where((q) => q.subject == subject).toList()))), child: const Text('View Answer Key'))
        ]),
      ),
    );
  }

  void _retry(BuildContext context) {
    final pool = questionBank.where((q) => q.subject == subject && q.difficulty == difficulty).toList();
    final alt = questionBank.where((q) => q.subject == subject).toList();
    final chosenPool = pool.isNotEmpty ? pool : alt;
    final rnd = Random();
    final copy = List<Question>.from(chosenPool);
    final take = min(5, copy.length);
    final chosen = <Question>[];
    for (var i = 0; i < take; i++) {
      final idx = rnd.nextInt(copy.length);
      chosen.add(copy.removeAt(idx));
    }
    Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => QuizScreen(subject: subject, difficulty: difficulty, questions: chosen, onFinish: (s, t, su, d) {
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => ResultScreen(score: s, total: t, subject: su, difficulty: d)));
    })));
  }
}

// ---------------- Review ----------------
class ReviewPage extends StatelessWidget {
  final List<Question> questions;
  final Map<String, int> selected;
  const ReviewPage({super.key, required this.questions, required this.selected});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Review')),
      body: ListView.builder(
        padding: const EdgeInsets.all(12),
        itemCount: questions.length,
        itemBuilder: (context, i) {
          final q = questions[i];
          final sel = selected[q.id];
          final corr = q.correctIndex;
          return Card(
            margin: const EdgeInsets.symmetric(vertical: 8),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Q${i + 1}. ${q.text}', style: const TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                Column(children: List.generate(q.options.length, (j) {
                  final isSel = sel == j;
                  final isCorr = corr == j;
                  Color? bg;
                  if (isCorr) bg = Colors.green.withOpacity(0.12);
                  else if (isSel && !isCorr) bg = Colors.red.withOpacity(0.12);
                  return Container(
                    margin: const EdgeInsets.symmetric(vertical: 4),
                    child: ListTile(tileColor: bg, leading: isSel ? const Icon(Icons.check_circle) : const Icon(Icons.circle_outlined), title: Text('${String.fromCharCode(65 + j)}. ${q.options[j]}')),
                  );
                })),
              ]),
            ),
          );
        },
      ),
    );
  }
}

// ---------------- Answer Key ----------------
class AnswerKeyPage extends StatelessWidget {
  final List<Question> questions;
  const AnswerKeyPage({super.key, required this.questions});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Answer Key')),
      body: ListView.builder(
        padding: const EdgeInsets.all(12),
        itemCount: questions.length,
        itemBuilder: (context, i) {
          final q = questions[i];
          return Card(margin: const EdgeInsets.symmetric(vertical: 8), child: ListTile(title: Text(q.text), subtitle: Text('Correct: ${String.fromCharCode(65 + q.correctIndex)}. ${q.options[q.correctIndex]}')));
        },
      ),
    );
  }
}

// ---------------- Score History ----------------
class ScoreHistoryScreen extends StatefulWidget {
  const ScoreHistoryScreen({super.key});

  @override
  State<ScoreHistoryScreen> createState() => _ScoreHistoryScreenState();
}

class _ScoreHistoryScreenState extends State<ScoreHistoryScreen> {
  List<Map<String, dynamic>> history = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList('scores') ?? [];
    setState(() {
      history = raw.map((s) {
        final p = s.split('|');
        return {'subject': p[0], 'difficulty': p[1], 'score': int.tryParse(p[2]) ?? 0, 'total': int.tryParse(p[3]) ?? 0, 'time': p.length > 4 ? p[4] : ''};
      }).toList();
    });
  }

  Future<void> _clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('scores');
    _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Recent Scores'), actions: [IconButton(onPressed: _clear, icon: const Icon(Icons.delete))]),
      body: history.isEmpty ? const Center(child: Text('No scores yet')) : ListView.builder(padding: const EdgeInsets.all(12), itemCount: history.length, itemBuilder: (c, i) {
        final e = history[i];
        final pct = e['total'] == 0 ? 0 : ((e['score'] / e['total']) * 100).round();
        return Card(child: ListTile(leading: CircleAvatar(child: Text('${e['score']}')), title: Text('${e['subject']} • ${e['difficulty']}'), subtitle: Text('$pct% • ${e['time'].toString().split('.')[0]}')));
      }),
    );
  }
}
