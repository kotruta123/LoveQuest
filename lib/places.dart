import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';
import 'languages.dart';
import 'spaces.dart';
import 'ui.dart';
import 'store.dart';
import 'atlas.dart';
import 'dart:math' show Random;

const placeTypes = ['Date idea', 'Memory', 'Explore'];
const pinIcons = [Icons.favorite, Icons.camera_alt, Icons.explore];
const pinColors = [rose, chill, Color(0xff087565)];

class DiaryMap extends StatefulWidget {
  const DiaryMap(this.q, {super.key});
  final Quest q;
  @override
  State<DiaryMap> createState() => _DiaryMapState();
}

class _DiaryMapState extends State<DiaryMap> {
  @override
  Widget build(BuildContext context) {
    final q = widget.q;
    final pins = List<Map>.from(q.data['mapPins'] ?? []);
    void save(List<Map> next) {
      q.data['mapPins'] = next;
      q.save();
      setState(() {});
    }

    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Our map'))),
      body: SafeArea(
        child: page([
          Text(
            context.tr(
              'This map is saved in the shared diary on this device. Both players can see it.',
            ),
            style: font(16, null, FontWeight.w600),
          ),
          fade,
          Places(
            pins: pins,
            add: (pin) async {
              save([...pins, pin]);
              return true;
            },
            remove: (pin) => save([...pins]..remove(pin)),
          ),
        ], width: 750),
      ),
    );
  }
}

class Places extends StatefulWidget {
  final List<Map> pins;
  final List<Map> people;
  final Future<bool> Function(Map) add;
  final void Function(Map) remove;
  final bool online;
  const Places({
    super.key,
    required this.pins,
    required this.add,
    required this.remove,
    this.online = false,
    this.people = const [],
  });
  @override
  State<Places> createState() => _PlacesState();
}

class _PlacesState extends State<Places> {
  final controller = MapController();
  final name = TextEditingController();
  final query = TextEditingController();
  String search = '';
  bool loaded = false, busy = false;
  Future<Widget>? tiles;
  @override
  void initState() {
    super.initState();
    Atlas.data.then((_) {
      if (mounted) setState(() {});
    });
  }

  int category = 0;
  LatLng? selected;
  @override
  void dispose() {
    controller.dispose();
    name.dispose();
    query.dispose();
    super.dispose();
  }

  LatLng point(Map p) =>
      LatLng((p['lat'] as num).toDouble(), (p['lng'] as num).toDouble());
  void locate(Map p) {
    controller.move(point(p), loaded ? 14 : 6);
  }

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    final markers = [...widget.pins, ...widget.people];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(tr('Choose a city or tap the map to add a pin.'), style: font(16)),
        fade,
        TextField(
          controller: query,
          onChanged: (v) => setState(() => search = v.trim().toLowerCase()),
          decoration: InputDecoration(
            labelText: tr('Search for a city'),
            prefixIcon: const Icon(Icons.search),
            suffixIcon: search.isEmpty
                ? null
                : IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => setState(() {
                      query.clear();
                      search = '';
                    }),
                  ),
          ),
        ),
        if (search.isNotEmpty)
          FutureBuilder<Atlas>(
            future: Atlas.data,
            builder: (c, snap) {
              if (!snap.hasData) return const LinearProgressIndicator();
              final rows = snap.data!.cities
                  .where(
                    (c) => (c.last as String)
                        .split('|')
                        .any((name) => name.startsWith(search)),
                  )
                  .take(5);
              return Column(
                children: [
                  if (rows.isEmpty) Text(tr('No matches')),
                  for (final city in rows)
                    ListTile(
                      leading: const Icon(Icons.location_city),
                      title: Text('${city[0]} · ${city[1]}'),
                      onTap: () {
                        final p = Atlas.point(city);
                        FocusScope.of(context).unfocus();
                        controller.move(p, loaded ? 13 : 6);
                        setState(() {
                          query.clear();
                          search = '';
                          selected = p;
                          name.text = city[0];
                        });
                      },
                    ),
                ],
              );
            },
          ),
        fade,
        ClipRRect(
          borderRadius: BorderRadius.circular(22),
          child: SizedBox(
            height: 315,
            child: FlutterMap(
              mapController: controller,
              options: MapOptions(
                initialCenter: markers.isNotEmpty
                    ? point(markers.last)
                    : const LatLng(35, 10),
                initialZoom: markers.isNotEmpty ? 6 : 2,
                minZoom: 1,
                maxZoom: loaded ? 18 : 7,
                onTap: (_, p) => setState(() => selected = p),
                interactionOptions: const InteractionOptions(
                  flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
                ),
              ),
              children: [
                FutureBuilder<Atlas>(
                  future: Atlas.data,
                  builder: (_, snap) => snap.hasData
                      ? WorldLayer(snap.data!)
                      : const Center(child: CircularProgressIndicator()),
                ),
                if (loaded)
                  FutureBuilder<Widget>(
                    future: tiles,
                    builder: (_, snap) {
                      if (snap.hasError) {
                        return Center(
                          child: FilledButton(
                            onPressed: () =>
                                setState(() => tiles = streetLayer()),
                            child: Text(tr('Try loading the map again')),
                          ),
                        );
                      }
                      return snap.data ??
                          const Center(child: CircularProgressIndicator());
                    },
                  ),
                MarkerLayer(
                  markers: [
                    for (final p in markers)
                      Marker(
                        point: point(p),
                        width: 46,
                        height: 46,
                        child: Tooltip(
                          message: p['title'],
                          child: CircleAvatar(
                            backgroundColor: Colors.white,
                            child: Icon(
                              p['person'] == true
                                  ? Icons.my_location_rounded
                                  : pinIcons[p['tag']],
                              color: pinColors[p['tag']],
                              size: 29,
                            ),
                          ),
                        ),
                      ),
                    if (selected != null)
                      Marker(
                        point: selected!,
                        height: 46,
                        width: 46,
                        alignment: Alignment.topCenter,
                        child: const Icon(
                          Icons.location_pin,
                          size: 45,
                          color: rose,
                        ),
                      ),
                  ],
                ),
                Align(
                  alignment: Alignment.topRight,
                  child: Container(
                    color: Colors.white,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (final step in [1, -1])
                          IconButton(
                            onPressed: () => controller.move(
                              controller.camera.center,
                              controller.camera.zoom + step,
                            ),
                            icon: Icon(
                              step == 1 ? Icons.add : Icons.remove,
                              color: ink,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                Align(
                  alignment: Alignment.bottomRight,
                  child: Container(
                    color: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: Text(
                      loaded
                          ? 'OpenFreeMap · © OpenMapTiles · OpenStreetMap'
                          : 'Natural Earth',
                      style: font(12, ink, FontWeight.w700),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          spacing: 8,
          children: [
            TextButton.icon(
              icon: Icon(loaded ? Icons.public : Icons.layers_outlined),
              label: Text(tr(loaded ? 'World map' : 'Street map')),
              onPressed: () async {
                if (loaded) {
                  controller.move(controller.camera.center, 5);
                  setState(() {
                    loaded = false;
                    tiles = null;
                  });
                  return;
                }
                if (!await confirm(
                      context,
                      tr('Street map'),
                      tr(
                        'Map tiles come from OpenFreeMap. Loading them reveals the area you view and your IP address.',
                      ),
                      tr('Load map'),
                    ) ||
                    !mounted) {
                  return;
                }
                setState(() {
                  loaded = true;
                  tiles = streetLayer();
                });
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (mounted && loaded) {
                    controller.move(
                      selected ?? controller.camera.center,
                      selected != null
                          ? 14
                          : markers.isEmpty
                          ? controller.camera.zoom
                          : 13,
                    );
                  }
                });
              },
            ),
            if (widget.pins.length > 1)
              TextButton.icon(
                icon: const Icon(Icons.shuffle),
                label: Text(tr('Pick a place for us')),
                onPressed: () {
                  final pin = widget.pins[Random().nextInt(widget.pins.length)];
                  locate(pin);
                  ScaffoldMessenger.of(
                    context,
                  ).showSnackBar(SnackBar(content: Text(pin['title'])));
                },
              ),
          ],
        ),
        if (loaded)
          Wrap(
            children: [
              for (final link in const [
                ('OpenFreeMap', 'https://openfreemap.org/'),
                ('© OpenMapTiles', 'https://openmaptiles.org/'),
                ('OpenStreetMap', 'https://www.openstreetmap.org/copyright'),
              ])
                TextButton(
                  onPressed: () => launchUrl(Uri.parse(link.$2)),
                  child: Text(link.$1),
                ),
            ],
          ),
        if (selected != null)
          Text(
            '${selected!.latitude.toStringAsFixed(5)}, ${selected!.longitude.toStringAsFixed(5)}',
          ),
        if (selected != null) ...[
          fade,
          TextField(
            controller: name,
            maxLength: 48,
            decoration: InputDecoration(labelText: tr('Place name')),
            onChanged: (_) => setState(() {}),
          ),
          Wrap(
            spacing: 6,
            children: [
              for (int i = 0; i < 3; i++)
                ChoiceChip(
                  avatar: Icon(pinIcons[i], size: 18),
                  label: Text(tr(placeTypes[i])),
                  selected: category == i,
                  onSelected: (_) => setState(() => category = i),
                ),
            ],
          ),
          FilledButton.icon(
            onPressed: busy || name.text.trim().isEmpty
                ? null
                : () async {
                    FocusScope.of(context).unfocus();
                    setState(() => busy = true);
                    final saved = await widget.add({
                      'lat': selected!.latitude.clamp(-85.0, 85.0),
                      'lng': (selected!.longitude + 180) % 360 - 180,
                      'title': name.text.trim(),
                      'tag': category,
                    });
                    if (mounted) {
                      setState(() {
                        busy = false;
                        if (saved) {
                          selected = null;
                          name.clear();
                        }
                      });
                    }
                  },
            icon: const Icon(Icons.add_location_alt),
            label: Text(tr(widget.online ? 'Add pin' : 'Save on this device')),
          ),
        ],
        fade,
        Text(
          tr(widget.online ? 'Shared in this room' : 'Saved places'),
          style: font(19),
        ),
        if (markers.isEmpty) Text(tr('No pins yet')),
        for (final p in markers.reversed)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(
              p['person'] == true ? Icons.my_location : pinIcons[p['tag']],
              color: pinColors[p['tag']],
            ),
            title: Text(p['title'], style: font(16)),
            subtitle: Text(
              p['person'] == true ? p['detail'] : tr(placeTypes[p['tag']]),
            ),
            onTap: () => locate(p),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (loaded)
                  IconButton(
                    tooltip: tr('Show on map'),
                    icon: const Icon(Icons.location_searching),
                    onPressed: () => locate(p),
                  ),
                if (p['person'] != true && p['other'] != true)
                  IconButton(
                    tooltip: tr('Remove pin'),
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () async {
                      if (await confirm(
                            context,
                            tr('Remove pin'),
                            p['title'],
                            tr('Remove pin'),
                          ) &&
                          mounted) {
                        widget.remove(p);
                      }
                    },
                  ),
              ],
            ),
          ),
      ],
    );
  }
}
