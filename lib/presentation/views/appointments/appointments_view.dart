// =============================
// lib/presentation/views/appointments/appointments_view.dart
// =============================
import 'package:flutter/material.dart';
import 'package:get/get.dart';

// Modelos de dominio (re-exportados desde data/models.dart)
import '../../../data/models.dart';
import '../../controllers/appointments_controller.dart';

import 'appointment_form_view.dart';
import 'appointment_detail_view.dart';

class AppointmentsView extends StatelessWidget {
  const AppointmentsView({super.key});

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    final controller = Get.find<AppointmentsController>();

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          await Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const AppointmentFormView()),
          );
        },
        icon: const Icon(Icons.add),
        label: const Text('Nueva cita'),
      ),
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            pinned: true,
            expandedHeight: 160,
            elevation: 0,
            backgroundColor: c.primary,
            flexibleSpace: FlexibleSpaceBar(
              titlePadding: const EdgeInsetsDirectional.only(start: 16, bottom: 12),
              title: const Text('Mis Citas'),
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
                        color: c.onPrimary.withValues(alpha: 0.06),
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Filtros como chips
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Obx(
                () => _FilterChips(
                  selected: controller.filter.value,
                  onChanged: controller.setFilter,
                ),
              ),
            ),
          ),

          // Contenido (GetX + repos hexagonales)
          SliverToBoxAdapter(
            child: Obx(() {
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
                        const Expanded(
                          child: Text(
                            'Error cargando tus citas. Intenta de nuevo más tarde.',
                            style: TextStyle(
                              color: Colors.red,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }

              if (controller.loading.value) {
                return const Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(child: CircularProgressIndicator()),
                );
              }

              final items = controller.appointments;
              if (items.isEmpty) {
                return const Padding(
                  padding: EdgeInsets.all(16),
                  child: _EmptyState(),
                );
              }

              final byId = controller.therapistsById;

              return Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: items.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, i) {
                    final a = items[i];
                    final t = byId[a.therapistId];
                    final therapistName = t?.name;
                    return _AppointmentCard(
                      a: a,
                      therapistName: therapistName,
                      onTap: () => Navigator.of(context)
                          .push(
                            MaterialPageRoute(
                              builder: (_) => AppointmentDetailView(appointmentId: a.id),
                            ),
                          )
                          .then((_) {}),
                      onDelete: () async {
                        final confirmed = await showDialog<bool>(
                              context: context,
                              builder: (ctx) => AlertDialog(
                                title: const Text('Eliminar cita'),
                                content: const Text(
                                  '¿Seguro que deseas eliminar esta cita? Esta acción no se puede deshacer.',
                                ),
                                actions: [
                                  TextButton(
                                    onPressed: () => Navigator.of(ctx).pop(false),
                                    child: const Text('Cancelar'),
                                  ),
                                  TextButton(
                                    onPressed: () => Navigator.of(ctx).pop(true),
                                    child: const Text('Eliminar'),
                                  ),
                                ],
                              ),
                            ) ??
                            false;
                        if (!confirmed) return;
                        await controller.deleteAppointment(a.id);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Cita eliminada correctamente.')),
                        );
                      },
                    );
                  },
                ),
              );
            }),
          ),
        ],
      ),
    );
  }
}

/* ===========================
   Chips de filtro (All/Status)
   =========================== */
class _FilterChips extends StatelessWidget {
  final String selected;
  final ValueChanged<String> onChanged;
  const _FilterChips({required this.selected, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final entries = const [
      ('all', 'Todas', Icons.layers),
      ('future', 'Próximas', Icons.schedule),
      ('past', 'Pasadas', Icons.history),
      ('requested', 'Solicitadas', Icons.hourglass_bottom),
      ('confirmed', 'Confirmadas', Icons.check_circle),
      ('completed', 'Completadas', Icons.verified),
      ('cancelled', 'Canceladas', Icons.cancel),
    ];
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final e in entries)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                avatar: Icon(e.$3, size: 16),
                label: Text(e.$2),
                selected: selected == e.$1,
                onSelected: (_) => onChanged(e.$1),
              ),
            ),
        ],
      ),
    );
  }
}

/* ===========================
   Tarjeta de cita SIN overflow + nombre eficiente
   =========================== */
class _AppointmentCard extends StatelessWidget {
  final Appointment a;
  final String? therapistName; // obtenido del mapa de terapeutas (o null)
  final VoidCallback onTap;
  final VoidCallback? onDelete;
  const _AppointmentCard({
    required this.a,
    required this.therapistName,
    required this.onTap,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    final (icon, color) = _statusData(a.status.name);

    final dateLabel =
        '${a.startAt.year}-${a.startAt.month.toString().padLeft(2, '0')}-${a.startAt.day.toString().padLeft(2, '0')}';
    final startLabel = TimeOfDay.fromDateTime(a.startAt).format(context);
    final endLabel = TimeOfDay.fromDateTime(a.endAt).format(context);
    final durationMinutes = a.endAt.difference(a.startAt).inMinutes;

    // Si no tenemos nombre del mapa, intenta usar el campo denormalizado si existe
    final rawName = therapistName ?? (a as dynamic).therapistName ?? 'Terapeuta';
    final displayName = _formatTherapistName(rawName);

    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          color: c.surface,
          border: Border.all(color: c.outlineVariant.withValues(alpha: 0.5)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              radius: 24,
              backgroundColor: c.primary.withValues(alpha: 0.12),
              child: Icon(Icons.psychology_alt, color: c.primary),
            ),
            const SizedBox(width: 12),

            // Contenido flexible
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    displayName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 4),
                  _IconText(icon: Icons.place, text: a.campus),
                  const SizedBox(height: 2),
                  Wrap(
                    spacing: 12,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      _IconText(icon: Icons.event, text: dateLabel),
                      _IconText(
                        icon: Icons.schedule,
                        text: '$startLabel - $endLabel',
                      ),
                      _IconText(
                        icon: Icons.timelapse,
                        text: '$durationMinutes min',
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(width: 8),

            // Columna derecha: pill comprimible + acciones
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(30),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(icon, size: 14, color: color),
                        const SizedBox(width: 6),
                        Text(
                          _statusLabel(a.status.name),
                          style: const TextStyle(fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (onDelete != null)
                      IconButton(
                        icon: const Icon(Icons.delete_outline, size: 20),
                        tooltip: 'Eliminar cita',
                        onPressed: onDelete,
                      ),
                    const Icon(Icons.chevron_right),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// Map de estado -> (icono, color)
  (IconData, Color) _statusData(String s) {
    final map = {
      'requested': (Icons.hourglass_bottom, Colors.orange),
      'confirmed': (Icons.check_circle, Colors.green),
      'completed': (Icons.verified, Colors.blue),
      'cancelled': (Icons.cancel, Colors.red),
    };
    return map[s] ?? (Icons.info_outline, Colors.grey);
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

  String _statusLabel(String s) {
    final map = {
      'requested': 'Solicitada',
      'confirmed': 'Confirmada',
      'completed': 'Completada',
      'cancelled': 'Cancelada',
    };
    return map[s] ?? 'Desconocido';
  }
}

/* ===========================
   Helper: icono + texto compacto
   =========================== */
class _IconText extends StatelessWidget {
  final IconData icon;
  final String text;
  const _IconText({required this.icon, required this.text});
  @override
  Widget build(BuildContext context) {
    // Constrain para evitar overflow en pantallas pequeñas
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16),
        const SizedBox(width: 4),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 180),
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
      ],
    );
  }
}

/* ===========================
   Empty state
   =========================== */
class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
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
          const Text('No hay citas en este filtro', style: TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          Text(
            'Crea una nueva cita o cambia el filtro para ver otras.',
            style: Theme.of(context).textTheme.bodySmall,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const AppointmentFormView()),
              );
            },
            icon: const Icon(Icons.add),
            label: const Text('Nueva cita'),
          ),
        ],
      ),
    );
  }
}
