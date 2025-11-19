
// lib/presentation/views/profile/profile_view.dart

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:get/get.dart';
import '../../../data/models.dart';
import '../../../shared/app_theme.dart';
import '../../controllers/profile_controller.dart';
 
class ProfileView extends StatefulWidget {
  const ProfileView({super.key});

  @override
  State<ProfileView> createState() => _ProfileViewState();
}

class _ProfileViewState extends State<ProfileView> {
  late final ProfileController _controller;

  @override
  void initState() {
    super.initState();
    _controller = Get.find<ProfileController>();
  }

  void _updateDisplayName(String newName) async {
    await _controller.updateDisplayName(newName);
  }

  Future<void> _openProfileDetails() async {
    final user = _controller.user.value;
    if (user == null || user.isAnonymous) return;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        final padding = MediaQuery.of(context).viewInsets;
        return Padding(
          padding: EdgeInsets.only(bottom: padding.bottom),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: _ProfileDetailsCard(
                profile: _controller.profile.value,
                isAnonymous: false,
                loading: _controller.loadingProfile.value,
                error: _controller.profileError.value,
                onEdit: () async {
                  Navigator.of(context).pop();
                  await _editProfile();
                },
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _editProfile() async {
    final user = _controller.user.value;
    if (user == null || user.isAnonymous) return;

    final current = _controller.profile.value;
    final nombreCtrl =
        TextEditingController(text: current?.displayName ?? (user.displayName ?? ''));
    final telefonoCtrl = TextEditingController(text: current?.telefono ?? '');
    final carreraCtrl = TextEditingController(text: current?.carrera ?? '');
    final semestreCtrl = TextEditingController(text: current?.semestre ?? '');
    final codigoCtrl = TextEditingController(text: current?.codigoEstudiante ?? '');
    final campusOptions = <String>['Campus Principal', 'Campus Norte', 'Campus Sur'];
    final idiomaOptions = <String>['es', 'en'];
    String selectedCampus = current?.campus ?? '';
    String selectedIdioma = current?.idioma ?? 'es';

    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setStateDialog) {
            return AlertDialog(
              title: const Text('Editar perfil'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Nombre',
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: nombreCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Nombre',
                        prefixIcon: Icon(Icons.person),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Datos personales',
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: telefonoCtrl,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(
                        labelText: 'Teléfono',
                        prefixIcon: Icon(Icons.phone),
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: carreraCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Carrera',
                        prefixIcon: Icon(Icons.school),
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: semestreCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Semestre',
                        prefixIcon: Icon(Icons.timeline),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Datos académicos',
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      value: selectedCampus.isEmpty ? null : selectedCampus,
                      decoration: const InputDecoration(
                        labelText: 'Campus',
                        prefixIcon: Icon(Icons.location_city),
                      ),
                      items: campusOptions
                          .map(
                            (c) => DropdownMenuItem<String>(
                              value: c,
                              child: Text(c),
                            ),
                          )
                          .toList(),
                      onChanged: (value) {
                        setStateDialog(() {
                          selectedCampus = value ?? '';
                        });
                      },
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: codigoCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Código estudiante',
                        prefixIcon: Icon(Icons.badge_outlined),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Preferencias',
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      value: selectedIdioma,
                      decoration: const InputDecoration(
                        labelText: 'Idioma',
                        prefixIcon: Icon(Icons.language),
                      ),
                      items: idiomaOptions
                          .map(
                            (i) => DropdownMenuItem<String>(
                              value: i,
                              child: Text(i == 'es' ? 'Español' : 'Inglés'),
                            ),
                          )
                          .toList(),
                      onChanged: (value) {
                        setStateDialog(() {
                          selectedIdioma = value ?? 'es';
                        });
                      },
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(false),
                  child: const Text('Cancelar'),
                ),
                FilledButton(
                  onPressed: () => Navigator.of(dialogContext).pop(true),
                  child: const Text('Guardar'),
                ),
              ],
            );
          },
        );
      },
    );

    if (result != true) return;

    String? _nullIfEmpty(String s) {
      final t = s.trim();
      return t.isEmpty ? null : t;
    }

    final displayName =
        _nullIfEmpty(nombreCtrl.text) ?? current?.displayName ?? (user.displayName ?? '');

    final updated = UserProfile(
      uid: user.uid,
      email: current?.email ?? (user.email ?? ''),
      displayName: displayName,
      photoUrl: current?.photoUrl,
      telefono: _nullIfEmpty(telefonoCtrl.text),
      carrera: _nullIfEmpty(carreraCtrl.text),
      semestre: _nullIfEmpty(semestreCtrl.text),
      campus: _nullIfEmpty(selectedCampus),
      codigoEstudiante: _nullIfEmpty(codigoCtrl.text),
      notifCitas: current?.notifCitas ?? true,
      notifEmail: current?.notifEmail ?? true,
      idioma: selectedIdioma,
      createdAt: current?.createdAt,
      updatedAt: DateTime.now(),
    );

    try {
      await _controller.saveProfile(updated);
      if (displayName.trim().isNotEmpty) {
        await _controller.updateDisplayName(displayName.trim());
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Perfil actualizado')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('No se pudo guardar el perfil: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    final controller = _controller;

    return Obx(() {
      final user = controller.user.value;
      final isAnonymous = user?.isAnonymous ?? false;
      final name = isAnonymous ? 'Invitado' : (user?.displayName ?? 'Sin nombre');
      final email = isAnonymous ? 'Sesión anónima' : (user?.email ?? 'Sin correo');

      return Scaffold(
        body: CustomScrollView(
          slivers: [
            SliverAppBar(
            pinned: true,
            expandedHeight: 180,
            elevation: 0,
            backgroundColor: c.primary,
            flexibleSpace: FlexibleSpaceBar(
              titlePadding: const EdgeInsetsDirectional.only(
                start: 16,
                bottom: 12,
              ),
              title: const Text('Perfil'),
              background: Stack(
                fit: StackFit.expand,
                children: [
                  Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [c.primaryContainer, c.primary],
                      ),
                    ),
                  ),
                  Positioned(
                    right: -30,
                    top: -10,
                    child: Container(
                      width: 160,
                      height: 160,
                      decoration: BoxDecoration(
                        color: c.onPrimary.withOpacity(0.06),
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                child: _UserHeaderCard(
                  name: name,
                  email: email,
                  isAnonymous: isAnonymous,
                  onChangeName: _updateDisplayName,
                  onOpenDetails: _openProfileDetails,
                ),
              ),
            ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: _QuickStatsRow(),
            ),
          ),
          SliverToBoxAdapter(child: const SizedBox(height: 12)),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: const _NextAppointmentBanner(),
            ),
          ),
          SliverToBoxAdapter(child: const SizedBox(height: 16)),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: _SettingsCard(),
            ),
          ),
          SliverToBoxAdapter(child: const SizedBox(height: 16)),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: _SupportCard(),
            ),
          ),
            const SliverToBoxAdapter(child: SizedBox(height: 24)),
          ],
        ),
      );
    });
  }
}

class _NextAppointmentBanner extends StatelessWidget {
  const _NextAppointmentBanner();

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    final controller = Get.find<ProfileController>();

    return Obx(() {
      final a = controller.nextAppointment.value;
      if (a == null) {
        return Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: c.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: c.outlineVariant.withValues(alpha: 0.6)),
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: c.primary.withValues(alpha: 0.12),
                child: Icon(Icons.event_available, color: c.primary, size: 20),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Aún no tienes una próxima cita agendada.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            ],
          ),
        );
      }
        final dateLabel =
            '${a.startAt.year}-${a.startAt.month.toString().padLeft(2, '0')}-${a.startAt.day.toString().padLeft(2, '0')}';
        final startLabel = TimeOfDay.fromDateTime(a.startAt).format(context);
        final endLabel = TimeOfDay.fromDateTime(a.endAt).format(context);

      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: c.outlineVariant.withValues(alpha: 0.6)),
        ),
        child: Row(
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: c.primary.withValues(alpha: 0.12),
              child: Icon(Icons.event_available, color: c.primary, size: 20),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Próxima cita',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '$dateLabel • $startLabel – $endLabel',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    a.campus,
                    style: Theme.of(context)
                        .textTheme
                        .bodySmall
                        ?.copyWith(color: Theme.of(context).hintColor),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    });
  }
}

class _ProfileDetailsCard extends StatelessWidget {
  final UserProfile? profile;
  final bool isAnonymous;
  final bool loading;
  final String? error;
  final VoidCallback onEdit;

  const _ProfileDetailsCard({
    required this.profile,
    required this.isAnonymous,
    required this.loading,
    required this.error,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;

    if (isAnonymous) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: c.outlineVariant.withValues(alpha: 0.6)),
        ),
        child: Text(
          'Has iniciado sesión como invitado. Inicia sesión con tu correo para ver y editar tus datos.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      );
    }

    if (loading) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: CircularProgressIndicator(color: c.primary),
        ),
      );
    }

    if (error != null) {
      return Padding(
        padding: const EdgeInsets.all(16),
        child: Text(
          error!,
          style: TextStyle(color: c.error),
        ),
      );
    }

    final p = profile;
    if (p == null) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: c.outlineVariant.withValues(alpha: 0.6)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Perfil no configurado aún.'),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: onEdit,
                icon: const Icon(Icons.edit_outlined),
                label: const Text('Completar perfil'),
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: c.outlineVariant.withValues(alpha: 0.6)),
      ),
      child: Column(
        children: [
          _Tile(
            leading: const Icon(Icons.phone),
            title: 'Teléfono',
            subtitle: p.telefono ?? 'No registrado',
          ),
          const Divider(height: 0),
          _Tile(
            leading: const Icon(Icons.school),
            title: 'Carrera',
            subtitle: p.carrera ?? 'No registrada',
          ),
          const Divider(height: 0),
          _Tile(
            leading: const Icon(Icons.timeline),
            title: 'Semestre',
            subtitle: p.semestre ?? 'No registrado',
          ),
          const Divider(height: 0),
          _Tile(
            leading: const Icon(Icons.badge_outlined),
            title: 'Código estudiante',
            subtitle: p.codigoEstudiante ?? 'No registrado',
          ),
          const Divider(height: 0),
          _Tile(
            leading: const Icon(Icons.language),
            title: 'Idioma',
            subtitle: p.idioma,
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: onEdit,
              icon: const Icon(Icons.edit_outlined),
              label: const Text('Editar datos'),
            ),
          ),
        ],
      ),
    );
  }
}

/* ===========================
   Encabezado con avatar y acciones
   =========================== */
class _UserHeaderCard extends StatelessWidget {
  final String name;
  final String email;
  final bool isAnonymous;
  final void Function(String) onChangeName;
  final VoidCallback onOpenDetails;
  const _UserHeaderCard({
    required this.name,
    required this.email,
    required this.isAnonymous,
    required this.onChangeName,
    required this.onOpenDetails,
  });

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: c.outlineVariant.withValues(alpha: 0.6)),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 34,
            backgroundColor: c.primary.withOpacity(0.12),
            child: Icon(Icons.person, color: c.primary, size: 32),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  email,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 10),
                if (isAnonymous)
                  Text(
                    'Sesión de invitado: inicia sesión para editar tu perfil.',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).hintColor,
                        ),
                  )
                else
                  Row(
                    children: [
                      FilledButton.icon(
                        onPressed: onOpenDetails,
                        icon: const Icon(Icons.edit_outlined),
                        label: const Text('Datos de perfil'),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/* ===========================
   Mini estadísticas
   =========================== */
class _QuickStatsRow extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    Widget stat(IconData icon, String label, String value) {
      return Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            color: c.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: c.outlineVariant.withValues(alpha: 0.6)),
          ),
          child: Column(
            children: [
              Icon(icon, color: c.primary),
              const SizedBox(height: 6),
              Text(value, style: const TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 2),
              Text(label, style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
        ),
      );
    }

    final controller = Get.find<ProfileController>();

    return Obx(() {
      final upcoming = controller.upcomingCount.value;
      final completed = controller.completedCount.value;
      final pending = controller.pendingCount.value;

      return Row(
        children: [
          stat(Icons.event_available, 'Citas próximas', upcoming.toString()),
          const SizedBox(width: 12),
          stat(Icons.history, 'Completadas', completed.toString()),
          const SizedBox(width: 12),
          stat(Icons.timer, 'Pendientes', pending.toString()),
        ],
      );
    });
  }
}

/* ===========================
   Ajustes principales
   =========================== */
class _SettingsCard extends StatefulWidget {
  @override
  State<_SettingsCard> createState() => _SettingsCardState();
}

class _SettingsCardState extends State<_SettingsCard> {
  bool notifications = true;
  bool darkMode = false;

  @override
  void initState() {
    super.initState();
    // Sincroniza el switch con el modo actual al abrir Perfil
    final current = AppTheme.modeNotifier.value;
    darkMode = current == ThemeMode.dark;
  }

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Column(
        children: [
          _Tile(
            leading: Icon(
              Icons.notifications_active_outlined,
              color: c.primary,
            ),
            title: 'Notificaciones',
            subtitle: 'Recordatorios de citas y novedades',
            trailing: Switch(
              value: notifications,
              onChanged: (v) => setState(() => notifications = v),
            ),
          ),
          const Divider(height: 0),
          _Tile(
            leading: Icon(Icons.dark_mode_outlined, color: c.primary),
            title: 'Modo oscuro',
            subtitle: 'Ajusta el tema visual',
            trailing: Switch(
              value: darkMode,
              onChanged: (v) {
                setState(() => darkMode = v);
                AppTheme.setMode(v ? ThemeMode.dark : ThemeMode.light);
              },
            ),
          ),
          const Divider(height: 0),
          _Tile(
            leading: Icon(Icons.privacy_tip_outlined, color: c.primary),
            title: 'Privacidad',
            subtitle: 'Políticas y permisos',
            onTap: () => _showPrivacyDialog(context),
            trailing: const Icon(Icons.chevron_right),
          ),
          const Divider(height: 0),
          _Tile(
            leading: Icon(Icons.help_outline, color: c.primary),
            title: 'Centro de ayuda',
            subtitle: 'Preguntas frecuentes',
            onTap: () => _showHelpDialog(context),
            trailing: const Icon(Icons.chevron_right),
          ),
        ],
      ),
    );
  }

  void _showPrivacyDialog(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Privacidad'),
          content: const Text(
            'Tus datos se usan únicamente para gestionar tus citas psicológicas. '
            'La información de perfil y citas se almacena de forma segura en Firebase.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cerrar'),
            ),
          ],
        );
      },
    );
  }

  void _showHelpDialog(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Centro de ayuda'),
          content: const Text(
            'Si tienes dudas sobre tus citas o el uso de la app:\n'
            '• Revisa primero tu perfil y tus citas.\n'
            '• Si el problema persiste, escribe a psicologia@universidad.edu indicando tu código de estudiante.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cerrar'),
            ),
          ],
        );
      },
    );
  }
}

/* ===========================
   Soporte y sesión
   =========================== */
class _SupportCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: c.outlineVariant.withOpacity(0.6)),
      ),
      child: Column(
        children: [
          ListTile(
            leading: CircleAvatar(
              backgroundColor: c.primary.withValues(alpha: 0.12),
              child: Icon(Icons.email_outlined, color: c.primary),
            ),
            title: const Text('Contáctanos'),
            subtitle: const Text('psicologia@universidad.edu • L–V 8:00–17:00'),
            onTap: () {},
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () async {
                await FirebaseAuth.instance.signOut();
              },
              icon: const Icon(Icons.logout),
              label: const Text('Cerrar sesión'),
            ),
          ),
        ],
      ),
    );
  }
}

/* ===========================
   Tile reutilizable
   =========================== */
class _Tile extends StatelessWidget {
  final Widget leading;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;

  const _Tile({
    required this.leading,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: leading,
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: subtitle == null ? null : Text(subtitle!),
      trailing: trailing,
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
    );
  }
}
