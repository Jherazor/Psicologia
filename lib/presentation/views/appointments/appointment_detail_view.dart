// =============================
// lib/presentation/views/appointments/appointment_detail_view.dart
// =============================
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

// 🔁 Firestore repos & modelos
import '../../../data/repositories.dart';
import '../../../data/models.dart';

class AppointmentDetailView extends StatelessWidget {
  final String appointmentId;
  const AppointmentDetailView({super.key, required this.appointmentId});

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    final isGuest = FirebaseAuth.instance.currentUser?.isAnonymous ?? false;
    final repo = AppointmentRepo();
    final tRepo = TherapistRepo();

    return Scaffold(
      body: FutureBuilder<Appointment?>(
        future: repo.getById(appointmentId),
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            return Center(
              child: Padding(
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
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.error_outline, color: c.error),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Error cargando la cita. Intenta de nuevo más tarde.',
                          style: TextStyle(
                            color: c.error,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }
          final a = snap.data;
          if (a == null) {
            return const Center(child: Text('Cita no encontrada'));
          }

          final (statusIcon, statusColor) = _statusData(a.status);
          final dateLabel =
              '${a.startAt.year}-${a.startAt.month.toString().padLeft(2, '0')}-${a.startAt.day.toString().padLeft(2, '0')}';
          final startLabel = TimeOfDay.fromDateTime(a.startAt).format(context);
          final endLabel = TimeOfDay.fromDateTime(a.endAt).format(context);
          final durationMinutes = a.endAt.difference(a.startAt).inMinutes;

          return CustomScrollView(
            slivers: [
              SliverAppBar(
                pinned: true,
                expandedHeight: 180,
                backgroundColor: c.primary,
                elevation: 0,
                flexibleSpace: FlexibleSpaceBar(
                  titlePadding: const EdgeInsetsDirectional.only(
                    start: 16,
                    bottom: 12,
                  ),
                  title: const Text('Detalle de cita'),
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

              // Card principal con datos
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: c.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: c.outlineVariant.withOpacity(0.6),
                      ),
                    ),
                    child: Column(
                      children: [
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: CircleAvatar(
                            radius: 26,
                            backgroundColor: c.primary.withOpacity(0.12),
                            child: Icon(Icons.psychology_alt, color: c.primary),
                          ),
                          // Nombre del terapeuta desde Firestore
                          title: StreamBuilder<List<Therapist>>(
                            stream: tRepo.streamAll(),
                            builder: (context, s) {
                              final name = (s.data ?? const <Therapist>[])
                                  .firstWhere(
                                    (t) => t.id == a.therapistId,
                                    orElse: () => Therapist(
                                      id: a.therapistId,
                                      name: 'Terapeuta',
                                      campus: a.campus,
                                    ),
                                  )
                                  .name;
                              return Text(
                                name,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              );
                            },
                          ),
                          subtitle: Text('Campus ${a.campus}'),
                          trailing: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: statusColor.withOpacity(0.12),
                              borderRadius: BorderRadius.circular(30),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(statusIcon, size: 16, color: statusColor),
                                const SizedBox(width: 6),
                                Text(
                                  _statusLabel(a.status),
                                  style: const TextStyle(fontSize: 12),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        _InfoRow(
                          icon: Icons.event,
                          label: 'Fecha',
                          value: dateLabel,
                        ),
                        const SizedBox(height: 8),
                        _InfoRow(
                          icon: Icons.schedule,
                          label: 'Horario',
                          value: '$startLabel – $endLabel ($durationMinutes min)',
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              // Sección de acciones rápidas
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: _ActionButtons(
                    appointment: a,
                    isGuest: isGuest,
                  ),
                ),
              ),
              const SliverToBoxAdapter(child: SizedBox(height: 16)),

              // Sección notas (placeholder visual)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: c.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: c.outlineVariant.withOpacity(0.6),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            CircleAvatar(
                              radius: 16,
                              backgroundColor: c.primary.withOpacity(0.12),
                              child: Icon(
                                Icons.sticky_note_2,
                                color: c.primary,
                                size: 18,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'Notas',
                              style: Theme.of(context).textTheme.titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Aquí podrás ver notas posteriores a la sesión (solo terapeuta/admin).',
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: Theme.of(context).hintColor),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SliverToBoxAdapter(child: SizedBox(height: 24)),
            ],
          );
        },
      ),
    );
  }

  // Map estado → icono/color
  (IconData, Color) _statusData(ApptStatus s) {
    switch (s) {
      case ApptStatus.requested:
        return (Icons.hourglass_bottom, Colors.orange);
      case ApptStatus.confirmed:
        return (Icons.check_circle, Colors.green);
      case ApptStatus.completed:
        return (Icons.verified, Colors.blue);
      case ApptStatus.cancelled:
        return (Icons.cancel, Colors.red);
    }
  }

  String _statusLabel(ApptStatus s) {
    switch (s) {
      case ApptStatus.requested:
        return 'Solicitada';
      case ApptStatus.confirmed:
        return 'Confirmada';
      case ApptStatus.completed:
        return 'Completada';
      case ApptStatus.cancelled:
        return 'Cancelada';
    }
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });
  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    return Row(
      children: [
        CircleAvatar(
          radius: 16,
          backgroundColor: c.primary.withOpacity(0.12),
          child: Icon(icon, color: c.primary, size: 18),
        ),
        const SizedBox(width: 10),
        Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
        const SizedBox(width: 8),
        Expanded(child: Text(value, textAlign: TextAlign.right)),
      ],
    );
  }
}

class _ActionButtons extends StatelessWidget {
  final Appointment appointment;
  final bool isGuest;
  const _ActionButtons({required this.appointment, required this.isGuest});

  Future<void> _update(BuildContext context, ApptStatus status) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || user.isAnonymous) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Los invitados no pueden cambiar el estado de las citas. Inicia sesión con tu correo.'),
        ),
      );
      return;
    }
    await AppointmentRepo().updateStatus(appointment.id, status);
    // Si tu SDK es >= 3.7 puedes usar if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Cita ${status == ApptStatus.cancelled
              ? 'cancelada'
              : status == ApptStatus.confirmed
              ? 'confirmada'
              : 'actualizada'}',
        ),
      ),
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;

    final isCancelled = appointment.status == ApptStatus.cancelled;
    final isConfirmed = appointment.status == ApptStatus.confirmed;
    final isCompleted = appointment.status == ApptStatus.completed;

    return Row(
      children: [
        Expanded(
          child: OutlinedButton.icon(
            onPressed: isCancelled || isGuest
                ? null
                : () => _update(context, ApptStatus.cancelled),
            icon: const Icon(Icons.cancel_outlined),
            label: const Text('Cancelar'),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: FilledButton.icon(
            onPressed: (isConfirmed || isCompleted || isCancelled || isGuest)
                ? null
                : () => _update(context, ApptStatus.confirmed),
            icon: const Icon(Icons.check_circle_outline),
            label: const Text('Confirmar'),
            style: FilledButton.styleFrom(backgroundColor: c.primary),
          ),
        ),
      ],
    );
  }
}
