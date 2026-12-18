import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:maplibre/maplibre.dart';

import '../../../app/theme/app_colors.dart';

typedef HotelMapPin = ({String id, Geographic location, String label});

class TravelMap extends StatefulWidget {
  const TravelMap({
    super.key,
    required this.enabled,
    required this.camera,
    required this.layers,
    this.exploreControls = false,
    this.hotelPins,
    this.onHotelTap,
    this.attributionBottom = 8,
    this.recenterCamera,
  });

  final bool enabled;
  final CameraUpdate camera;
  final List<Layer> layers;
  final bool exploreControls;
  final List<HotelMapPin>? hotelPins;
  final ValueChanged<String>? onHotelTap;
  final double attributionBottom;
  final CameraUpdate? recenterCamera;

  @override
  State<TravelMap> createState() => _TravelMapState();
}

class _TravelMapState extends State<TravelMap> {
  static const _style = MapStyle.url(
    'https://tiles.openfreemap.org/styles/liberty',
  );

  static const _hotelSource = 'nitikara-hotels';
  MapController? _controller;
  StyleController? _hotelStyle;
  Future<void> _hotelUpdates = Future.value();
  bool _styleLoaded = false;
  bool _failed = false;
  int _attempt = 0;

  @override
  void didUpdateWidget(TravelMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.camera != oldWidget.camera && _styleLoaded && !_failed) {
      _controller?.moveCamera(widget.camera);
    }
    if (!listEquals(widget.hotelPins, oldWidget.hotelPins)) _updateHotels();
  }

  GeoJsonData _hotelData() => GeoJsonData.featureCollection(
    FeatureCollection([
      for (final pin in widget.hotelPins ?? const <HotelMapPin>[])
        Feature(
          geometry: Point(pin.location),
          properties: {'hotelId': pin.id, 'label': pin.label},
        ),
    ]),
  );

  void _updateHotels() {
    final style = _hotelStyle;
    if (style == null) return;
    _hotelUpdates = _hotelUpdates
        .then((_) async {
          if (mounted && identical(style, _hotelStyle)) {
            await style.sources.updateGeoJsonData(_hotelSource, _hotelData());
          }
        })
        .catchError((Object _) {
          if (mounted && identical(style, _hotelStyle)) {
            setState(() => _failed = true);
          }
        });
  }

  Future<void> _loadStyle(StyleController style, int attempt) async {
    if (!mounted || _attempt != attempt) return;
    try {
      if (widget.hotelPins != null) {
        final clustered = Expression.has('point_count');
        await style.sources.add(
          GeoJsonSource.data(
            id: _hotelSource,
            data: _hotelData(),
            cluster: const GeoJsonCluster(radius: 52, maxZoom: 15),
          ),
        );
        await style.layers.add(
          CircleStyleLayer(
            id: 'hotel-clusters',
            sourceId: _hotelSource,
            filter: clustered,
            radius: const .literal(17),
            color: const .literal(AppColors.inkPrimary),
            strokeColor: const .literal(Colors.white),
            strokeWidth: const .literal(2),
            onClick: _zoomToCluster,
          ),
        );
        await style.layers.add(
          SymbolStyleLayer(
            id: 'hotel-cluster-count',
            sourceId: _hotelSource,
            filter: clustered,
            textFont: const .literal(['Noto Sans Regular']),
            textField: Expression.get('point_count_abbreviated')
                .convertToString(),
            textSize: const .literal(12),
            textColor: const .literal(Colors.white),
            textAllowOverlap: const .literal(true),
            onClick: _zoomToCluster,
          ),
        );
        await style.layers.add(
          CircleStyleLayer(
            id: 'hotel-pins',
            sourceId: _hotelSource,
            filter: clustered.not(),
            radius: const .literal(10),
            color: const .literal(AppColors.inkPrimary),
            strokeColor: const .literal(Colors.white),
            strokeWidth: const .literal(2),
            onClick: _selectHotel,
          ),
        );
        await style.layers.add(
          SymbolStyleLayer(
            id: 'hotel-labels',
            sourceId: _hotelSource,
            filter: clustered.not(),
            minZoom: 15,
            textFont: const .literal(['Noto Sans Regular']),
            textField: Expression.get('label').asString(),
            textOffset: const .literal(Offset(0, 1.5)),
            textSize: const .literal(11),
            textColor: const .literal(AppColors.inkPrimary),
            textHaloColor: const .literal(Colors.white),
            textHaloWidth: const .literal(1.5),
            onClick: _selectHotel,
          ),
        );
      }
      if (!mounted || _attempt != attempt) return;
      await _controller?.moveCamera(widget.camera);
      if (!mounted || _attempt != attempt) return;
      if (widget.hotelPins != null) {
        _hotelStyle = style;
        _updateHotels();
      }
      setState(() => _styleLoaded = true);
    } catch (_) {
      if (mounted && _attempt == attempt) setState(() => _failed = true);
    }
  }

  void _selectHotel(StyleLayerFeatureEvent event) {
    if (event.feature.properties['hotelId'] case final String id) {
      widget.onHotelTap?.call(id);
    }
  }

  Future<void> _zoomToCluster(StyleLayerFeatureEvent event) async {
    final id = event.feature.properties['cluster_id'];
    final controller = _controller;
    if (id is! num || controller == null) return;
    final zoom = await controller
        .getClusterExpansionZoom(_hotelSource, id.toInt())
        .onError(
          (_, _) => (controller.getCamera().zoom + 1).clamp(0, 22).toDouble(),
        );
    if (!mounted || controller != _controller) return;
    await controller.animateCamera(
      CameraUpdate.position(center: event.point, zoom: zoom),
    );
  }

  void _toggle3d() {
    final controller = _controller;
    if (controller == null) return;
    final camera = controller.getCamera();
    controller.animateCamera(
      CameraUpdate.position(
        pitch: camera.pitch > 20 ? 0 : 55,
        zoom: camera.pitch > 20 || camera.zoom >= 16 ? null : 16,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled) {
      return const SizedBox.expand(child: ColoredBox(color: AppColors.skyBg));
    }
    final attempt = _attempt;
    return Stack(
      fit: StackFit.expand,
      children: [
        MapLibreMap(
          key: ValueKey(_attempt),
          options: MapOptions(style: _style, initCamera: widget.camera),
          layers: widget.layers,
          onMapCreated: (controller) => _controller = controller,
          onStyleLoaded: (style) => _loadStyle(style, attempt),
          onError: (event) {
            if (mounted &&
                !_failed &&
                (event.kind == MapErrorKind.style ||
                    event.kind == MapErrorKind.render)) {
              setState(() => _failed = true);
            }
          },
          children: [
            SourceAttribution(
              alignment: widget.exploreControls
                  ? Alignment.bottomLeft
                  : Alignment.bottomRight,
              padding: EdgeInsets.fromLTRB(8, 8, 8, widget.attributionBottom),
              keepExpanded: true,
              showMapLibre: false,
              textStyle: const TextStyle(
                fontSize: 10,
                color: AppColors.inkPrimary,
              ),
            ),
          ],
        ),
        if (_failed)
          Align(
            alignment: const Alignment(0, -0.25),
            child: FilledButton.icon(
              onPressed: () => setState(() {
                _controller = null;
                _hotelStyle = null;
                _styleLoaded = false;
                _failed = false;
                _attempt++;
              }),
              icon: const Icon(Icons.refresh),
              label: Text(
                Localizations.localeOf(context).languageCode == 'en'
                    ? 'Reload map'
                    : 'Muat ulang peta',
              ),
            ),
          )
        else if (!_styleLoaded)
          const Align(
            alignment: Alignment(0, -0.25),
            child: CircularProgressIndicator(),
          )
        else if (widget.exploreControls)
          Positioned(
            top: MediaQuery.paddingOf(context).top + 76,
            right: 16,
            child: Material(
              color: context.palette.elevated,
              borderRadius: BorderRadius.circular(20),
              elevation: 2,
              child: Column(
                children: [
                  IconButton(
                    tooltip: 'Recenter',
                    onPressed: () => _controller?.animateCamera(
                      widget.recenterCamera ?? widget.camera,
                    ),
                    icon: const Icon(Icons.my_location, size: 21),
                  ),
                  IconButton(
                    tooltip: '2D / 3D',
                    onPressed: _toggle3d,
                    icon: const Icon(Icons.view_in_ar_outlined, size: 21),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
