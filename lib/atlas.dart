import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';
import 'package:vector_map_tiles/vector_map_tiles.dart';
import 'package:vector_tile_renderer/vector_tile_renderer.dart' as vr;
import 'ui.dart';

/// Natural Earth public-domain city points and outlines. This layer makes
/// no requests for coordinates, addresses or remote tiles.
class Atlas {
  final List<Polygon> land;
  final List<List> cities;
  Atlas._(this.land, this.cities);
  static final Future<Atlas> data = read();
  static Future<Atlas> read() async {
    final data =
        jsonDecode(await rootBundle.loadString('assets/atlas.json')) as Map;
    return Atlas._([
      for (final List path in data['land'])
        Polygon(
          points: [
            for (final point in path)
              LatLng(
                (point[0] as num).toDouble(),
                (point[1] as num).toDouble(),
              ),
          ],
          color: const Color(0xfffaeffa),
          borderColor: const Color(0xffac94bf),
          borderStrokeWidth: .7,
        ),
    ], List<List>.from(data['cities']));
  }

  static LatLng point(List town) =>
      LatLng((town[2] as num).toDouble(), (town[3] as num).toDouble());
}

class WorldLayer extends StatelessWidget {
  final Atlas data;
  const WorldLayer(this.data, {super.key});
  @override
  Widget build(BuildContext context) {
    final camera = MapCamera.of(context);
    final labels = <Marker>[];
    final offsets = <Offset>[];
    for (final town in data.cities) {
      final p = Atlas.point(town);
      if (!camera.visibleBounds.contains(p)) continue;
      final o = camera.latLngToScreenOffset(p);
      if (offsets.any(
        (e) => (e.dx - o.dx).abs() < 92 && (e.dy - o.dy).abs() < 37,
      )) {
        continue;
      }
      offsets.add(o);
      labels.add(
        Marker(
          point: p,
          width: 100,
          height: 38,
          child: IgnorePointer(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.circle, size: 7, color: rose),
                Text(
                  town[0],
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: font(13, ink, FontWeight.w800),
                ),
              ],
            ),
          ),
        ),
      );
      if (labels.length > 30) break;
    }
    return Stack(
      fit: StackFit.expand,
      children: [
        const ColoredBox(color: Color(0xffc9e8fa)),
        PolygonLayer(polygons: data.land),
        MarkerLayer(markers: labels),
      ],
    );
  }
}

Future<VectorTileLayer> streetLayer() async {
  final res = await http
      .get(Uri.https('tiles.openfreemap.org', '/planet'))
      .timeout(const Duration(seconds: 10));
  final template = (jsonDecode(res.body)['tiles'] as List).first as String;
  if (!template.startsWith('https://tiles.openfreemap.org/planet/')) {
    throw const FormatException();
  }
  Map<String, dynamic> feature(
    String id,
    String source,
    String type,
    Map<String, dynamic> paint, {
    double min = 0,
    Map? layout,
  }) => {
    'id': id,
    'source': 'openmaptiles',
    'source-layer': source,
    'type': type,
    'paint': paint,
    'minzoom': min,
    if (layout != null) 'layout': layout,
  };
  final theme = vr.ThemeReader().read({
    'version': 8,
    'id': 'hug',
    'name': 'HugShuffle',
    'layers': [
      {
        'id': 'paper',
        'type': 'background',
        'paint': {'background-color': '#fff7f3'},
      },
      feature('land', 'landcover', 'fill', {'fill-color': '#d9f3df'}),
      feature('parks', 'park', 'fill', {'fill-color': '#ccebd4'}),
      feature('rivers', 'waterway', 'line', {
        'line-color': '#9ecce6',
        'line-width': 2,
      }),
      feature('water', 'water', 'fill', {'fill-color': '#b5dff5'}),
      feature('boundary', 'boundary', 'line', {
        'line-color': '#ab87a2',
        'line-width': .85,
      }),
      feature('buildings', 'building', 'fill', {
        'fill-color': '#ebdced',
      }, min: 13),
      feature('roads', 'transportation', 'line', {
        'line-color': '#e5acc8',
        'line-width': {
          'base': 1,
          'stops': [
            [4, .3],
            [11, 1],
            [16, 3],
          ],
        },
      }),
      feature(
        'names',
        'place',
        'symbol',
        {
          'text-color': '#442951',
          'text-halo-color': '#ffffff',
          'text-halo-width': 1.4,
        },
        layout: {
          'text-field': '{name}',
          'text-size': 14,
          'text-font': ['Nunito'],
        },
      ),
      feature(
        'streets',
        'transportation_name',
        'symbol',
        {
          'text-color': '#4a364f',
          'text-halo-color': '#ffffff',
          'text-halo-width': 1.4,
        },
        min: 13,
        layout: {
          'symbol-placement': 'line',
          'text-field': '{name}',
          'text-size': 13,
          'text-font': ['Nunito'],
        },
      ),
    ],
  });
  return VectorTileLayer(
    theme: theme,
    tileProviders: TileProviders({
      'openmaptiles': NetworkVectorTileProvider(
        urlTemplate: template,
        minimumZoom: 0,
        maximumZoom: 14,
      ),
    }),
    fileCacheMaximumSizeInBytes: 0,
    concurrency: 3,
    tileOffset: TileOffset.mapbox,
    layerMode: VectorTileLayerMode.vector,
  );
}
