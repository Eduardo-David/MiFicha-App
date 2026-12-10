import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'sign_in_screen.dart';
import '../../../tickets/presentation/screens/ticket_list_screen.dart';
import '../../../../services/auth_service.dart'; // Ajusta la ruta relativa según dónde guardes auth_service.dart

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

class RegisterOcrScreen extends StatefulWidget {
  final VoidCallback? onBackToWelcome;
  final VoidCallback? onGoToLogin;
  final VoidCallback? onSuccessRegister;
  final Future<void> Function({
    required String names,
    required String lastNames,
    required String ci,
    required String birthDate,
    required String phone,
    required String email,
    required String password,
    String? androidId,
  })? onSubmitRegister;

  const RegisterOcrScreen({
    super.key,
    this.onBackToWelcome,
    this.onGoToLogin,
    this.onSuccessRegister,
    this.onSubmitRegister,
  });

  @override
  State<RegisterOcrScreen> createState() => _RegisterOcrScreenState();
}

class _RegisterOcrScreenState extends State<RegisterOcrScreen> {
  static const MethodChannel _deviceChannel =
      MethodChannel('mificha/device_info');

  static final RegExp _lettersOnlyRegex =
      RegExp(r'^[a-zA-ZáéíóúÁÉÍÓÚüÜñÑ\s]+$');
  static final RegExp _digitsOnlyRegex = RegExp(r'^\d+$');
  static final RegExp _emailRegex =
      RegExp(r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$');

  final _formKey = GlobalKey<FormState>();

  final _namesController = TextEditingController();
  final _lastNamesController = TextEditingController();
  final _ciController = TextEditingController();
  final _birthDateController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  DateTime? _selectedBirthDate;
  bool _obscurePassword = true;
  bool _isLoading = false;
  bool _loadingAndroidId = true;
  String? _androidId;

  static const Color _navyPrimary = Color(0xFF1E3246);
  static const Color _emeraldMuted = Color(0xFF437C68);
  static const Color _slateText = Color(0xFF64748B);
  static const Color _bgLight = Color(0xFFF7F9F8);
  static const Color _fieldFill = Color(0xFFFFFFFF);

  @override
  void initState() {
    super.initState();
    _loadAndroidId();
  }

  @override
  void dispose() {
    _namesController.dispose();
    _lastNamesController.dispose();
    _ciController.dispose();
    _birthDateController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _loadAndroidId() async {
    try {
      final String? id =
          await _deviceChannel.invokeMethod<String>('getAndroidId');
      if (!mounted) return;
      setState(() {
        _androidId = (id != null && id.trim().isNotEmpty) ? id.trim() : null;
        _loadingAndroidId = false;
      });
    } on PlatformException {
      if (!mounted) return;
      setState(() {
        _androidId = null;
        _loadingAndroidId = false;
      });
    }
  }

  Future<void> _pickBirthDate() async {
    final now = DateTime.now();
    final initialDate = _selectedBirthDate ?? DateTime(now.year - 20, 1, 1);

    final picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(1920),
      lastDate: now,
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: _navyPrimary,
              onPrimary: Colors.white,
              secondary: _emeraldMuted,
              onSurface: _navyPrimary,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null && mounted) {
      final day = picked.day.toString().padLeft(2, '0');
      final month = picked.month.toString().padLeft(2, '0');
      final year = picked.year.toString();

      setState(() {
        _selectedBirthDate = picked;
        _birthDateController.text = '$day/$month/$year';
      });
    }
  }

  String? _validateLettersOnly(String? value, String emptyMsg, String fieldName) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return emptyMsg;
    }
    if (!_lettersOnlyRegex.hasMatch(trimmed)) {
      return '$fieldName solo puede contener letras y espacios';
    }
    return null;
  }

  String? _validateDigitsOnly(
    String? value, {
    required String emptyMsg,
    required String invalidMsg,
    int minLength = 5,
    int maxLength = 15,
  }) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return emptyMsg;
    }
    if (!_digitsOnlyRegex.hasMatch(trimmed) ||
        trimmed.length < minLength ||
        trimmed.length > maxLength) {
      return invalidMsg;
    }
    return null;
  }

  String? _validateEmail(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Por favor ingresa tu correo electrónico';
    }
    if (!_emailRegex.hasMatch(trimmed)) {
      return 'Ingresa un correo electrónico válido (ej. usuario@correo.com)';
    }
    return null;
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
    if (widget.onSuccessRegister != null) {
      widget.onSuccessRegister!();
      return;
    }
    Navigator.of(context).pushAndRemoveUntil(
      slideFromRightRoute(const TicketListScreen()),
      (route) => false,
    );
  }

  Future<void> _handleRegister() async {
    if (!_formKey.currentState!.validate()) return;

    final resolvedAndroidId = (_androidId != null && _androidId!.isNotEmpty)
        ? _androidId!
        : 'unknown-device';

    setState(() => _isLoading = true);

    try {
      if (widget.onSubmitRegister != null) {
        await widget.onSubmitRegister!(
          names: _namesController.text.trim(),
          lastNames: _lastNamesController.text.trim(),
          ci: _ciController.text.trim(),
          birthDate: _birthDateController.text.trim(),
          phone: _phoneController.text.trim(),
          email: _emailController.text.trim(),
          password: _passwordController.text,
          androidId: resolvedAndroidId,
        );
        _goToTicketList();
        return;
      }

      final result = await AuthService.register(
        firstName: _namesController.text.trim(),
        lastName: _lastNamesController.text.trim(),
        identityCard: _ciController.text.trim(),
        birthDate: _birthDateController.text.trim(),
        phone: _phoneController.text.trim(),
        email: _emailController.text.trim(),
        password: _passwordController.text,
        androidId: resolvedAndroidId,
      );

      if (!mounted) return;

      if (!result.success) {
        _showErrorSnackBar(result.message);
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result.message),
          behavior: SnackBarBehavior.floating,
          backgroundColor: _emeraldMuted,
        ),
      );

      _goToTicketList();
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _navigateToSignIn() {
    if (widget.onGoToLogin != null) {
      widget.onGoToLogin!();
      return;
    }
    Navigator.of(context).pushReplacement(
      slideFromRightRoute(const SignInScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool hasAndroidId = _androidId != null && _androidId!.isNotEmpty;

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
                // Fila superior: botón volver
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
                        onPressed: widget.onBackToWelcome ??
                            () => Navigator.of(context).pop(),
                        icon: const Icon(
                          Icons.arrow_back_ios_new_rounded,
                          color: _navyPrimary,
                          size: 18,
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 24),

                // Encabezado
                const Text(
                  'Crea tu cuenta\nen MiFicha',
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
                  'Completa tus datos personales para registrar tu acceso clínico.',
                  style: TextStyle(
                    fontSize: 14,
                    color: _slateText,
                    height: 1.4,
                  ),
                ),

                const SizedBox(height: 24),

                // Nombres (solo letras y espacios)
                TextFormField(
                  controller: _namesController,
                  keyboardType: TextInputType.name,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(
                      RegExp(r'[a-zA-ZáéíóúÁÉÍÓÚüÜñÑ\s]'),
                    ),
                  ],
                  style: const TextStyle(
                    color: _navyPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                  ),
                  decoration: _styledInputDecoration(
                    hint: 'Nombres',
                    prefixIcon: Icons.person_outline_rounded,
                  ),
                  validator: (value) => _validateLettersOnly(
                    value,
                    'Por favor ingresa tus nombres',
                    'Los nombres',
                  ),
                ),

                const SizedBox(height: 14),

                // Apellidos (solo letras y espacios)
                TextFormField(
                  controller: _lastNamesController,
                  keyboardType: TextInputType.name,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(
                      RegExp(r'[a-zA-ZáéíóúÁÉÍÓÚüÜñÑ\s]'),
                    ),
                  ],
                  style: const TextStyle(
                    color: _navyPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                  ),
                  decoration: _styledInputDecoration(
                    hint: 'Apellidos',
                    prefixIcon: Icons.badge_outlined,
                  ),
                  validator: (value) => _validateLettersOnly(
                    value,
                    'Por favor ingresa tus apellidos',
                    'Los apellidos',
                  ),
                ),

                const SizedBox(height: 14),

                // CI (únicamente números)
                TextFormField(
                  controller: _ciController,
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.next,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(12),
                  ],
                  style: const TextStyle(
                    color: _navyPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                  ),
                  decoration: _styledInputDecoration(
                    hint: 'Cédula de identidad (CI)',
                    prefixIcon: Icons.credit_card_outlined,
                  ),
                  validator: (value) => _validateDigitsOnly(
                    value,
                    emptyMsg: 'Por favor ingresa tu CI',
                    invalidMsg: 'El CI solo debe contener números (5 a 12 dígitos)',
                    minLength: 5,
                    maxLength: 12,
                  ),
                ),

                const SizedBox(height: 14),

                // Fecha de nacimiento
                TextFormField(
                  controller: _birthDateController,
                  readOnly: true,
                  onTap: _pickBirthDate,
                  style: const TextStyle(
                    color: _navyPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                  ),
                  decoration: _styledInputDecoration(
                    hint: 'Fecha de nacimiento (DD/MM/AAAA)',
                    prefixIcon: Icons.cake_outlined,
                    suffixIcon: Icon(
                      Icons.calendar_today_rounded,
                      color: _navyPrimary.withValues(alpha: 0.65),
                      size: 19,
                    ),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Selecciona tu fecha de nacimiento';
                    }
                    return null;
                  },
                ),

                const SizedBox(height: 14),

                // Teléfono (únicamente números)
                TextFormField(
                  controller: _phoneController,
                  keyboardType: TextInputType.phone,
                  textInputAction: TextInputAction.next,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(15),
                  ],
                  style: const TextStyle(
                    color: _navyPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                  ),
                  decoration: _styledInputDecoration(
                    hint: 'Teléfono celular',
                    prefixIcon: Icons.phone_outlined,
                  ),
                  validator: (value) => _validateDigitsOnly(
                    value,
                    emptyMsg: 'Por favor ingresa tu teléfono',
                    invalidMsg:
                        'El teléfono solo debe contener números (7 a 15 dígitos)',
                    minLength: 7,
                    maxLength: 15,
                  ),
                ),

                const SizedBox(height: 14),

                // Correo electrónico
                TextFormField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  inputFormatters: [
                    FilteringTextInputFormatter.deny(RegExp(r'\s')),
                  ],
                  style: const TextStyle(
                    color: _navyPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                  ),
                  decoration: _styledInputDecoration(
                    hint: 'Correo electrónico',
                    prefixIcon: Icons.mail_outline_rounded,
                  ),
                  validator: _validateEmail,
                ),

                const SizedBox(height: 14),

                // Contraseña
                TextFormField(
                  controller: _passwordController,
                  obscureText: _obscurePassword,
                  textInputAction: TextInputAction.done,
                  onFieldSubmitted: (_) => _handleRegister(),
                  style: const TextStyle(
                    color: _navyPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                  ),
                  decoration: _styledInputDecoration(
                    hint: 'Crea una contraseña (mín. 8 caracteres)',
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
                      return 'Por favor ingresa una contraseña';
                    }
                    if (value.length < 8) {
                      return 'Usa al menos 8 caracteres';
                    }
                    return null;
                  },
                ),

                const SizedBox(height: 14),

                // Casilla oculta de Android ID + nota explicativa
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 15,
                      ),
                      decoration: BoxDecoration(
                        color: _fieldFill,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: _navyPrimary.withValues(alpha: 0.10),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.phonelink_lock_rounded,
                            color: _navyPrimary.withValues(alpha: 0.65),
                            size: 20,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              hasAndroidId ? '••••••••••••' : '••••••',
                              style: const TextStyle(
                                color: _navyPrimary,
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 2.0,
                              ),
                            ),
                          ),
                          Text(
                            _loadingAndroidId
                                ? 'Detectando...'
                                : (hasAndroidId ? 'Listo' : 'No disponible'),
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: hasAndroidId ? _emeraldMuted : _slateText,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'ID del dispositivo (Android ID): se obtiene automáticamente al abrir esta pantalla y sirve para vincular tu cuenta a este teléfono y reforzar el control de acceso.',
                      style: TextStyle(
                        fontSize: 12,
                        color: _slateText,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 24),

                // Botón principal Registrarse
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
                    onPressed: _isLoading ? null : _handleRegister,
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
                            'Registrarse',
                            style: TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0.3,
                            ),
                          ),
                  ),
                ),

                const SizedBox(height: 32),

                // Enlace inferior: ¿Ya tienes cuenta? Inicia sesión
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text(
                      '¿Ya tienes una cuenta? ',
                      style: TextStyle(fontSize: 13.5, color: _slateText),
                    ),
                    GestureDetector(
                      onTap: _navigateToSignIn,
                      child: const Text(
                        'Inicia sesión',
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
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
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