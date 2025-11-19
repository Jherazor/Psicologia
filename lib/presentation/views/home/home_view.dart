// =============================
// lib/presentation/views/home/home_view.dart
// =============================
import 'package:flutter/material.dart';
import 'package:get/get.dart';

//  Firestore + Auth (para el stream de próximas citas)
import '../../../data/repositories.dart';
import '../../../data/models.dart';
import '../../../domain/repositories.dart';

// Navegación a vistas existentes
import '../appointments/appointment_form_view.dart';
import '../appointments/appointment_detail_view.dart';
import '../appointments/appointments_view.dart';
import '../../controllers/home_controller.dart';

class HomeView extends StatelessWidget {
  const HomeView({super.key});

  String _titleCase(String input) {
    final parts = input.split(RegExp(r'\s+'));
    return parts
        .where((p) => p.isNotEmpty)
        .map((p) =>
            p[0].toUpperCase() + (p.length > 1 ? p.substring(1).toLowerCase() : ''))
        .join(' ');
  }

  String _firstName(String input) {
    final parts = input.split(RegExp(r'\s+'));
    return parts.first;
  }

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme;
    final controller = Get.find<HomeController>();

    return LayoutBuilder(
      builder: (context, constraints) {
        final isCompact = constraints.maxWidth < 380;
        final quickCols = isCompact ? 2 : 3;

        return Obx(() {
          final greetingRaw = controller.greetingName.value;
          final greetingTitle = (greetingRaw != null && greetingRaw.trim().isNotEmpty)
              ? 'Hola, ${_titleCase(_firstName(greetingRaw.trim()))} 👋'
              : 'Bienvenido/a 👋';

          const heroSubtitle = 'Agenda, confirma y haz seguimiento a tus citas';

          final appts = controller.appointments
              .map(_HomeAppt.fromAppointment)
              .toList();

          return CustomScrollView(
            slivers: [
              SliverAppBar(
                pinned: true,
                expandedHeight: isCompact ? 200 : 230,
                backgroundColor: color.primary,
                elevation: 0,
                flexibleSpace: _HeroHeader(
                  title: greetingTitle,
                  subtitle: heroSubtitle,
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                sliver: SliverToBoxAdapter(
                  child: _GreetingCard(
                    controller: controller.searchCtrl,
                    onSubmitted: (_) {
                      final q = controller.searchCtrl.text.trim().toLowerCase();
                      if (q.isEmpty) return;
                      Navigator.of(
                        context,
                      ).push(
                        MaterialPageRoute(
                          builder: (_) => _LocalSearchPage(query: q),
                        ),
                      );
                    },
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                sliver: SliverToBoxAdapter(
                  child: _QuickActionsGrid(
                    columns: quickCols,
                    onNew: () async {
                      await Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const AppointmentFormView()),
                      );
                    },
                    onAvailability: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const _AvailabilityPreviewPage()),
                      );
                    },
                    onHistory: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const AppointmentsView()),
                      );
                    },
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 24, 16, 12),
                sliver: SliverToBoxAdapter(
                  child: _SectionHeader(
                    icon: Icons.event_available,
                    title: 'Próximas citas',
                    subtitle: 'Tu agenda cercana',
                    actionLabel: 'Ver todas',
                    onAction: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const AppointmentsView()),
                      );
                    },
                  ),
                ),
              ),

              // Contenido de próximas citas usando GetX
              SliverToBoxAdapter(
                child: Obx(() {
                  if (controller.loading.value) {
                    return const Padding(
                      padding: EdgeInsets.symmetric(vertical: 24),
                      child: Center(child: CircularProgressIndicator()),
                    );
                  }
                  if (controller.error.value != null) {
                    final c = Theme.of(context).colorScheme;
                    return Padding(
                      padding: const EdgeInsets.all(16),
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: c.error.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: c.error.withValues(alpha: 0.4),
                          ),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(Icons.error_outline, color: c.error),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Error cargando citas. Intenta de nuevo más tarde.',
                                style: TextStyle(
                                  color: c.error,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }

                  if (appts.isEmpty) {
                    return const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 16),
                      child: _EmptyAppointments(),
                    );
                  }
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: appts.length,
                      separatorBuilder: (context, index) => const SizedBox(height: 10),
                      itemBuilder: (context, i) => _AppointmentTile(
                        a: appts[i],
                        onOpen: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => AppointmentDetailView(appointmentId: appts[i].id),
                            ),
                          );
                        },
                      ),
                    ),
                  );
                }),
              ),

              const SliverToBoxAdapter(child: SizedBox(height: 20)),
            ],
          );
        });
      },
    );
  }
}

List<String> _availabilitySlotsForCampus(String campus) {
  final c = campus.toLowerCase();
  if (c.contains('norte')) {
    return const [
      'Lunes 8:00 - 12:00',
      'Miércoles 8:00 - 12:00',
      'Viernes 8:00 - 12:00',
    ];
  }
  if (c.contains('sur')) {
    return const [
      'Martes 14:00 - 18:00',
      'Jueves 14:00 - 18:00',
    ];
  }
  // Campus principal / otros
  return const [
    'Lunes 8:00 - 12:00',
    'Martes 14:00 - 18:00',
    'Jueves 8:00 - 12:00',
  ];
}


class _HeroHeader extends StatelessWidget {
  final String title;
  final String subtitle;
  const _HeroHeader({required this.title, required this.subtitle});
  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    return Stack(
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
            width: 180,
            height: 180,
            decoration: BoxDecoration(
              color: c.onPrimary.withValues(alpha: 0.05),
              shape: BoxShape.circle,
            ),
          ),
        ),
        Positioned(
          left: 16,
          bottom: 56,
          right: 16,
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        Positioned(
          left: 16,
          bottom: 30,
          right: 16,
          child: Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Colors.white.withOpacity(0.9),
            ),
          ),
        ),
        Align(
          alignment: Alignment.bottomLeft,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.psychology_alt, color: Colors.white, size: 20),
                const SizedBox(width: 8),
                Text(
                  'Citas Psicología',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/* ===========================
   Tarjeta: buscador compacta
   =========================== */
class _GreetingCard extends StatelessWidget {
  final TextEditingController controller;
  final ValueChanged<String>? onSubmitted;
  const _GreetingCard({
    required this.controller,
    this.onSubmitted,
  });

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    const title = 'Tu espacio de bienestar';
    const hint = 'Buscar terapeuta, campus o tema…';
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        color: c.surface,
        border: Border.all(color: c.outlineVariant.withValues(alpha: 0.6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: controller,
            onSubmitted: onSubmitted,
            style: const TextStyle(fontSize: 14),
            decoration: InputDecoration(
              hintText: hint,
              prefixIcon: const Icon(Icons.search),
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 10,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/* =======================================
   Acciones rápidas: grid responsivo (2/3)
   ======================================= */
class _QuickActionsGrid extends StatelessWidget {
  final int columns;
  final VoidCallback onNew;
  final VoidCallback onAvailability;
  final VoidCallback onHistory;

  const _QuickActionsGrid({
    required this.columns,
    required this.onNew,
    required this.onAvailability,
    required this.onHistory,
  });

  @override
  Widget build(BuildContext context) {
    final items = [
      (
        Icons.add_circle_outline,
        'Nueva cita',
        'Programa en minutos',
        onNew,
      ),
      (
        Icons.calendar_month,
        'Disponibilidad',
        'Horarios libres',
        onAvailability,
      ),
      (
        Icons.history,
        'Historial',
        'Últimas atenciones',
        onHistory,
      ),
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: items.length,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: columns,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 1.45,
      ),
      itemBuilder: (_, i) => _ActionTile(
        icon: items[i].$1,
        title: items[i].$2,
        subtitle: items[i].$3,
        onTap: items[i].$4,
      ),
    );
  }
}

class _ActionTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  const _ActionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });
  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          gradient: LinearGradient(colors: [c.surfaceContainerHighest, c.surface]),
          border: Border.all(color: c.outlineVariant.withValues(alpha: 0.5)),
        ),
        child: Row(
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: c.primary.withOpacity(0.12),
              child: Icon(icon, color: c.primary, size: 18),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).hintColor,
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

/* ===========================
   Encabezado de sección
   =========================== */
class _SectionHeader extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;
  const _SectionHeader({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.actionLabel,
    this.onAction,
  });
  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    return Row(
      children: [
        CircleAvatar(
          radius: 16,
          backgroundColor: c.primary.withValues(alpha: 0.12),
          child: Icon(icon, color: c.primary, size: 18),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(
                  context,
                ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
              ),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).hintColor,
                ),
              ),
            ],
          ),
        ),
        if (onAction != null && actionLabel != null) ...[
          const SizedBox(width: 8),
          TextButton(
            onPressed: onAction,
            child: Text(actionLabel!),
          ),
        ],
      ],
    );
  }
}

/* ===========================
   Cita (tile simple y funcional) - usa _HomeAppt
   =========================== */
class _AppointmentTile extends StatelessWidget {
  final _HomeAppt a;
  final VoidCallback onOpen;
  const _AppointmentTile({required this.a, required this.onOpen});
  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onOpen,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          color: c.surface,
          border: Border.all(color: c.outlineVariant.withValues(alpha: 0.5)),
        ),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: c.primary.withValues(alpha: 0.12),
              child: Icon(Icons.psychology_alt, color: c.primary),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _formatTherapistName(a.therapistName),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    a.campus,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${a.dateLabel} • ${a.startLabel}-${a.endLabel}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            _StatusPill(status: a.status),
          ],
        ),
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  final String status;
  const _StatusPill({required this.status});
  @override
  Widget build(BuildContext context) {
    final map = {
      'requested': (Icons.hourglass_bottom, Colors.orange),
      'confirmed': (Icons.check_circle, Colors.green),
      'completed': (Icons.verified, Colors.blue),
      'cancelled': (Icons.cancel, Colors.red),
    };
    final data = map[status] ?? (Icons.info, Colors.grey);
    final labelMap = {
      'requested': 'Solicitada',
      'confirmed': 'Confirmada',
      'completed': 'Completada',
      'cancelled': 'Cancelada',
    };
    final label = labelMap[status] ?? status;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: (data.$2).withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(30),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(data.$1, size: 14, color: data.$2),
          const SizedBox(width: 6),
          Text(label, style: const TextStyle(fontSize: 12)),
        ],
      ),
    );
  }
}

/* ===========================
   Banner vacío
   =========================== */
class _EmptyAppointments extends StatelessWidget {
  const _EmptyAppointments();
  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    const title = 'Aún no tienes citas próximas';
    const subtitle = 'Empieza creando tu primera cita';
    const button = 'Nueva cita';
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        color: c.surface,
        border: Border.all(
          color: Theme.of(context).dividerColor.withValues(alpha: 0.06),
        ),
      ),
      child: Column(
        children: [
          Icon(Icons.event_busy, size: 64, color: Theme.of(context).hintColor),
          const SizedBox(height: 10),
          Text(
            title,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 10),
          FilledButton.icon(
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const AppointmentFormView(),
                ),
              );
            },
            icon: const Icon(Icons.add),
            label: Text(button),
          ),
        ],
      ),
    );
  }
}

/* ===========================
   Vistas auxiliares dentro del mismo archivo (seguirán migrando)
   =========================== */

class _AvailabilityPreviewPage extends StatelessWidget {
  const _AvailabilityPreviewPage();

  @override
  Widget build(BuildContext context) {
    final repo = TherapistRepo();
    return Scaffold(
      appBar: AppBar(title: const Text('Disponibilidad')),
      body: StreamBuilder<List<Therapist>>(
        stream: repo.streamAll(),
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            final c = Theme.of(context).colorScheme;
            return Padding(
              padding: const EdgeInsets.all(16),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: c.error.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: c.error.withValues(alpha: 0.4)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.error_outline, color: c.error),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Error cargando terapeutas. Intenta de nuevo más tarde.',
                        style: TextStyle(color: c.error, fontSize: 13),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }
          final therapists = snap.data ?? const <Therapist>[];
          if (therapists.isEmpty) {
            return const Center(child: Text('Sin terapeutas registrados.'));
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: therapists.length,
            separatorBuilder: (context, index) => const SizedBox(height: 10),
            itemBuilder: (context, i) {
              final t = therapists[i];
              return ListTile(
                leading: const CircleAvatar(child: Icon(Icons.psychology)),
                title: Text(_formatTherapistName(t.name)),
                subtitle: Text('Campus: ${t.campus}'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => _TherapistAvailabilityPage(therapist: t),
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}

class _TherapistAvailabilityPage extends StatelessWidget {
  final Therapist therapist;

  const _TherapistAvailabilityPage({
    required this.therapist,
  });

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;

    final slots = therapist.availability.isNotEmpty
        ? therapist.availability
        : _availabilitySlotsForCampus(therapist.campus);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Disponibilidad del terapeuta'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: c.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: c.outlineVariant.withValues(alpha: 0.6)),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 26,
                  backgroundColor: c.primary.withValues(alpha: 0.12),
                  child: Icon(Icons.psychology_alt, color: c.primary),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _formatTherapistName(therapist.name),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Campus ${therapist.campus}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Horarios de atención habituales',
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final s in slots)
                Chip(
                  avatar: const Icon(Icons.schedule, size: 16),
                  label: Text(s),
                  backgroundColor: c.surfaceContainerHighest,
                ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            'La disponibilidad exacta puede variar según la semana. '
            'Al crear una nueva cita verás los horarios libres reales en el sistema.',
            style: Theme.of(context)
                .textTheme
                .bodySmall
                ?.copyWith(color: Theme.of(context).hintColor),
          ),
        ],
      ),
    );
  }
}

/// Página de búsqueda local contra el FakeDB
class _LocalSearchPage extends StatelessWidget {
  final String query;
  const _LocalSearchPage({required this.query});

  @override
  Widget build(BuildContext context) {
    final repo = Get.find<AppointmentRepository>();
    final q = query.toLowerCase();

    return Scaffold(
      appBar: AppBar(title: Text('Resultados para "$query"')),
      body: StreamBuilder<List<Appointment>>(
        stream: repo.streamByStatus('all'),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            final c = Theme.of(context).colorScheme;
            return Padding(
              padding: const EdgeInsets.all(16),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: c.error.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: c.error.withValues(alpha: 0.4)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.error_outline, color: c.error),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Error cargando resultados. Intenta de nuevo más tarde.',
                        style: TextStyle(color: c.error, fontSize: 13),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }

          final all = snapshot.data ?? const <Appointment>[];
          final filtered = all
              .where((a) {
                final name = (a.therapistName ?? '').toLowerCase();
                final campus = a.campus.toLowerCase();
                final status = a.status.name.toLowerCase();
                return name.contains(q) || campus.contains(q) || status.contains(q);
              })
              .map(_HomeAppt.fromAppointment)
              .toList();

          if (filtered.isEmpty) {
            return const Center(child: Text('Sin resultados'));
          }

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: filtered.length,
            separatorBuilder: (context, index) => const SizedBox(height: 8),
            itemBuilder: (context, i) {
              final a = filtered[i];
              return ListTile(
                leading: const Icon(Icons.event_note),
                title: Text('${_formatTherapistName(a.therapistName)} • ${a.dateLabel}'),
                subtitle: Text('${a.campus} • ${a.startLabel}-${a.endLabel}'),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) =>
                          AppointmentDetailView(appointmentId: a.id),
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}

String _formatTherapistName(String name) {
  final lower = name.toLowerCase();
  if (lower.startsWith('lic. ') || lower.startsWith('lic ')) {
    return 'Dr.${name.substring(4)}';
  }
  if (lower == 'lic.' || lower == 'lic') {
    return 'Dr.';
  }
  return name;
}

/* ===========================
   ViewModel simple para Home (a partir del dominio Appointment)
   =========================== */
class _HomeAppt {
  final String id;
  final String therapistName;
  final String campus;
  final String status;
  final DateTime startAt;
  final DateTime endAt;

  _HomeAppt({
    required this.id,
    required this.therapistName,
    required this.campus,
    required this.status,
    required this.startAt,
    required this.endAt,
  });

  String get dateLabel =>
      '${startAt.year.toString().padLeft(4, '0')}-${startAt.month.toString().padLeft(2, '0')}-${startAt.day.toString().padLeft(2, '0')}';
  String get startLabel =>
      '${startAt.hour.toString().padLeft(2, '0')}:${startAt.minute.toString().padLeft(2, '0')}';
  String get endLabel =>
      '${endAt.hour.toString().padLeft(2, '0')}:${endAt.minute.toString().padLeft(2, '0')}';

  factory _HomeAppt.fromAppointment(Appointment a) {
    return _HomeAppt(
      id: a.id,
      therapistName: a.therapistName ?? 'Terapeuta',
      campus: a.campus,
      status: a.status.name,
      startAt: a.startAt,
      endAt: a.endAt,
    );
  }
}
