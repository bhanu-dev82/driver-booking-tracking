import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/formatting.dart';
import '../../../core/models/place.dart';
import '../../../core/widgets/app_map.dart';
import '../data/booking_repository.dart';
import '../state/booking_controller.dart';
import 'picker_field.dart';
import 'place_picker_screen.dart';

class BookingScreen extends ConsumerStatefulWidget {
  const BookingScreen({super.key});

  @override
  ConsumerState<BookingScreen> createState() => _BookingScreenState();
}

class _BookingScreenState extends ConsumerState<BookingScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  Place? _pickup;
  Place? _drop;
  DateTime? _pickupAt;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<Place?> _pickPlace(String title, Place? current, {Place? near}) {
    return Navigator.of(context).push<Place>(
      MaterialPageRoute(
        builder: (_) =>
            PlacePickerScreen(title: title, initial: current, near: near),
      ),
    );
  }

  Future<DateTime?> _pickDateTime() async {
    final now = DateTime.now();
    final start = _pickupAt ?? now.add(const Duration(minutes: 30));
    final date = await showDatePicker(
      context: context,
      initialDate: start,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: now.add(const Duration(days: 90)),
    );
    if (date == null || !mounted) return null;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(start),
    );
    if (time == null) return null;
    return DateTime(date.year, date.month, date.day, time.hour, time.minute);
  }

  void _submit() {
    FocusScope.of(context).unfocus();
    if (!_form.currentState!.validate()) return;
    ref
        .read(bookingControllerProvider.notifier)
        .submit(
          NewBooking(
            guestName: _name.text.trim(),
            guestPhone: _phone.text.trim(),
            pickup: _pickup!,
            drop: _drop!,
            pickupAt: _pickupAt!,
          ),
        );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(bookingControllerProvider, (_, next) {
      if (next.isLoading) return;
      if (next.error case final error?) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(messageFor(error))));
      } else if (next.value case final saved?) {
        context.pushReplacement('/book/confirmed', extra: saved);
      }
    });
    final sending = ref.watch(bookingControllerProvider).isLoading;

    return Scaffold(
      appBar: AppBar(title: const Text('Book a driver')),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            TextFormField(
              controller: _name,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              maxLength: 100,
              decoration: const InputDecoration(
                labelText: 'Your name',
                prefixIcon: Icon(Icons.person_outline),
                counterText: '',
              ),
              validator: (value) =>
                  value!.trim().isEmpty ? 'Enter your name.' : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _phone,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                labelText: 'Phone number',
                hintText: '98765 43210',
                prefixIcon: Icon(Icons.phone_outlined),
              ),
              validator: (value) =>
                  isValidPhone(value!) ? null : 'Enter a valid phone number.',
            ),
            const SizedBox(height: 16),
            PickerField<Place>(
              label: 'Pickup location',
              icon: const Icon(Icons.trip_origin, color: pickupColor),
              format: (place) => place.label,
              onPick: () => _pickPlace('Pickup location', _pickup),
              onChanged: (place) => _pickup = place,
              validator: (place) =>
                  place == null ? 'Choose a pickup location.' : null,
            ),
            const SizedBox(height: 16),
            PickerField<Place>(
              label: 'Drop location',
              icon: const Icon(Icons.location_on, color: dropColor),
              format: (place) => place.label,
              onPick: () => _pickPlace('Drop location', _drop, near: _pickup),
              onChanged: (place) => _drop = place,
              validator: (place) {
                if (place == null) return 'Choose a drop location.';
                return place.position == _pickup?.position
                    ? 'Pickup and drop must be different places.'
                    : null;
              },
            ),
            const SizedBox(height: 16),
            PickerField<DateTime>(
              label: 'Pickup date and time',
              icon: const Icon(Icons.schedule),
              format: formatDateTime,
              onPick: _pickDateTime,
              onChanged: (time) => _pickupAt = time,
              validator: (time) {
                if (time == null) return 'Choose a pickup date and time.';
                return time.isBefore(DateTime.now())
                    ? 'Pickup time must be in the future.'
                    : null;
              },
            ),
            const SizedBox(height: 28),
            FilledButton(
              onPressed: sending ? null : _submit,
              child: Text(sending ? 'Booking…' : 'Book driver'),
            ),
          ],
        ),
      ),
    );
  }
}
