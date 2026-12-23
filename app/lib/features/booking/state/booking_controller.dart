import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../tracking/data/tracked_booking.dart';
import '../../tracking/data/tracking_repository.dart';
import '../data/booking_repository.dart';

/// Sends the booking form. Holds the saved booking once the backend has accepted it.
final bookingControllerProvider =
    AsyncNotifierProvider.autoDispose<BookingController, TrackedBooking?>(
      BookingController.new,
    );

class BookingController extends AsyncNotifier<TrackedBooking?> {
  @override
  TrackedBooking? build() => null;

  Future<void> submit(NewBooking booking) async {
    if (state.isLoading) return;
    state = const AsyncLoading();
    final result = await AsyncValue.guard<TrackedBooking?>(
      () => ref.read(bookingRepositoryProvider).create(booking),
    );
    if (!ref.mounted) return;
    if (result.value case final saved?) {
      ref.read(lastTrackingTokenProvider.notifier).save(saved.trackingToken);
    }
    state = result;
  }
}
