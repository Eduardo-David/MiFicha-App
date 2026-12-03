import 'package:flutter/material.dart';
import '../../../tickets/presentation/screens/ticket_list_screen.dart';
import '../../../../services/auth_service.dart'; // Ajusta la ruta relativa según dónde guardes auth_service.dart
import 'login_screen.dart';

Route<T> slideFromRightRoute<T>(Widget page) {
  return PageRouteBuilder<T>(
    transitionDuration: const Duration(milliseconds: 420),
    reverseTransitionDuration: const Duration(milliseconds: 380),
    pageBuilder: (context, animation, secondaryAnimation) => page,
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      final isReversing = animation.status == AnimationStatus.reverse;

      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutQuart,
        reverseCurve: Curves.easeInQuart,
      );

      final offsetTween = Tween<Offset>(
        begin: Offset(isReversing ? -1.0 : 1.0, 0.0),
        end: Offset.zero,
      );

      final fadeTween = Tween<double>(
        begin: isReversing ? 0.85 : 0.35,
        end: 1.0,
      );

      return SlideTransition(
        position: offsetTween.animate(curved),
        child: FadeTransition(
          opacity: fadeTween.animate(curved),
          child: child,
        ),
      );
    },
  );
}

class SignInScreen extends StatefulWidget {
  final VoidCallback? onBackToWelcome;
  final VoidCallback? onGoToRegister;
  final VoidCallback? onForgotPassword;
  final VoidCallback? onSuccessLogin;
  final Future<void> Function(
    String email,
    String password,
    bool rememberCredentials,
  )? onSubmitLogin;

  const SignInScreen({
    super.key,
    this.onBackToWelcome,
    this.onGoToRegister,
    this.onForgotPassword,
    this.onSuccessLogin,
    this.onSubmitLogin,
  });

  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _obscurePassword = true;
  bool _rememberCredentials = false;
  bool _isLoading = false;

  static const Color _navyPrimary = Color(0xFF1E3246);
  static const Color _emeraldMuted = Color(0xFF437C68);
  static const Color _slateText = Color(0xFF64748B);
  static const Color _bgLight = Color(0xFFF7F9F8);
  static const Color _fieldFill = Color(0xFFFFFFFF);

  @override
  void initState() {
    super.initState();
    _loadSavedCredentials();
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _loadSavedCredentials() async {
    // Aquí puedes cargar correo y contraseña guardados si usas shared_preferences o flutter_secure_storage.
  }

  Future<void> _persistCredentialsIfNeeded(String email, String password) async {
    if (_rememberCredentials) {
      // Guardar credenciales si el usuario marcó "Recordar datos"
    } else {
      // Limpiar credenciales guardadas si desmarcó "Recordar datos"
    }
  }

  void _showErrorSnackBar(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        backgroundColor: const Color(0xFFDC2626),
      ),
    );
  }

  void _goToTicketList() {
    if (!mounted) return;
    if (widget.onSuccessLogin != null) {
      widget.onSuccessLogin!();
      return;
    }
    Navigator.of(context).pushAndRemoveUntil(
      slideFromRightRoute(const TicketListScreen()),
      (route) => false,
    );
  }

  Future<void> _handleLogin() async {
    if (!_formKey.currentState!.validate()) return;

    final email = _emailController.text.trim();
    final password = _passwordController.text;

    setState(() => _isLoading = true);

    try {
      await _persistCredentialsIfNeeded(email, password);

      if (widget.onSubmitLogin != null) {
        await widget.onSubmitLogin!(email, password, _rememberCredentials);
        _goToTicketList();
        return;
      }

      final result = await AuthService.login(
        email: email,
        password: password,
      );

      if (!mounted) return;

      if (!result.success) {
        _showErrorSnackBar(result.message);
        return;
      }

      _goToTicketList();
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bgLight,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Fila superior: solo botón volver
                Row(
                  mainAxisAlignment: MainAxisAlignment.start,
                  children: [
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: _navyPrimary.withValues(alpha: 0.10),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: _navyPrimary.withValues(alpha: 0.04),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: IconButton(
                        onPressed: () {
    if (widget.onBackToWelcome != null) {
      widget.onBackToWelcome!();
      return;
    }
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    } else {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (route) => false,
      );
    }
  },


                            
                        icon: const Icon(
                          Icons.arrow_back_ios_new_rounded,
                          color: _navyPrimary,
                          size: 18,
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 28),

                // Encabezado principal
                const Text(
                  '¡Qué bueno verte!\nInicia sesión',
                  style: TextStyle(
                    fontSize: 30,
                    fontWeight: FontWeight.w700,
                    color: _navyPrimary,
                    height: 1.18,
                    letterSpacing: -0.4,
                  ),
                ),

                const SizedBox(height: 8),

                const Text(
                  'Ingresa tu correo electrónico y contraseña para continuar.',
                  style: TextStyle(
                    fontSize: 14,
                    color: _slateText,
                    height: 1.4,
                  ),
                ),

                const SizedBox(height: 28),

                // Campo Correo electrónico
                TextFormField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  style: const TextStyle(
                    color: _navyPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                  ),
                  decoration: _styledInputDecoration(
                    hint: 'Ingresa tu correo electrónico',
                    prefixIcon: Icons.mail_outline_rounded,
                  ),
                  validator: (value) {
                    final trimmed = value?.trim() ?? '';
                    if (trimmed.isEmpty) {
                      return 'Por favor ingresa tu correo electrónico';
                    }
                    if (!trimmed.contains('@') || !trimmed.contains('.')) {
                      return 'Ingresa un correo electrónico válido';
                    }
                    return null;
                  },
                ),

                const SizedBox(height: 16),

                // Campo Contraseña
                TextFormField(
                  controller: _passwordController,
                  obscureText: _obscurePassword,
                  textInputAction: TextInputAction.done,
                  onFieldSubmitted: (_) => _handleLogin(),
                  style: const TextStyle(
                    color: _navyPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                  ),
                  decoration: _styledInputDecoration(
                    hint: 'Ingresa tu contraseña',
                    prefixIcon: Icons.lock_outline_rounded,
                    suffixIcon: IconButton(
                      onPressed: () {
                        setState(() => _obscurePassword = !_obscurePassword);
                      },
                      icon: Icon(
                        _obscurePassword
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                        color: _slateText,
                        size: 20,
                      ),
                    ),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Por favor ingresa tu contraseña';
                    }
                    if (value.length < 8) {
                      return 'La contraseña debe tener al menos 8 caracteres';
                    }
                    return null;
                  },
                ),

                const SizedBox(height: 12),

                // Fila dividida: Recordar datos (izquierda) / Olvidaste tu contraseña (derecha)
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    InkWell(
                      borderRadius: BorderRadius.circular(8),
                      onTap: () {
                        setState(
                          () => _rememberCredentials = !_rememberCredentials,
                        );
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            SizedBox(
                              width: 22,
                              height: 22,
                              child: Checkbox(
                                value: _rememberCredentials,
                                activeColor: _emeraldMuted,
                                side: BorderSide(
                                  color: _navyPrimary.withValues(alpha: 0.35),
                                  width: 1.4,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(5),
                                ),
                                onChanged: (value) {
                                  setState(() {
                                    _rememberCredentials = value ?? false;
                                  });
                                },
                              ),
                            ),
                            const SizedBox(width: 8),
                            const Text(
                              'Recordar datos',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                                color: _navyPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: widget.onForgotPassword ??
                          () {
                            // TODO: Navegar a la vista de recuperación de contraseña
                          },
                      style: TextButton.styleFrom(
                        foregroundColor: _slateText,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 4,
                          vertical: 4,
                        ),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: const Text(
                        '¿Olvidaste tu contraseña?',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 24),

                // Botón principal Iniciar sesión
                Container(
                  height: 54,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: _navyPrimary.withValues(alpha: 0.18),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _handleLogin,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _navyPrimary,
                      foregroundColor: Colors.white,
                      disabledBackgroundColor:
                          _navyPrimary.withValues(alpha: 0.6),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: _isLoading
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.4,
                              color: Colors.white,
                            ),
                          )
                        : const Text(
                            'Iniciar sesión',
                            style: TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0.3,
                            ),
                          ),
                  ),
                ),

                const SizedBox(height: 44),

                // Pie inferior para ir a Registrarse
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text(
                      '¿No tienes una cuenta? ',
                      style: TextStyle(fontSize: 13.5, color: _slateText),
                    ),
                    GestureDetector(
                      onTap: widget.onGoToRegister,
                      child: const Text(
                        'Regístrate ahora',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: _emeraldMuted,
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
      ),
    );
  }

  InputDecoration _styledInputDecoration({
    required String hint,
    required IconData prefixIcon,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(
        color: _slateText.withValues(alpha: 0.72),
        fontSize: 14.5,
        fontWeight: FontWeight.w400,
      ),
      filled: true,
      fillColor: _fieldFill,
      prefixIcon: Icon(
        prefixIcon,
        color: _navyPrimary.withValues(alpha: 0.65),
        size: 20,
      ),
      suffixIcon: suffixIcon,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: _navyPrimary.withValues(alpha: 0.10)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: _emeraldMuted, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Colors.redAccent, width: 1.2),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Colors.redAccent, width: 1.5),
      ),
    );
  }
}