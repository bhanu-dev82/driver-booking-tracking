import 'dart:async';

import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/location/location_service.dart';
import '../../../core/models/place.dart';
import '../../../core/widgets/app_map.dart';
import '../data/place_search_repository.dart';

/// Only where the map opens when nothing better is known.
const _fallbackCenter = LatLng(18.5204, 73.8567);

/// The pin stays in the middle and the guest moves the map under it, or searches.
/// Closes with the chosen [Place].
class PlacePickerScreen extends ConsumerStatefulWidget {
  const PlacePickerScreen({
    required this.title,
    this.initial,
    this.near,
    super.key,
  });

  final String title;
  final Place? initial;

  /// Opens the map here when there is no [initial] place.
  final Place? near;

  @override
  ConsumerState<PlacePickerScreen> createState() => _PlacePickerScreenState();
}

class _PlacePickerScreenState extends ConsumerState<PlacePickerScreen> {
  final _map = MapController();
  final _query = TextEditingController();
  Timer? _lookupTimer;

  /// Null while the map is moving and the address is not known yet.
  late Place? _place = widget.initial;
  late LatLng _center =
      (widget.initial ?? widget.near)?.position ?? _fallbackCenter;
  List<Place>? _results;
  bool _busy = false;

  /// Goes up whenever the guest does something, to spot a GPS answer that came too late.
  int _actions = 0;

  @override
  void initState() {
    super.initState();
    if (widget.initial == null && widget.near == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _goToMyLocation());
    } else if (widget.initial == null) {
      _lookUpSoon();
    }
  }

  @override
  void dispose() {
    _lookupTimer?.cancel();
    _query.dispose();
    _map.dispose();
    super.dispose();
  }

  void _onMapMoved(MapCamera camera, bool hasGesture) {
    if (!hasGesture) return;
    _actions++;
    setState(() {
      _center = camera.center;
      _place = null;
      _results = null;
    });
    _lookUpSoon();
  }

  /// Waits until the map has been still for a second, which also respects the
  /// address service's limit of one request a second.
  void _lookUpSoon() {
    _lookupTimer?.cancel();
    _lookupTimer = Timer(const Duration(seconds: 1), _lookUp);
  }

  Future<Place?> _lookUp() async {
    final center = _center;
    final place = await ref
        .read(placeSearchRepositoryProvider)
        .describe(center);
    // The map may have moved again while the address was loading.
    if (!mounted || center != _center) return null;
    setState(() => _place = place);
    return place;
  }

  void _moveTo(LatLng position, {Place? place}) {
    _lookupTimer?.cancel();
    _map.move(position, 16);
    setState(() {
      _center = position;
      _place = place;
      _results = null;
    });
    if (place == null) _lookUpSoon();
  }

  Future<void> _search() async {
    final query = _query.text.trim();
    if (query.isEmpty) return;
    _actions++;
    FocusScope.of(context).unfocus();
    setState(() => _busy = true);
    try {
      final results = await ref
          .read(placeSearchRepositoryProvider)
          .search(query);
      if (mounted) setState(() => _results = results);
    } on ApiException catch (error) {
      if (mounted) _show(error.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _goToMyLocation() async {
    final location = ref.read(locationServiceProvider);
    final action = ++_actions;
    setState(() => _busy = true);
    try {
      final access = await location.requestAccess();
      if (access != LocationAccess.granted) {
        if (mounted) _show('Location is off. Search or move the map instead.');
        return;
      }
      final position = await location.currentPosition();
      // Finding the position can take seconds. Never replace a newer choice with it.
      if (mounted && action == _actions) _moveTo(position);
    } on Exception {
      if (mounted && action == _actions) {
        _show('Your location could not be found.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _confirm() async {
    _lookupTimer?.cancel();
    setState(() => _busy = true);
    final place = _place ?? await _lookUp();
    if (!mounted) return;
    setState(() => _busy = false);
    if (place != null) Navigator.of(context).pop(place);
  }

  void _show(String message) =>
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: TextField(
              controller: _query,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'Search for an address',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: IconButton(
                  tooltip: 'Search',
                  icon: const Icon(Icons.arrow_forward),
                  onPressed: _search,
                ),
              ),
              onSubmitted: (_) => _search(),
            ),
          ),
          if (_busy) const LinearProgressIndicator(),
          Expanded(
            child: Stack(
              children: [
                AppMap(
                  controller: _map,
                  options: MapOptions(
                    initialCenter: _center,
                    initialZoom: 15,
                    interactionOptions: const InteractionOptions(
                      flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
                    ),
                    onPositionChanged: _onMapMoved,
                  ),
                ),
                // Lifted by half its height so that the tip marks the center.
                const IgnorePointer(
                  child: Center(
                    child: Padding(
                      padding: EdgeInsets.only(bottom: 48),
                      child: Icon(
                        Icons.location_on,
                        size: 48,
                        color: dropColor,
                      ),
                    ),
                  ),
                ),
                Positioned(
                  right: 16,
                  bottom: 16,
                  child: FloatingActionButton.small(
                    tooltip: 'My location',
                    onPressed: _goToMyLocation,
                    child: const Icon(Icons.my_location),
                  ),
                ),
                if (_results case final results?) _resultList(results),
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    _place?.label ?? 'Finding the address…',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: _busy ? null : _confirm,
                    child: const Text('Use this location'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _resultList(List<Place> results) {
    return Material(
      child: results.isEmpty
          ? const ListTile(title: Text('No address found.'))
          : ListView.separated(
              shrinkWrap: true,
              itemCount: results.length,
              separatorBuilder: (_, _) => const Divider(height: 1),
              itemBuilder: (_, index) => ListTile(
                leading: const Icon(Icons.place_outlined),
                title: Text(
                  results[index].label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                onTap: () =>
                    _moveTo(results[index].position, place: results[index]),
              ),
            ),
    );
  }
}
