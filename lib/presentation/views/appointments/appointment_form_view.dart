// =============================
// lib/presentation/views/appointments/appointment_form_view.dart
// =============================
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

// 🔁 Firestore repos & modelos
import '../../../data/repositories.dart';
import '../../../data/models.dart';

class AppointmentFormView extends StatefulWidget {
  const AppointmentFormView({super.key});

  @override
  State<AppointmentFormView> createState() => _AppointmentFormViewState();
}

class _AppointmentFormViewState extends State<AppointmentFormView> {
  final _formKey = GlobalKey<FormState>();
  final _apptRepo = AppointmentRepo();
  final _tRepo = TherapistRepo();

  String? therapistId;
  Therapist? selectedTherapist;
  DateTime? date;
  TimeOfDay? start;
  TimeOfDay? end;

  bool _sending = false; // bloquea UI mientras guardamos

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    final isGuest = FirebaseAuth.instance.currentUser?.isAnonymous ?? false;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Nueva cita'),
        actions: const [SizedBox(width: 8)],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          children: [
            // Encabezado visual
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [c.primaryContainer, c.surface],
                ),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 22,
                    backgroundColor: c.primary.withOpacity(0.12),
                    child: Icon(Icons.psychology_alt, color: c.primary),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Reserva una sesión de orientación psicológica',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Tarjeta del formulario
            Card(
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: AbsorbPointer(
                  absorbing: _sending, // bloquea campos mientras enviamos
                  child: Form(
                    key: _formKey,
                    child: Column(
                      children: [
                        Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            'Datos del terapeuta',
                            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        // 🔁 Terapeutas desde Firestore
                        StreamBuilder<List<Therapist>>(
                          stream: _tRepo.streamAll(),
                          builder: (context, snap) {
                            final therapists = snap.data ?? const <Therapist>[];

                            return DropdownButtonFormField<String>(
                              value: therapistId,
                              decoration: const InputDecoration(
                                labelText: 'Terapeuta',
                                prefixIcon: Icon(Icons.person_search),
                              ),
                              items: [
                                for (final t in therapists)
                                  DropdownMenuItem(
                                    value: t.id,
                                    child: Text('${t.name} · ${t.campus}'),
                                  ),
                              ],
                              onChanged: (v) {
                                setState(() {
                                  therapistId = v;
                                  selectedTherapist = therapists.firstOrDefault(
                                    (t) => t.id == v,
                                  );
                                  start = null;
                                  end = null;
                                });
                              },
                              validator: (v) =>
                                  v == null ? 'Selecciona un terapeuta' : null,
                            );
                          },
                        ),

                        if (selectedTherapist != null) ...[
                          const SizedBox(height: 8),
                          Align(
                            alignment: Alignment.centerLeft,
                            child: Wrap(
                              spacing: 8,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Chip(
                                  avatar: const Icon(Icons.badge, size: 16),
                                  label: Text(selectedTherapist!.name),
                                  backgroundColor: c.secondaryContainer,
                                ),
                                Chip(
                                  avatar: const Icon(
                                    Icons.location_on,
                                    size: 16,
                                  ),
                                  label: Text(
                                    'Campus ${selectedTherapist!.campus}',
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 8),
                          Align(
                            alignment: Alignment.centerLeft,
                            child: Text(
                              'Disponibilidad habitual',
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Wrap(
                            spacing: 8,
                            runSpacing: 4,
                            children: [
                              for (final s
                                  in _availabilitySlotsFor(selectedTherapist!))
                                Chip(
                                  avatar:
                                      const Icon(Icons.schedule, size: 16),
                                  label: Text(s),
                                  backgroundColor:
                                      c.surfaceContainerHighest,
                                ),
                            ],
                          ),
                        ],
                        const SizedBox(height: 20),

                        Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            'Fecha y horario de la cita',
                            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                          ),
                        ),
                        const SizedBox(height: 8),

                        // Fecha
                        TextFormField(
                          readOnly: true,
                          decoration: const InputDecoration(
                            labelText: 'Fecha',
                            prefixIcon: Icon(Icons.event),
                            hintText: 'Selecciona una fecha',
                          ),
                          controller: TextEditingController(
                            text: date == null ? '' : _fmtDate(date!),
                          ),
                          onTap: () async {
                            final now = DateTime.now();
                            final picked = await showDatePicker(
                              context: context,
                              firstDate: DateTime(now.year, now.month, now.day),
                              lastDate: now.add(const Duration(days: 90)),
                              initialDate: date ?? now,
                            );
                            if (picked != null) {
                              setState(() {
                                date = picked;
                                start = null;
                                end = null;
                              });
                            }
                          },
                          validator: (_) =>
                              date == null ? 'Selecciona una fecha' : null,
                        ),
                        const SizedBox(height: 12),

                        // Horario
                        Row(
                          children: [
                            Expanded(
                              child: _TimeField(
                                label: 'Inicio',
                                icon: Icons.schedule,
                                value: start,
                                allowedTimes: _availableStartTimesForSelected(),
                                onPick: (v) {
                                  setState(() {
                                    start = v;
                                    if (end == null) {
                                      final dt = DateTime(
                                        0,
                                        1,
                                        1,
                                        v.hour,
                                        v.minute,
                                      ).add(const Duration(minutes: 40));
                                      end = TimeOfDay(
                                        hour: dt.hour,
                                        minute: dt.minute,
                                      );
                                    }
                                  });
                                },
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: TextFormField(
                                readOnly: true,
                                decoration: const InputDecoration(
                                  labelText: 'Fin',
                                  prefixIcon: Icon(Icons.timer),
                                ),
                                controller: TextEditingController(
                                  text: end == null ? '' : end!.format(context),
                                ),
                                validator: (_) =>
                                    end == null ? 'Selecciona hora de inicio' : null,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            'Duración sugerida: ${_durationLabel(start, end)}',
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                  color: Theme.of(context).hintColor,
                                  fontWeight: FontWeight.w500,
                                ),
                          ),
                        ),
                        const SizedBox(height: 20),

                        // Botón
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton.icon(
                            icon: _sending
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(Icons.check),
                            label: Text(
                              _sending ? 'Enviando…' : 'Solicitar cita',
                            ),
                            onPressed: _sending || !_canSubmit() || isGuest
                                ? null
                                : _submit,
                          ),
                        ),
                        if (isGuest) ...[
                          const SizedBox(height: 8),
                          Text(
                            'Has iniciado sesión como invitado. Inicia sesión con tu correo para solicitar citas.',
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                  color: Theme.of(context).hintColor,
                                ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 16),

            // Resumen visual
            _SummaryCard(
              therapist: selectedTherapist?.name,
              campus: selectedTherapist?.campus,
              date: date == null ? null : _fmtDate(date!),
              time: (start != null && end != null)
                  ? '${start!.format(context)} – ${end!.format(context)}'
                  : null,
            ),
          ],
        ),
      ),
    );
  }

  bool _canSubmit() {
    if (therapistId == null || date == null || start == null || end == null) {
      return false;
    }
    final s = DateTime(0, 1, 1, start!.hour, start!.minute);
    final e = DateTime(0, 1, 1, end!.hour, end!.minute);
    return e.isAfter(s);
  }

  List<String> _availabilitySlotsFor(Therapist t) {
    if (t.availability.isNotEmpty) {
      return t.availability;
    }
    // Fallback a horarios de referencia por campus (solo informativos)
    final campus = t.campus.toLowerCase();
    if (campus.contains('norte')) {
      return const [
        'Lunes 8:00 - 12:00',
        'Miércoles 8:00 - 12:00',
        'Viernes 8:00 - 12:00',
      ];
    }
    if (campus.contains('sur')) {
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

  List<TimeOfDay> _availableStartTimesForSelected() {
    final t = selectedTherapist;
    final d = date;
    if (t == null || d == null) return const [];
    return _availableStartTimesFor(t, d);
  }

  List<TimeOfDay> _availableStartTimesFor(Therapist t, DateTime day) {
    final slots = _availabilitySlotsFor(t);
    if (slots.isEmpty) return const [];
    final weekdayKey = _weekdayKey(day.weekday);
    final result = <TimeOfDay>[];
    for (final s in slots) {
      final lower = s.toLowerCase();
      if (!_slotMatchesWeekday(lower, weekdayKey)) continue;
      final matches = RegExp(r'(\d{1,2}):(\d{2})').allMatches(s).toList();
      if (matches.length < 2) continue;
      final startMatch = matches[0];
      final endMatch = matches[1];
      final sh = int.parse(startMatch.group(1)!);
      final sm = int.parse(startMatch.group(2)!);
      final eh = int.parse(endMatch.group(1)!);
      final em = int.parse(endMatch.group(2)!);
      var current = DateTime(day.year, day.month, day.day, sh, sm);
      final endDt = DateTime(day.year, day.month, day.day, eh, em);
      while (current.add(const Duration(minutes: 40)).isBefore(endDt) ||
          current.add(const Duration(minutes: 40)).isAtSameMomentAs(endDt)) {
        result.add(TimeOfDay(hour: current.hour, minute: current.minute));
        current = current.add(const Duration(minutes: 40));
      }
    }
    result.sort(
      (a, b) => (a.hour * 60 + a.minute).compareTo(b.hour * 60 + b.minute),
    );
    return result;
  }

  String _weekdayKey(int weekday) {
    switch (weekday) {
      case DateTime.monday:
        return 'lunes';
      case DateTime.tuesday:
        return 'martes';
      case DateTime.wednesday:
        return 'miércoles';
      case DateTime.thursday:
        return 'jueves';
      case DateTime.friday:
        return 'viernes';
      case DateTime.saturday:
        return 'sábado';
      case DateTime.sunday:
        return 'domingo';
      default:
        return '';
    }
  }

  bool _slotMatchesWeekday(String slotLower, String weekdayKey) {
    if (weekdayKey.isEmpty) return false;
    if (slotLower.contains(weekdayKey)) return true;
    if (weekdayKey == 'miércoles' && slotLower.contains('miercoles')) return true;
    if (weekdayKey == 'sábado' && slotLower.contains('sabado')) return true;
    return false;
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    // Validación de rango horario
    final s = DateTime(0, 1, 1, start!.hour, start!.minute);
    final e = DateTime(0, 1, 1, end!.hour, end!.minute);
    if (!e.isAfter(s)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('La hora de fin debe ser mayor que la de inicio'),
        ),
      );
      return;
    }

    setState(() => _sending = true);

    try {
      final startAt = DateTime(
        date!.year,
        date!.month,
        date!.day,
        start!.hour,
        start!.minute,
      );
      final endAt = DateTime(
        date!.year,
        date!.month,
        date!.day,
        end!.hour,
        end!.minute,
      );

      // Log mínimo
      // ignore: avoid_print
      print(
        '[form] create: therapistId=$therapistId campus=${selectedTherapist?.campus} '
        'startAt=$startAt endAt=$endAt',
      );

      await _apptRepo.create(
        therapistId: therapistId!,
        campus: selectedTherapist?.campus ?? '',
        startAt: startAt,
        endAt: endAt,
      );

      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Cita solicitada')));
      Navigator.of(context).pop();
    } on Exception catch (e) {
      // ignore: avoid_print
      print('[form] error: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('No se pudo crear la cita: $e')));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }
}

class _TimeField extends StatelessWidget {
  final String label;
  final IconData icon;
  final TimeOfDay? value;
  final List<TimeOfDay>? allowedTimes;
  final ValueChanged<TimeOfDay> onPick;

  const _TimeField({
    required this.label,
    required this.icon,
    required this.value,
    this.allowedTimes,
    required this.onPick,
  });

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      readOnly: true,
      decoration: InputDecoration(
        labelText: label,
        hintText: 'Selecciona hora',
        prefixIcon: Icon(icon),
        suffixIcon: const Icon(Icons.expand_more),
      ),
      controller: TextEditingController(
        text: value == null ? '' : value!.format(context),
      ),
      onTap: () async {
        final slots = allowedTimes;
        if (slots != null) {
          if (slots.isEmpty) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text(
                  'No hay horarios disponibles para este día con este terapeuta.',
                ),
              ),
            );
            return;
          }
          final picked = await showModalBottomSheet<TimeOfDay>(
            context: context,
            builder: (ctx) {
              final theme = Theme.of(ctx);
              return SafeArea(
                child: Padding
                (
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Selecciona un horario',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final t in slots)
                            ChoiceChip(
                              label: Text(t.format(ctx)),
                              selected: false,
                              onSelected: (_) => Navigator.of(ctx).pop(t),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          );
          if (picked != null) onPick(picked);
          return;
        }
        final now = TimeOfDay.now();
        final picked = await showTimePicker(
          context: context,
          initialTime: value ?? now,
        );
        if (picked != null) onPick(picked);
      },
      validator: (_) => value == null ? 'Selecciona hora' : null,
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final String? therapist;
  final String? campus;
  final String? date;
  final String? time;

  const _SummaryCard({this.therapist, this.campus, this.date, this.time});

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: c.surface,
        border: Border.all(color: c.outlineVariant.withOpacity(0.5)),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 22,
            backgroundColor: c.primary.withOpacity(0.12),
            child: Icon(Icons.event_available, color: c.primary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  therapist ?? 'Terapeuta no seleccionado',
                  style: Theme.of(
                    context,
                  ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 2),
                Text(
                  [
                    if (campus != null) 'Campus $campus',
                    if (date != null) date!,
                    if (time != null) time!,
                  ].join(' • '),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// Utils
String _fmtDate(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

String _durationLabel(TimeOfDay? s, TimeOfDay? e) {
  if (s == null || e == null) return '—';
  final startMin = s.hour * 60 + s.minute;
  final endMin = e.hour * 60 + e.minute;
  final diff = (endMin - startMin).clamp(0, 24 * 60);
  if (diff <= 0) return '—';
  final h = diff ~/ 60;
  final m = diff % 60;
  if (h == 0) return '$m min';
  if (m == 0) return '$h h';
  return '$h h $m min';
}

// ---- pequeño helper para List.firstOrDefault() ----
extension _FirstOrDefault<E> on Iterable<E> {
  E? firstOrDefault([bool Function(E)? test]) {
    if (test == null) {
      final it = iterator;
      return it.moveNext() ? it.current : null;
    }
    for (final e in this) {
      if (test(e)) return e;
    }
    return null;
  }
}
