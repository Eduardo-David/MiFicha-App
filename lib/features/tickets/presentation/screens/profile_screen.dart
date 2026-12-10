import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../controllers/profile_controller.dart';
import '../../presentation/widgets/profile_wiget.dart';
import '../../../auth/presentation/screens/sign_in_screen.dart';

/// Resultado de una acción asíncrona de un diálogo (ok + mensaje para el usuario).
typedef _ActionResult = ({bool ok, String message});

/// Colores propios de esta pantalla, derivados de [ProfilePalette].
abstract final class _Ui {
  static const emeraldDeep = Color(0xFF2B5446);
  static const mint = Color(0xFFA7F3D0);

  static Color navyA(double a) =>
      ProfilePalette.navyPrimary.withValues(alpha: a);
  static Color emeraldA(double a) =>
      ProfilePalette.emeraldMuted.withValues(alpha: a);
  static Color dangerA(double a) =>
      ProfilePalette.dangerRed.withValues(alpha: a);
}

// Escala tipográfica: 24 título/nombre · 16 énfasis · 14 cuerpo · 12 etiquetas.

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _controller = ProfileController();

  bool get _ready => !_controller.isLoading && _controller.loadError == null;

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

  // ───────────── Carga y edición ─────────────

  Future<void> _loadProfile() async {
    setState(() => _controller.isLoading = true);
    await _controller.fetchProfile();
    if (mounted) setState(() {});
  }

  /// Pull-to-refresh: no reemplaza la pantalla por el skeleton.
  Future<void> _refresh() async {
    await _controller.fetchProfile();
    if (mounted) setState(() {});
  }

  Future<void> _onSaveTap() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => _controller.isSaving = true);
    final res = await _controller.saveContactProfile();
    if (!mounted) return;
    setState(() {
      _controller.isSaving = false;
      if (res.ok) _controller.isEditing = false;
    });
    if (res.ok) HapticFeedback.lightImpact();
    _showSnack(res.message, isError: !res.ok);
  }

  /// Cancelar edición: vuelve a leer el perfil para descartar lo escrito.
  void _cancelEditing() {
    FocusScope.of(context).unfocus();
    setState(() => _controller.isEditing = false);
    _refresh();
  }

  Future<void> _confirmDiscardAndLeave() async {
    final discard = await showDialog<bool>(
      context: context,
      builder: (_) => const _DiscardChangesDialog(),
    );
    if (discard != true || !mounted) return;
    setState(() => _controller.isEditing = false);
    Navigator.of(context).pop();
  }

  void _showSnack(String message, {required bool isError}) {
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
          backgroundColor:
              isError ? ProfilePalette.dangerRed : ProfilePalette.emeraldMuted,
        ),
      );
  }

  // ───────────── Diálogos ─────────────

  Future<void> _showChangePasswordDialog() async {
    final result = await showDialog<_ActionResult>(
      context: context,
      builder: (_) => _ChangePasswordDialog(onSubmit: _submitPasswordChange),
    );
    if (result == null || !mounted) return;
    _showSnack(result.message, isError: !result.ok);
  }

  Future<_ActionResult> _submitPasswordChange(
    String current,
    String next,
  ) async {
    // TODO: conectar con el endpoint real de cambio de contraseña.
    await Future<void>.delayed(const Duration(milliseconds: 250));
    return (
      ok: true,
      message: 'Cambio de contraseña pendiente de endpoint en el servidor.',
    );
  }

  Future<void> _showDeleteDialog() async {
    final result = await showDialog<_ActionResult>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _DeleteAccountDialog(onConfirm: _deleteAccount),
    );
    if (result == null || !mounted) return;
    _showSnack(result.message, isError: false);
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const SignInScreen()),
      (route) => false,
    );
  }

  Future<_ActionResult> _deleteAccount(String password) async {
    final res = await _controller.deleteAccount(password);
    return (ok: res.deleted, message: res.message);
  }

  // ───────────── UI ─────────────

  String _initials(String name, String lastName) {
    String first(String s) {
      final t = s.trim();
      return t.isEmpty ? '' : t.substring(0, 1).toUpperCase();
    }

    return '${first(name)}${first(lastName)}';
  }

  @override
  Widget build(BuildContext context) {
    final editing = _controller.isEditing;

    return PopScope(
      // Con cambios sin guardar, "atrás" pide confirmación.
      canPop: !editing,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        _confirmDiscardAndLeave();
      },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: const SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.dark,
          statusBarBrightness: Brightness.light,
        ),
        child: Scaffold(
          backgroundColor: ProfilePalette.bgLight,
          // Visible por encima del teclado mientras se edita.
          bottomNavigationBar: (editing && _ready)
              ? _EditBar(
                  saving: _controller.isSaving,
                  onCancel: _cancelEditing,
                  onSave: _onSaveTap,
                )
              : null,
          body: Column(
            children: [
              _ProfileHeader(
                showEdit: _ready && !editing,
                onBack: () => Navigator.of(context).maybePop(),
                onEdit: () {
                  HapticFeedback.selectionClick();
                  setState(() => _controller.isEditing = true);
                },
              ),
              Expanded(child: _buildBody()),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (_controller.isLoading) return const _ProfileSkeleton();

    if (_controller.loadError != null) {
      return _ErrorState(
        message: _controller.loadError!,
        onRetry: _loadProfile,
      );
    }

    final name = _controller.nameController.text.trim();
    final lastName = _controller.lastNameController.text.trim();
    final ci = _controller.ciController.text.trim();
    final fullName = '$name $lastName'.trim();
    final editing = _controller.isEditing;
    final birth = _controller.birthDate;

    final content = SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _IdentityHero(
              name: fullName.isEmpty ? 'Usuario' : fullName,
              initials: _initials(name, lastName),
              ci: ci,
            ),
            const SizedBox(height: 28),

            // ── Datos que el paciente no puede cambiar.
            const _SectionLabel('Identidad', trailing: _ReadOnlyHint()),
            const SizedBox(height: 12),
            _Card(
              child: _GroupedRows(
                children: [
                  _InfoRow(
                    icon: Icons.person_outline_rounded,
                    label: 'Nombre(s)',
                    value: name,
                  ),
                  _InfoRow(
                    icon: Icons.badge_outlined,
                    label: 'Apellidos',
                    value: lastName,
                  ),
                  _InfoRow(
                    icon: Icons.credit_card_outlined,
                    label: 'Documento / C.I.',
                    value: ci,
                  ),
                  if (birth != null && birth.isNotEmpty)
                    _InfoRow(
                      icon: Icons.cake_outlined,
                      label: 'Fecha de nacimiento',
                      value: birth,
                    ),
                ],
              ),
            ),
            const SizedBox(height: 28),

            // ── Contacto: lectura o edición según el modo.
            const _SectionLabel('Contacto'),
            const SizedBox(height: 12),
            _Card(
              child: AnimatedSize(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                alignment: Alignment.topCenter,
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 200),
                  child: editing
                      ? Padding(
                          key: const ValueKey('contact_edit'),
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            children: [
                              ProfileInputField(
                                controller: _controller.emailController,
                                label: 'Correo Electrónico',
                                icon: Icons.mail_outline_rounded,
                                keyboardType: TextInputType.emailAddress,
                                enabled: true,
                                validator: (v) {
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
                                enabled: true,
                              ),
                            ],
                          ),
                        )
                      : KeyedSubtree(
                          key: const ValueKey('contact_view'),
                          child: _GroupedRows(
                            children: [
                              _InfoRow(
                                icon: Icons.mail_outline_rounded,
                                label: 'Correo electrónico',
                                value:
                                    _controller.emailController.text.trim(),
                              ),
                              _InfoRow(
                                icon: Icons.phone_outlined,
                                label: 'Teléfono / Celular',
                                value:
                                    _controller.phoneController.text.trim(),
                              ),
                            ],
                          ),
                        ),
                ),
              ),
            ),
            const SizedBox(height: 28),

            // ── Seguridad.
            const _SectionLabel('Seguridad'),
            const SizedBox(height: 12),
            _Card(
              child: Material(
                color: Colors.transparent,
                borderRadius: BorderRadius.circular(20),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: _showChangePasswordDialog,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        const _IconTile(icon: Icons.lock_outline_rounded),
                        const SizedBox(width: 14),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Cambiar contraseña',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: ProfilePalette.navyPrimary,
                                ),
                              ),
                              SizedBox(height: 2),
                              Text(
                                'Actualiza tu clave de acceso periódicamente',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: ProfilePalette.slateText,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Icon(
                          Icons.chevron_right_rounded,
                          color: ProfilePalette.slateText,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 28),

            // ── Zona de peligro, separada de las acciones normales.
            _DangerZone(onDelete: _showDeleteDialog),
          ],
        ),
      ),
    );

    // Con cambios sin guardar, arrastrar para refrescar los borraría.
    if (editing) return content;
    return RefreshIndicator(
      color: ProfilePalette.emeraldMuted,
      onRefresh: _refresh,
      child: content,
    );
  }
}

// ───────────────────────── Header ─────────────────────────

class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader({
    required this.showEdit,
    required this.onBack,
    required this.onEdit,
  });

  final bool showEdit;
  final VoidCallback onBack;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.paddingOf(context).top;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(20, topInset + 12, 20, 12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [_Ui.emeraldA(0.12), ProfilePalette.bgLight],
        ),
      ),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Volver',
            style: IconButton.styleFrom(
              backgroundColor: ProfilePalette.cardFill,
              minimumSize: const Size(44, 44),
              shape: const CircleBorder(),
              side: BorderSide(color: _Ui.navyA(0.10)),
            ),
            icon: const Icon(
              Icons.arrow_back_ios_new_rounded,
              color: ProfilePalette.navyPrimary,
              size: 18,
            ),
            onPressed: onBack,
          ),
          const SizedBox(width: 14),
          const Expanded(
            child: Text(
              'Mi perfil',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: ProfilePalette.navyPrimary,
                fontSize: 24,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.6,
              ),
            ),
          ),
          // Acción con texto: más clara que un lápiz sin etiqueta.
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 180),
            child: showEdit
                ? OutlinedButton.icon(
                    key: const ValueKey('edit_button'),
                    onPressed: onEdit,
                    icon: const Icon(Icons.edit_outlined, size: 18),
                    label: const Text(
                      'Editar',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: ProfilePalette.navyPrimary,
                      backgroundColor: ProfilePalette.cardFill,
                      minimumSize: const Size(0, 44),
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      side: BorderSide(color: _Ui.navyA(0.14)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(22),
                      ),
                    ),
                  )
                : const SizedBox(key: ValueKey('no_edit'), height: 44),
          ),
        ],
      ),
    );
  }
}

// ───────────────────────── Identidad ─────────────────────────

class _IdentityHero extends StatelessWidget {
  const _IdentityHero({
    required this.name,
    required this.initials,
    required this.ci,
  });

  final String name;
  final String initials;
  final String ci;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        // Anillo + disco con iniciales.
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: _Ui.emeraldA(0.35), width: 2),
          ),
          child: Container(
            width: 68,
            height: 68,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: _Ui.emeraldDeep,
            ),
            child: initials.isEmpty
                ? const Icon(Icons.person_rounded, color: _Ui.mint, size: 32)
                : Text(
                    initials,
                    style: const TextStyle(
                      color: _Ui.mint,
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.5,
                    ),
                  ),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 24,
                  height: 1.15,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                  color: ProfilePalette.navyPrimary,
                ),
              ),
              if (ci.isNotEmpty) ...[
                const SizedBox(height: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: _Ui.emeraldA(0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.badge_outlined,
                        size: 14,
                        color: _Ui.emeraldDeep,
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          'C.I. $ci',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: _Ui.emeraldDeep,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

// ───────────────────────── Bloques de UI ─────────────────────────

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text, {this.trailing});

  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Semantics(
            header: true,
            child: Text(
              text.toUpperCase(),
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.1,
                color: ProfilePalette.slateText,
              ),
            ),
          ),
        ),
        ?trailing,
      ],
    );
  }
}

class _ReadOnlyHint extends StatelessWidget {
  const _ReadOnlyHint();

  @override
  Widget build(BuildContext context) {
    return const Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.lock_outline_rounded, size: 12, color: ProfilePalette.slateText),
        SizedBox(width: 4),
        Text(
          'Solo lectura',
          style: TextStyle(fontSize: 12, color: ProfilePalette.slateText),
        ),
      ],
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: ProfilePalette.cardFill,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _Ui.navyA(0.08)),
        boxShadow: [
          BoxShadow(
            color: _Ui.navyA(0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: child,
    );
  }
}

/// Filas separadas por líneas finas con sangría (alineadas al texto).
class _GroupedRows extends StatelessWidget {
  const _GroupedRows({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var i = 0; i < children.length; i++) ...[
          if (i > 0)
            Divider(
              height: 1,
              thickness: 1,
              indent: 70,
              endIndent: 16,
              color: _Ui.navyA(0.06),
            ),
          children[i],
        ],
      ],
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final empty = value.isEmpty;

    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            _IconTile(icon: icon),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: const TextStyle(
                      fontSize: 12,
                      color: ProfilePalette.slateText,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    empty ? 'Sin registrar' : value,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: empty ? FontWeight.w500 : FontWeight.w600,
                      color: empty
                          ? ProfilePalette.slateText
                          : ProfilePalette.navyPrimary,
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
}

class _IconTile extends StatelessWidget {
  const _IconTile({
    required this.icon,
    this.color = ProfilePalette.emeraldMuted,
  });

  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(icon, color: color, size: 20),
    );
  }
}

class _DangerZone extends StatelessWidget {
  const _DangerZone({required this.onDelete});

  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _Ui.dangerA(0.05),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _Ui.dangerA(0.22)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              _IconTile(
                icon: Icons.delete_outline_rounded,
                color: ProfilePalette.dangerRed,
              ),
              SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Eliminar cuenta',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: ProfilePalette.dangerRed,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Elimina permanentemente tu cuenta y dispositivo',
                      style: TextStyle(
                        fontSize: 12,
                        color: ProfilePalette.slateText,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            height: 44,
            child: OutlinedButton(
              onPressed: onDelete,
              style: OutlinedButton.styleFrom(
                foregroundColor: ProfilePalette.dangerRed,
                side: BorderSide(color: _Ui.dangerA(0.5)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: const Text(
                'Eliminar mi cuenta',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Barra inferior del modo edición: Cancelar / Guardar.
class _EditBar extends StatelessWidget {
  const _EditBar({
    required this.saving,
    required this.onCancel,
    required this.onSave,
  });

  final bool saving;
  final VoidCallback onCancel;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: ProfilePalette.cardFill,
        border: Border(top: BorderSide(color: _Ui.navyA(0.08))),
        boxShadow: [
          BoxShadow(
            color: _Ui.navyA(0.06),
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
          child: Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 48,
                  child: OutlinedButton(
                    onPressed: saving ? null : onCancel,
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(color: _Ui.navyA(0.20), width: 1.2),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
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
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: SizedBox(
                  height: 48,
                  child: FilledButton(
                    onPressed: saving ? null : onSave,
                    style: FilledButton.styleFrom(
                      backgroundColor: ProfilePalette.emeraldMuted,
                      disabledBackgroundColor: _Ui.emeraldA(0.6),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: saving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text(
                            'Guardar cambios',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ───────────────────────── Estados: carga y error ─────────────────────────

class _ProfileSkeleton extends StatefulWidget {
  const _ProfileSkeleton();

  @override
  State<_ProfileSkeleton> createState() => _ProfileSkeletonState();
}

class _ProfileSkeletonState extends State<_ProfileSkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final body = SingleChildScrollView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const _Bone(width: 76, height: 76, radius: 38),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _Bone(width: double.infinity, height: 22, radius: 8),
                    SizedBox(height: 10),
                    _Bone(width: 110, height: 24, radius: 12),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 28),
          const _Bone(width: 90, height: 12, radius: 6),
          const SizedBox(height: 12),
          const _Bone(width: double.infinity, height: 210, radius: 20),
          const SizedBox(height: 28),
          const _Bone(width: 80, height: 12, radius: 6),
          const SizedBox(height: 12),
          const _Bone(width: double.infinity, height: 130, radius: 20),
        ],
      ),
    );

    // Con "reducir movimiento" el skeleton queda quieto.
    if (MediaQuery.disableAnimationsOf(context)) return body;
    return FadeTransition(
      opacity: Tween<double>(begin: 0.45, end: 1).animate(
        CurvedAnimation(parent: _pulse, curve: Curves.easeInOut),
      ),
      child: body,
    );
  }
}

class _Bone extends StatelessWidget {
  const _Bone({required this.width, required this.height, required this.radius});

  final double width;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: _Ui.navyA(0.07),
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _Ui.dangerA(0.08),
              ),
              child: const Icon(
                Icons.cloud_off_rounded,
                color: ProfilePalette.dangerRed,
                size: 28,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'No pudimos cargar tu perfil',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: ProfilePalette.navyPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 14,
                color: ProfilePalette.slateText,
                height: 1.35,
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              height: 44,
              child: FilledButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text(
                  'Reintentar',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                ),
                style: FilledButton.styleFrom(
                  backgroundColor: ProfilePalette.navyPrimary,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ───────────────────────── Diálogos ─────────────────────────
//
// Cada diálogo es su propio StatefulWidget: es dueño de sus TextEditingController
// (y los libera en dispose, algo que antes no ocurría) y devuelve su resultado
// con Navigator.pop, sin tocar el estado ni el context de la pantalla.

InputDecoration _fieldDecoration({
  required String label,
  required IconData icon,
  Widget? suffix,
}) {
  OutlineInputBorder border(Color color, [double width = 1]) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: color, width: width),
      );

  return InputDecoration(
    labelText: label,
    labelStyle:
        const TextStyle(fontSize: 14, color: ProfilePalette.slateText),
    filled: true,
    fillColor: ProfilePalette.bgLight,
    prefixIcon: Icon(icon, size: 20, color: _Ui.navyA(0.65)),
    suffixIcon: suffix,
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    enabledBorder: border(_Ui.navyA(0.12)),
    disabledBorder: border(_Ui.navyA(0.08)),
    focusedBorder: border(ProfilePalette.emeraldMuted, 1.5),
    errorBorder: border(ProfilePalette.dangerRed, 1.2),
    focusedErrorBorder: border(ProfilePalette.dangerRed, 1.5),
  );
}

/// Campo de contraseña con su propio botón de mostrar/ocultar.
class _PasswordField extends StatefulWidget {
  const _PasswordField({
    required this.controller,
    required this.label,
    required this.icon,
    this.validator,
    this.enabled = true,
    this.autofocus = false,
    this.textInputAction,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final String label;
  final IconData icon;
  final String? Function(String?)? validator;
  final bool enabled;
  final bool autofocus;
  final TextInputAction? textInputAction;
  final VoidCallback? onSubmitted;

  @override
  State<_PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<_PasswordField> {
  bool _obscure = true;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: widget.controller,
      obscureText: _obscure,
      enabled: widget.enabled,
      autofocus: widget.autofocus,
      textInputAction: widget.textInputAction,
      onFieldSubmitted: (_) => widget.onSubmitted?.call(),
      style: const TextStyle(
        color: ProfilePalette.navyPrimary,
        fontSize: 14,
        fontWeight: FontWeight.w500,
      ),
      decoration: _fieldDecoration(
        label: widget.label,
        icon: widget.icon,
        suffix: IconButton(
          tooltip: _obscure ? 'Mostrar contraseña' : 'Ocultar contraseña',
          icon: Icon(
            _obscure
                ? Icons.visibility_off_outlined
                : Icons.visibility_outlined,
            color: ProfilePalette.slateText,
            size: 20,
          ),
          onPressed: () => setState(() => _obscure = !_obscure),
        ),
      ),
      validator: widget.validator,
    );
  }
}

class _DialogTitle extends StatelessWidget {
  const _DialogTitle({
    required this.icon,
    required this.text,
    this.color = ProfilePalette.emeraldMuted,
  });

  final IconData icon;
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _IconTile(icon: icon, color: color),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: ProfilePalette.navyPrimary,
            ),
          ),
        ),
      ],
    );
  }
}

class _DialogActions extends StatelessWidget {
  const _DialogActions({
    required this.primaryLabel,
    required this.primaryColor,
    required this.onPrimary,
    required this.onCancel,
    this.cancelLabel = 'Cancelar',
    this.busy = false,
  });

  final String primaryLabel;
  final Color primaryColor;
  final VoidCallback? onPrimary;
  final VoidCallback? onCancel;
  final String cancelLabel;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: SizedBox(
            height: 44,
            child: OutlinedButton(
              onPressed: busy ? null : onCancel,
              style: OutlinedButton.styleFrom(
                side: BorderSide(color: _Ui.navyA(0.20), width: 1.2),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: Text(
                cancelLabel,
                style: const TextStyle(
                  color: ProfilePalette.slateText,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: SizedBox(
            height: 44,
            child: FilledButton(
              onPressed: busy ? null : onPrimary,
              style: FilledButton.styleFrom(
                backgroundColor: primaryColor,
                disabledBackgroundColor: primaryColor.withValues(alpha: 0.6),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: busy
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Text(
                      primaryLabel,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Error dentro del diálogo. Antes se mostraba en un SnackBar que quedaba
/// tapado por el fondo oscuro del diálogo.
class _InlineError extends StatelessWidget {
  const _InlineError(this.message);

  final String message;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: _Ui.dangerA(0.07),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: _Ui.dangerA(0.25)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(
              Icons.error_outline_rounded,
              size: 18,
              color: ProfilePalette.dangerRed,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(
                  fontSize: 12,
                  height: 1.35,
                  color: ProfilePalette.dangerRed,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

AlertDialog _dialogShell({
  required Widget title,
  required Widget content,
  required Widget actions,
  Color borderColor = const Color(0x1A1E3246),
}) {
  return AlertDialog(
    backgroundColor: ProfilePalette.cardFill,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(24),
      side: BorderSide(color: borderColor),
    ),
    titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
    contentPadding: const EdgeInsets.symmetric(horizontal: 20),
    actionsPadding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
    title: title,
    content: SingleChildScrollView(child: content),
    actions: [actions],
  );
}

class _ChangePasswordDialog extends StatefulWidget {
  const _ChangePasswordDialog({required this.onSubmit});

  final Future<_ActionResult> Function(String current, String next) onSubmit;

  @override
  State<_ChangePasswordDialog> createState() => _ChangePasswordDialogState();
}

class _ChangePasswordDialogState extends State<_ChangePasswordDialog> {
  final _formKey = GlobalKey<FormState>();
  final _currentCtrl = TextEditingController();
  final _newCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();

  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _currentCtrl.dispose();
    _newCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _submitting = true;
      _error = null;
    });
    final res = await widget.onSubmit(_currentCtrl.text, _newCtrl.text);
    if (!mounted) return;
    if (res.ok) {
      Navigator.of(context).pop(res);
    } else {
      setState(() {
        _submitting = false;
        _error = res.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_submitting,
      child: _dialogShell(
        title: const _DialogTitle(
          icon: Icons.lock_reset_rounded,
          text: 'Cambiar contraseña',
        ),
        content: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 8),
              _PasswordField(
                controller: _currentCtrl,
                label: 'Contraseña actual',
                icon: Icons.lock_outline_rounded,
                enabled: !_submitting,
                autofocus: true,
                textInputAction: TextInputAction.next,
                validator: (v) => (v == null || v.isEmpty)
                    ? 'Ingresa tu contraseña actual'
                    : null,
              ),
              const SizedBox(height: 14),
              _PasswordField(
                controller: _newCtrl,
                label: 'Nueva contraseña',
                icon: Icons.key_outlined,
                enabled: !_submitting,
                textInputAction: TextInputAction.next,
                validator: (v) =>
                    (v == null || v.length < 6) ? 'Mínimo 6 caracteres' : null,
              ),
              const SizedBox(height: 14),
              _PasswordField(
                controller: _confirmCtrl,
                label: 'Confirmar nueva contraseña',
                icon: Icons.key_rounded,
                enabled: !_submitting,
                textInputAction: TextInputAction.done,
                onSubmitted: _submit,
                validator: (v) =>
                    v != _newCtrl.text ? 'Las contraseñas no coinciden' : null,
              ),
              if (_error != null) ...[
                const SizedBox(height: 14),
                _InlineError(_error!),
              ],
            ],
          ),
        ),
        actions: _DialogActions(
          primaryLabel: 'Guardar',
          primaryColor: ProfilePalette.navyPrimary,
          busy: _submitting,
          onPrimary: _submit,
          onCancel: () => Navigator.of(context).pop(),
        ),
      ),
    );
  }
}

class _DeleteAccountDialog extends StatefulWidget {
  const _DeleteAccountDialog({required this.onConfirm});

  final Future<_ActionResult> Function(String password) onConfirm;

  @override
  State<_DeleteAccountDialog> createState() => _DeleteAccountDialogState();
}

class _DeleteAccountDialogState extends State<_DeleteAccountDialog> {
  final _formKey = GlobalKey<FormState>();
  final _passCtrl = TextEditingController();

  bool _deleting = false;
  String? _error;

  @override
  void dispose() {
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _confirm() async {
    if (!_formKey.currentState!.validate()) return;
    HapticFeedback.mediumImpact();
    setState(() {
      _deleting = true;
      _error = null;
    });
    final res = await widget.onConfirm(_passCtrl.text);
    if (!mounted) return;
    if (res.ok) {
      Navigator.of(context).pop(res);
    } else {
      setState(() {
        _deleting = false;
        _error = res.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_deleting,
      child: _dialogShell(
        borderColor: _Ui.dangerA(0.25),
        title: const _DialogTitle(
          icon: Icons.delete_forever_rounded,
          text: 'Eliminar cuenta',
          color: ProfilePalette.dangerRed,
        ),
        content: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 4),
              const Text(
                'Esta acción eliminará permanentemente tu cuenta y desvinculará tu identidad y dispositivo. Ingresa tu contraseña para confirmar.',
                style: TextStyle(
                  fontSize: 14,
                  color: ProfilePalette.slateText,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 16),
              _PasswordField(
                controller: _passCtrl,
                label: 'Contraseña actual',
                icon: Icons.lock_outline_rounded,
                enabled: !_deleting,
                autofocus: true,
                textInputAction: TextInputAction.done,
                onSubmitted: _confirm,
                validator: (v) =>
                    (v == null || v.isEmpty) ? 'Ingresa tu contraseña' : null,
              ),
              if (_error != null) ...[
                const SizedBox(height: 14),
                _InlineError(_error!),
              ],
            ],
          ),
        ),
        actions: _DialogActions(
          primaryLabel: 'Eliminar',
          primaryColor: ProfilePalette.dangerRed,
          busy: _deleting,
          onPrimary: _confirm,
          onCancel: () => Navigator.of(context).pop(),
        ),
      ),
    );
  }
}

class _DiscardChangesDialog extends StatelessWidget {
  const _DiscardChangesDialog();

  @override
  Widget build(BuildContext context) {
    return _dialogShell(
      title: const _DialogTitle(
        icon: Icons.edit_off_outlined,
        text: 'Descartar cambios',
        color: ProfilePalette.navyPrimary,
      ),
      content: const Padding(
        padding: EdgeInsets.only(top: 4),
        child: Text(
          'Tienes cambios sin guardar en tu contacto. Si sales ahora, se perderán.',
          style: TextStyle(
            fontSize: 14,
            color: ProfilePalette.slateText,
            height: 1.4,
          ),
        ),
      ),
      actions: _DialogActions(
        cancelLabel: 'Seguir editando',
        primaryLabel: 'Descartar',
        primaryColor: ProfilePalette.navyPrimary,
        onCancel: () => Navigator.of(context).pop(false),
        onPrimary: () => Navigator.of(context).pop(true),
      ),
    );
  }
}