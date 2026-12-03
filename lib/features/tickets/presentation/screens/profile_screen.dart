import 'package:flutter/material.dart';
import '../controllers/profile_controller.dart';
import '../../presentation/widgets/profile_wiget.dart';
import '../../../auth/presentation/screens/sign_in_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _controller = ProfileController();

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _loadProfile() async {
    setState(() => _controller.isLoading = true);
    await _controller.fetchProfile();
    if (mounted) setState(() {});
  }

  Future<void> _onSaveTap() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _controller.isSaving = true);
    final res = await _controller.saveContactProfile();
    if (!mounted) return;
    setState(() => _controller.isSaving = false);
    _showSnack(res.message, isError: !res.ok);
  }

  void _showSnack(String message, {required bool isError}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        backgroundColor:
            isError ? ProfilePalette.dangerRed : ProfilePalette.emeraldMuted,
      ),
    );
  }

  InputDecoration _dialogInputDecoration({
    required String label,
    required IconData icon,
    required Widget suffixIcon,
  }) {
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(fontSize: 13, color: ProfilePalette.slateText),
      filled: true,
      fillColor: ProfilePalette.bgLight,
      prefixIcon: Icon(
        icon,
        size: 20,
        color: ProfilePalette.navyPrimary.withValues(alpha: 0.65),
      ),
      suffixIcon: suffixIcon,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(
          color: ProfilePalette.navyPrimary.withValues(alpha: 0.12),
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(
          color: ProfilePalette.emeraldMuted,
          width: 1.5,
        ),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: ProfilePalette.dangerRed, width: 1.2),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: ProfilePalette.dangerRed, width: 1.5),
      ),
    );
  }

  void _showDeleteDialog() {
    final formKey = GlobalKey<FormState>();
    final passCtrl = TextEditingController();
    bool obscure = true;
    bool deleting = false;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: ProfilePalette.cardFill,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: BorderSide(
              color: ProfilePalette.dangerRed.withValues(alpha: 0.25),
            ),
          ),
          titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
          contentPadding: const EdgeInsets.symmetric(horizontal: 20),
          actionsPadding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: ProfilePalette.dangerRed.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.delete_forever_rounded,
                  color: ProfilePalette.dangerRed,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'Eliminar Cuenta',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: ProfilePalette.navyPrimary,
                  ),
                ),
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 4),
                  const Text(
                    'Esta acción eliminará permanentemente tu cuenta y desvinculará tu identidad y dispositivo. Ingresa tu contraseña para confirmar.',
                    style: TextStyle(
                      fontSize: 13,
                      color: ProfilePalette.slateText,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: passCtrl,
                    obscureText: obscure,
                    enabled: !deleting,
                    style: const TextStyle(
                      color: ProfilePalette.navyPrimary,
                      fontSize: 14.5,
                      fontWeight: FontWeight.w500,
                    ),
                    decoration: _dialogInputDecoration(
                      label: 'Contraseña actual',
                      icon: Icons.lock_outline_rounded,
                      suffixIcon: IconButton(
                        icon: Icon(
                          obscure
                              ? Icons.visibility_off_outlined
                              : Icons.visibility_outlined,
                          color: ProfilePalette.slateText,
                          size: 20,
                        ),
                        onPressed: () => setDialogState(() => obscure = !obscure),
                      ),
                    ),
                    validator: (v) =>
                        (v == null || v.isEmpty) ? 'Ingresa tu contraseña' : null,
                  ),
                ],
              ),
            ),
          ),
          actions: [
            IntrinsicHeight(
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed:
                          deleting ? null : () => Navigator.of(dialogCtx).pop(),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(44),
                        maximumSize: const Size.fromHeight(44),
                        padding: EdgeInsets.zero,
                        side: BorderSide(
                          color: ProfilePalette.navyPrimary.withValues(alpha: 0.20),
                          width: 1.2,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text(
                        'Cancelar',
                        style: TextStyle(
                          color: ProfilePalette.slateText,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: deleting
                          ? null
                          : () async {
                              if (!formKey.currentState!.validate()) return;
                              setDialogState(() => deleting = true);
                              final res =
                                  await _controller.deleteAccount(passCtrl.text);
                              if (!mounted) return;
                              _showSnack(res.message, isError: !res.deleted);
                              if (!res.deleted) {
                                if (dialogCtx.mounted) {
                                  setDialogState(() => deleting = false);
                                }
                                return;
                              }
                              if (dialogCtx.mounted) Navigator.of(dialogCtx).pop();
                              Navigator.of(context).pushAndRemoveUntil(
                                MaterialPageRoute(
                                  builder: (_) => const SignInScreen(),
                                ),
                                (route) => false,
                              );
                            },
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size.fromHeight(44),
                        maximumSize: const Size.fromHeight(44),
                        padding: EdgeInsets.zero,
                        backgroundColor: ProfilePalette.dangerRed,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: deleting
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Text(
                              'Eliminar',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showChangePasswordDialog() {
    final formKey = GlobalKey<FormState>();
    final currentCtrl = TextEditingController();
    final newCtrl = TextEditingController();
    final confirmCtrl = TextEditingController();

    bool obscureCurrent = true;
    bool obscureNew = true;
    bool obscureConfirm = true;
    bool isSubmitting = false;

    showDialog(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: ProfilePalette.cardFill,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: BorderSide(
              color: ProfilePalette.navyPrimary.withValues(alpha: 0.10),
            ),
          ),
          titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
          contentPadding: const EdgeInsets.symmetric(horizontal: 20),
          actionsPadding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: ProfilePalette.emeraldMuted.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.lock_reset_rounded,
                  color: ProfilePalette.emeraldMuted,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'Cambiar Contraseña',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: ProfilePalette.navyPrimary,
                  ),
                ),
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: currentCtrl,
                    obscureText: obscureCurrent,
                    style: const TextStyle(
                      color: ProfilePalette.navyPrimary,
                      fontSize: 14.5,
                      fontWeight: FontWeight.w500,
                    ),
                    decoration: _dialogInputDecoration(
                      label: 'Contraseña actual',
                      icon: Icons.lock_outline_rounded,
                      suffixIcon: IconButton(
                        icon: Icon(
                          obscureCurrent
                              ? Icons.visibility_off_outlined
                              : Icons.visibility_outlined,
                          color: ProfilePalette.slateText,
                          size: 20,
                        ),
                        onPressed: () => setDialogState(
                          () => obscureCurrent = !obscureCurrent,
                        ),
                      ),
                    ),
                    validator: (v) => (v == null || v.isEmpty)
                        ? 'Ingresa tu contraseña actual'
                        : null,
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: newCtrl,
                    obscureText: obscureNew,
                    style: const TextStyle(
                      color: ProfilePalette.navyPrimary,
                      fontSize: 14.5,
                      fontWeight: FontWeight.w500,
                    ),
                    decoration: _dialogInputDecoration(
                      label: 'Nueva contraseña',
                      icon: Icons.key_outlined,
                      suffixIcon: IconButton(
                        icon: Icon(
                          obscureNew
                              ? Icons.visibility_off_outlined
                              : Icons.visibility_outlined,
                          color: ProfilePalette.slateText,
                          size: 20,
                        ),
                        onPressed: () =>
                            setDialogState(() => obscureNew = !obscureNew),
                      ),
                    ),
                    validator: (v) => (v == null || v.length < 6)
                        ? 'Mínimo 6 caracteres'
                        : null,
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: confirmCtrl,
                    obscureText: obscureConfirm,
                    style: const TextStyle(
                      color: ProfilePalette.navyPrimary,
                      fontSize: 14.5,
                      fontWeight: FontWeight.w500,
                    ),
                    decoration: _dialogInputDecoration(
                      label: 'Confirmar nueva contraseña',
                      icon: Icons.key_rounded,
                      suffixIcon: IconButton(
                        icon: Icon(
                          obscureConfirm
                              ? Icons.visibility_off_outlined
                              : Icons.visibility_outlined,
                          color: ProfilePalette.slateText,
                          size: 20,
                        ),
                        onPressed: () => setDialogState(
                          () => obscureConfirm = !obscureConfirm,
                        ),
                      ),
                    ),
                    validator: (v) =>
                        v != newCtrl.text ? 'Las contraseñas no coinciden' : null,
                  ),
                ],
              ),
            ),
          ),
          actions: [
            IntrinsicHeight(
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: isSubmitting
                          ? null
                          : () => Navigator.of(dialogCtx).pop(),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(44),
                        maximumSize: const Size.fromHeight(44),
                        padding: EdgeInsets.zero,
                        side: BorderSide(
                          color: ProfilePalette.navyPrimary.withValues(alpha: 0.20),
                          width: 1.2,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text(
                        'Cancelar',
                        style: TextStyle(
                          color: ProfilePalette.slateText,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: isSubmitting
                          ? null
                          : () async {
                              if (!formKey.currentState!.validate()) return;
                              setDialogState(() => isSubmitting = true);
                              await Future<void>.delayed(
                                const Duration(milliseconds: 250),
                              );
                              if (!dialogCtx.mounted) return;
                              Navigator.of(dialogCtx).pop();
                              if (!mounted) return;
                              _showSnack(
                                'Cambio de contraseña pendiente de endpoint en el servidor.',
                                isError: false,
                              );
                            },
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size.fromHeight(44),
                        maximumSize: const Size.fromHeight(44),
                        padding: EdgeInsets.zero,
                        backgroundColor: ProfilePalette.navyPrimary,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: isSubmitting
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Text(
                              'Guardar',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final fullName =
        '${_controller.nameController.text.trim()} ${_controller.lastNameController.text.trim()}'
            .trim();
    final displayName = fullName.isEmpty ? 'Usuario' : fullName;

    return Scaffold(
      backgroundColor: ProfilePalette.bgLight,
      appBar: AppBar(
        backgroundColor: ProfilePalette.cardFill,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            color: ProfilePalette.navyPrimary,
            size: 18,
          ),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text(
          'Mi Perfil',
          style: TextStyle(
            color: ProfilePalette.navyPrimary,
            fontSize: 19,
            fontWeight: FontWeight.w700,
          ),
        ),
        actions: [
          if (!_controller.isLoading && _controller.loadError == null)
            IconButton(
              icon: _controller.isSaving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: ProfilePalette.emeraldMuted,
                      ),
                    )
                  : Icon(
                      _controller.isEditing
                          ? Icons.check_rounded
                          : Icons.edit_outlined,
                      color: _controller.isEditing
                          ? ProfilePalette.emeraldMuted
                          : ProfilePalette.navyPrimary,
                    ),
              onPressed: _controller.isSaving
                  ? null
                  : () {
                      if (_controller.isEditing) {
                        _onSaveTap();
                      } else {
                        setState(() => _controller.isEditing = true);
                      }
                    },
            ),
        ],
      ),
      body: _controller.isLoading
          ? const Center(
              child: CircularProgressIndicator(
                color: ProfilePalette.emeraldMuted,
              ),
            )
          : _controller.loadError != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          _controller.loadError!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: ProfilePalette.navyPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 14),
                        ElevatedButton(
                          onPressed: _loadProfile,
                          child: const Text('Reintentar'),
                        ),
                      ],
                    ),
                  ),
                )
              : RefreshIndicator(
                  color: ProfilePalette.emeraldMuted,
                  onRefresh: _loadProfile,
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(20),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Center(
                            child: Column(
                              children: [
                                CircleAvatar(
                                  radius: 40,
                                  backgroundColor: ProfilePalette.emeraldMuted
                                      .withValues(alpha: 0.12),
                                  child: const Icon(
                                    Icons.person_rounded,
                                    size: 44,
                                    color: ProfilePalette.emeraldMuted,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  displayName,
                                  style: const TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w700,
                                    color: ProfilePalette.navyPrimary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 24),
                          const Text(
                            'Datos Personales',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: ProfilePalette.navyPrimary,
                            ),
                          ),
                          const SizedBox(height: 12),
                          ProfileCard(
                            child: Column(
                              children: [
                                ProfileInputField(
                                  controller: _controller.nameController,
                                  label: 'Nombre(s)',
                                  icon: Icons.person_outline_rounded,
                                  enabled: false,
                                ),
                                const SizedBox(height: 14),
                                ProfileInputField(
                                  controller: _controller.lastNameController,
                                  label: 'Apellidos',
                                  icon: Icons.badge_outlined,
                                  enabled: false,
                                ),
                                const SizedBox(height: 14),
                                ProfileInputField(
                                  controller: _controller.ciController,
                                  label: 'Documento / C.I.',
                                  icon: Icons.credit_card_outlined,
                                  enabled: false,
                                ),
                                if (_controller.birthDate != null &&
                                    _controller.birthDate!.isNotEmpty) ...[
                                  const SizedBox(height: 14),
                                  ProfileReadOnlyTile(
                                    label: 'Fecha de Nacimiento',
                                    value: _controller.birthDate!,
                                    icon: Icons.cake_outlined,
                                  ),
                                ],
                                const SizedBox(height: 14),
                                ProfileInputField(
                                  controller: _controller.emailController,
                                  label: 'Correo Electrónico',
                                  icon: Icons.mail_outline_rounded,
                                  keyboardType: TextInputType.emailAddress,
                                  enabled: _controller.isEditing,
                                  validator: (v) {
                                    if (!_controller.isEditing) return null;
                                    final s = v?.trim() ?? '';
                                    if (s.isEmpty || !s.contains('@')) {
                                      return 'Ingresa un correo válido';
                                    }
                                    return null;
                                  },
                                ),
                                const SizedBox(height: 14),
                                ProfileInputField(
                                  controller: _controller.phoneController,
                                  label: 'Teléfono / Celular',
                                  icon: Icons.phone_outlined,
                                  keyboardType: TextInputType.phone,
                                  enabled: _controller.isEditing,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 24),
                          const Text(
                            'Seguridad',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: ProfilePalette.navyPrimary,
                            ),
                          ),
                          const SizedBox(height: 12),
                          ProfileCard(
                            padding: EdgeInsets.zero,
                            child: Column(
                              children: [
                                Material(
                                  color: Colors.transparent,
                                  child: InkWell(
                                    onTap: _showChangePasswordDialog,
                                    borderRadius: const BorderRadius.vertical(
                                      top: Radius.circular(18),
                                    ),
                                    child: Padding(
                                      padding: const EdgeInsets.all(16.0),
                                      child: Row(
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.all(10),
                                            decoration: BoxDecoration(
                                              color: ProfilePalette.emeraldMuted
                                                  .withValues(alpha: 0.12),
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                            ),
                                            child: const Icon(
                                              Icons.lock_outline_rounded,
                                              color: ProfilePalette.emeraldMuted,
                                              size: 20,
                                            ),
                                          ),
                                          const SizedBox(width: 14),
                                          const Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  'Cambiar Contraseña',
                                                  style: TextStyle(
                                                    fontSize: 14.5,
                                                    fontWeight: FontWeight.w700,
                                                    color: ProfilePalette
                                                        .navyPrimary,
                                                  ),
                                                ),
                                                SizedBox(height: 2),
                                                Text(
                                                  'Actualiza tu clave de acceso periódicamente',
                                                  style: TextStyle(
                                                    fontSize: 12,
                                                    color:
                                                        ProfilePalette.slateText,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          const Icon(
                                            Icons.arrow_forward_ios_rounded,
                                            size: 16,
                                            color: ProfilePalette.slateText,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                                Divider(
                                  height: 1,
                                  color: ProfilePalette.navyPrimary
                                      .withValues(alpha: 0.08),
                                ),
                                Material(
                                  color: Colors.transparent,
                                  child: InkWell(
                                    onTap: _showDeleteDialog,
                                    borderRadius: const BorderRadius.vertical(
                                      bottom: Radius.circular(18),
                                    ),
                                    child: Padding(
                                      padding: const EdgeInsets.all(16.0),
                                      child: Row(
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.all(10),
                                            decoration: BoxDecoration(
                                              color: ProfilePalette.dangerRed
                                                  .withValues(alpha: 0.12),
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                            ),
                                            child: const Icon(
                                              Icons.delete_outline_rounded,
                                              color: ProfilePalette.dangerRed,
                                              size: 20,
                                            ),
                                          ),
                                          const SizedBox(width: 14),
                                          const Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  'Eliminar Cuenta',
                                                  style: TextStyle(
                                                    fontSize: 14.5,
                                                    fontWeight: FontWeight.w700,
                                                    color:
                                                        ProfilePalette.dangerRed,
                                                  ),
                                                ),
                                                SizedBox(height: 2),
                                                Text(
                                                  'Elimina permanentemente tu cuenta y dispositivo',
                                                  style: TextStyle(
                                                    fontSize: 12,
                                                    color:
                                                        ProfilePalette.slateText,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          const Icon(
                                            Icons.arrow_forward_ios_rounded,
                                            size: 16,
                                            color: ProfilePalette.slateText,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ],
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