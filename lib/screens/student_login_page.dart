import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import '../services/sis_service.dart';
import '../services/token_service.dart';
import 'student_page.dart';

class StudentLoginPage extends StatefulWidget {
  const StudentLoginPage({super.key});

  @override
  State<StudentLoginPage> createState() => _StudentLoginPageState();
}

class _StudentLoginPageState extends State<StudentLoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _identifierController = TextEditingController();
  final _passwordController = TextEditingController();

  final AuthService _authService = AuthService();
  final SisService _sisService = SisService();
  final TokenService _tokenService = TokenService();

  bool _isLoading = false;
  bool _obscurePassword = true;
  bool _rememberCredentials = true;

  static const _accent = Color(0xFFB45309);
  static const _bg = Color(0xFF0A0A0A);
  static const _card = Color(0xFF1A1A1A);

  @override
  void initState() {
    super.initState();
    _loadSavedCredentials();
  }

  Future<void> _loadSavedCredentials() async {
    final creds = await _sisService.getSavedCredentials();
    if (creds['registerNo'] != null && creds['registerNo']!.isNotEmpty) {
      setState(() {
        _identifierController.text = creds['registerNo']!;
        if (creds['password'] != null) {
          _passwordController.text = creds['password']!;
        }
      });
    }
  }

  @override
  void dispose() {
    _identifierController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) return;

    FocusScope.of(context).unfocus();
    setState(() {
      _isLoading = true;
    });

    final input = _identifierController.text.trim();
    final password = _passwordController.text;

    try {
      Map<String, dynamic>? firestoreUser;
      List<SisAttendance>? sisAttendance;

      // -------------------------------------------------------------
      // PATH 1: Try Firestore (HOD-added student accounts)
      // -------------------------------------------------------------
      try {
        firestoreUser = await _authService.loginStudent(input, password);

        // If not found by exact input, check variations (e.g. lowercase, or adding @klu.ac.in)
        if (firestoreUser == null) {
          if (input.toLowerCase() != input) {
            firestoreUser = await _authService.loginStudent(input.toLowerCase(), password);
          }
          if (firestoreUser == null && !input.contains('@')) {
            firestoreUser = await _authService.loginStudent('$input@klu.ac.in', password);
          }
        }
      } catch (e) {
        print('Firestore student login check error: $e');
      }

      if (firestoreUser != null) {
        // Check if student also has a register number to fetch SIS attendance in parallel
        final email = firestoreUser['email']?.toString() ?? input;
        final regMatch = RegExp(r'\d{7,}').firstMatch(email);
        final regNo = regMatch?.group(0) ?? (RegExp(r'^\d+$').hasMatch(input) ? input : null);

        if (regNo != null) {
          try {
            final sisRes = await _sisService.loginAndFetch(regNo, password);
            if (sisRes.isSuccess && sisRes.data != null) {
              sisAttendance = sisRes.data;
            }
          } catch (_) {
            // It's okay if SIS credentials differ or portal is unavailable
          }
        }
      } else {
        // -------------------------------------------------------------
        // PATH 2: Try SIS Portal Login (Web scraping SIS credentials)
        // -------------------------------------------------------------
        final regNo = input.contains('@') ? input.split('@').first : input;

        final sisRes = await _sisService.loginAndFetch(regNo, password);

        if (sisRes.isSuccess) {
          sisAttendance = sisRes.data;

          final studentEmail = input.contains('@') ? input : '$regNo@klu.ac.in';
          firestoreUser = {
            'registerNo': regNo,
            'name': 'Student ($regNo)',
            'email': studentEmail,
            'authSource': 'sis',
            'createdAt': DateTime.now().toIso8601String(),
          };
        } else {
          // If neither Firestore nor SIS matched:
          if (mounted) {
            setState(() {
              _isLoading = false;
            });

            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Row(
                  children: [
                    const Icon(Icons.error_outline, color: Colors.white, size: 20),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        sisRes.errorMessage ??
                            'Invalid email/register number or password.',
                      ),
                    ),
                  ],
                ),
                backgroundColor: const Color(0xFFDC2626),
                behavior: SnackBarBehavior.floating,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            );
          }
          return;
        }
      }

      // If login succeeded (either via HOD Firestore or SIS Portal)
      if (_rememberCredentials) {
        await _sisService.saveCredentials(input, password);
      } else {
        await _sisService.clearSavedCredentials();
      }

      final studentEmail = firestoreUser['email']?.toString() ?? input;

      // Gracefully save FCM token
      try {
        await _tokenService.saveStudentToken(studentEmail);
      } catch (_) {}

      if (mounted) {
        setState(() {
          _isLoading = false;
        });

        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => StudentPage(
              userData: firestoreUser!,
              initialAttendance: sisAttendance,
            ),
          ),
        );
      }
      } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Login error: $e'),
            backgroundColor: const Color(0xFFDC2626),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        title: const Text('Student Login'),
        backgroundColor: _bg,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: _accent.withValues(alpha: 0.15),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: _accent.withValues(alpha: 0.25),
                        blurRadius: 30,
                        spreadRadius: 4,
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.school_rounded,
                    size: 60,
                    color: _accent,
                  ),
                ),
                const SizedBox(height: 24),
                const Text(
                  'Student Login',
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Sign in with your College Email or SIS Portal credentials',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.white.withValues(alpha: 0.5),
                  ),
                ),
                const SizedBox(height: 12),
                // Badge showing support for both logins
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.05),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.check_circle_rounded, size: 14, color: _accent.withValues(alpha: 0.9)),
                      const SizedBox(width: 6),
                      Text(
                        'Supports HOD Emails & SIS Portal Logins',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: Colors.white.withValues(alpha: 0.7),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 32),
                // Email or Register Number Field
                TextFormField(
                  controller: _identifierController,
                  keyboardType: TextInputType.emailAddress,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    labelText: 'Email or Register Number',
                    labelStyle: TextStyle(color: Colors.white.withValues(alpha: 0.6)),
                    hintText: 'e.g. 9921004xxxx or student@college.com',
                    hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.25)),
                    prefixIcon: Icon(
                      Icons.alternate_email_rounded,
                      color: Colors.white.withValues(alpha: 0.5),
                    ),
                    filled: true,
                    fillColor: _card,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(
                        color: _accent,
                        width: 1.5,
                      ),
                    ),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Please enter your email or register number';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                // Password Field
                TextFormField(
                  controller: _passwordController,
                  obscureText: _obscurePassword,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    labelText: 'Password',
                    labelStyle: TextStyle(color: Colors.white.withValues(alpha: 0.6)),
                    prefixIcon: Icon(
                      Icons.lock_outline,
                      color: Colors.white.withValues(alpha: 0.5),
                    ),
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscurePassword
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                        color: Colors.white.withValues(alpha: 0.5),
                      ),
                      onPressed: () {
                        setState(() {
                          _obscurePassword = !_obscurePassword;
                        });
                      },
                    ),
                    filled: true,
                    fillColor: _card,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(
                        color: _accent,
                        width: 1.5,
                      ),
                    ),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Please enter your password';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    SizedBox(
                      height: 24,
                      width: 24,
                      child: Checkbox(
                        value: _rememberCredentials,
                        activeColor: _accent,
                        checkColor: Colors.white,
                        side: BorderSide(color: Colors.white.withValues(alpha: 0.4)),
                        onChanged: (val) {
                          setState(() {
                            _rememberCredentials = val ?? true;
                          });
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Remember credentials on this device',
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.white.withValues(alpha: 0.6),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 28),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _login,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _accent,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      elevation: 2,
                    ),
                    child: _isLoading
                        ? Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.5,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(width: 12),
                              const Text(
                                'Signing in...',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          )
                        : const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.login_rounded, size: 20),
                              SizedBox(width: 8),
                              Text(
                                'Login',
                                style: TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  'You can log in using either the email given by your HOD or your direct SIS portal register number and password.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.white.withValues(alpha: 0.35),
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
