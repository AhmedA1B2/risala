import 'dart:async';
import 'dart:math';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:flutter_compass/flutter_compass.dart';
import 'package:risala/design/strings.dart';
import 'package:risala/design/tokens.dart';
import 'package:risala/design/widgets.dart';
import 'package:risala/main.dart';
import 'package:risala/models/translation.dart';
import 'package:risala/translation/translation.dart';

class QiblaView extends StatefulWidget {
  const QiblaView({super.key});

  @override
  State<QiblaView> createState() => _QiblaViewState();
}

class _QiblaViewState extends State<QiblaView> {
  static const double _kaabaLat = 21.422487;
  static const double _kaabaLon = 39.826206;

  // Keys used to preserve the last usable location between app launches.
  static const String _latitudeKey = 'qibla_last_latitude';
  static const String _longitudeKey = 'qibla_last_longitude';
  static const String _locationNameKey = 'qibla_last_location_name';

  double? _cachedQibla;

  bool _isLoading = true;
  bool _isSupported = true;
  bool _isGpsDisabledError = false;
  bool _isUsingSavedLocation = false;

  String _errorMessage = '';
  String _lastLocationName = '';
  Translation? translation;

  // Prevents an older reverse-geocoding request from overwriting a newer one.
  int _locationLookupGeneration = 0;

  @override
  void initState() {
    super.initState();
    _initialize();
  }

  Future<void> _initialize() async {
    await loadAllTranslations();
    if (!mounted) return;
    if (translation == null) {
      setState(() {
        _isLoading = false;
        _isSupported = false;
        _errorMessage =
            'تعذر تحميل إعدادات البوصلة. أعد فتح الصفحة وحاول مجددًا.';
      });
      return;
    }
    await _checkHardwareAndPermissions();
  }

  /// Loads the saved location first, so the Qibla can appear without Internet.
  void _loadSavedLocation() {
    final latitude = sharedPref.getDouble(_latitudeKey);
    final longitude = sharedPref.getDouble(_longitudeKey);

    if (latitude == null ||
        longitude == null ||
        !_isValidCoordinates(latitude, longitude)) {
      return;
    }

    _cachedQibla = _calculateQiblaBearing(latitude, longitude);
    _lastLocationName =
        sharedPref.getString(_locationNameKey)?.trim().isNotEmpty == true
            ? sharedPref.getString(_locationNameKey)!.trim()
            : _savedLocationText;
    _isUsingSavedLocation = true;
  }

  /// Checks the compass sensor, then tries to refresh the location.
  /// A cached location remains usable if GPS, permissions, or Internet fail.
  Future<void> _checkHardwareAndPermissions() async {
    if (!mounted || translation == null) return;

    setState(() {
      _isGpsDisabledError = false;
      _errorMessage = '';
      if (_cachedQibla == null) {
        _isLoading = true;
      } else {
        // Do not hide the already-computed direction while refreshing GPS.
        _isLoading = false;
        _isSupported = true;
      }
    });

    // Read the cached coordinates before trying any system location service.
    _loadSavedLocation();
    if (_cachedQibla != null && mounted) {
      setState(() {
        _isLoading = false;
        _isSupported = true;
      });
    }

    // Test the same compass stream that the UI uses.
    try {
      final compassEvents = FlutterCompass.events;
      if (compassEvents == null) {
        _setFailure(translation!.compassNotSupportedDetailed);
        return;
      }

      await compassEvents
          .firstWhere((event) => event.heading != null)
          .timeout(const Duration(seconds: 3));
    } on TimeoutException {
      _setFailure(translation!.compassNotSupportedDetailed);
      return;
    } catch (e) {
      debugPrint('Compass sensor error: $e');
      _setFailure(translation!.compassNotSupportedDetailed);
      return;
    }

    bool serviceEnabled = false;
    try {
      serviceEnabled = await Geolocator.isLocationServiceEnabled()
          .timeout(const Duration(seconds: 3));
    } catch (e) {
      debugPrint('Could not check location service: $e');
    }

    // Location services are only needed to obtain a new location, not to use
    // the previously saved coordinates.
    if (!serviceEnabled) {
      if (_cachedQibla == null) {
        _setFailure(translation!.gpsDisabledForQibla, isGpsIssue: true);
      }
      return;
    }

    try {
      LocationPermission permission = await Geolocator.checkPermission();

      // Do not repeatedly show a permission dialog when a saved location is
      // already available. Ask only when the app has no usable coordinates.
      if (permission == LocationPermission.denied && _cachedQibla == null) {
        permission = await Geolocator.requestPermission();
      }

      final hasLocationPermission =
          permission == LocationPermission.whileInUse ||
              permission == LocationPermission.always;

      if (!hasLocationPermission) {
        if (_cachedQibla == null) {
          if (permission == LocationPermission.deniedForever) {
            _setFailure(translation!.locationPermissionPermanentlyDenied);
          } else {
            _setFailure(translation!.locationPermissionDenied);
          }
        }
        return;
      }

      // If there is no app-cached location, try the OS last-known position
      // before asking GPS for a fresh fix. This can work without Internet.
      if (_cachedQibla == null) {
        try {
          final Position? lastKnown = await Geolocator.getLastKnownPosition()
              .timeout(const Duration(seconds: 2), onTimeout: () => null);
          if (lastKnown != null &&
              _isValidCoordinates(
                lastKnown.latitude,
                lastKnown.longitude,
              )) {
            await _saveLocation(
              lastKnown.latitude,
              lastKnown.longitude,
            );
          }
        } catch (e) {
          debugPrint('Could not get last known position: $e');
        }
      }

      // This request has a hard time limit, so loading cannot spin forever.
      try {
        final Position position = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.low,
            timeLimit: Duration(seconds: 8),
          ),
        ).timeout(const Duration(seconds: 9));

        if (_isValidCoordinates(position.latitude, position.longitude)) {
          await _saveLocation(position.latitude, position.longitude);
        }
      } catch (e) {
        // Keep showing the saved location if the fresh fix fails (including
        // when there is no Internet or the GPS signal is weak).
        debugPrint('Current location unavailable; keeping cached location: $e');
      }

      if (!mounted) return;
      if (_cachedQibla == null) {
        _setFailure(
          translation != null
              ? translation!.qiblaNoSavedLocationError
              : 'تعذر تحديد الموقع الحالي ولم يوجد موقع سابق م تحقق من صلاحية الموقع و الانترنت وحاول مجددًا.',
          isGpsIssue: false,
        );
      } else {
        setState(() {
          _isLoading = false;
          _isSupported = true;
        });
      }
    } catch (e, stackTrace) {
      debugPrint('Qibla setup error: $e\n$stackTrace');
      if (_cachedQibla != null) {
        if (mounted) {
          setState(() {
            _isLoading = false;
            _isSupported = true;
          });
        }
      } else {
        _setFailure(translation!.compassSetupError);
      }
    }
  }

  bool _isValidCoordinates(double latitude, double longitude) {
    return latitude.isFinite &&
        longitude.isFinite &&
        latitude >= -90 &&
        latitude <= 90 &&
        longitude >= -180 &&
        longitude <= 180;
  }

  /// Updates the angle immediately and persists coordinates for offline use.
  /// City lookup is optional: it never prevents the compass from working.
  Future<void> _saveLocation(double latitude, double longitude) async {
    if (!_isValidCoordinates(latitude, longitude)) return;

    final int lookupGeneration = ++_locationLookupGeneration;

    _cachedQibla = _calculateQiblaBearing(latitude, longitude);
    _isUsingSavedLocation = false;
    _lastLocationName = _coordinatesLocationText;

    if (mounted) {
      setState(() {
        _isLoading = false;
        _isSupported = true;
      });
    }

    try {
      await sharedPref.setDouble(_latitudeKey, latitude);
      await sharedPref.setDouble(_longitudeKey, longitude);
      // Delete the previous city until we successfully resolve the city for
      // these new coordinates, to avoid displaying a stale city name.
      await sharedPref.remove(_locationNameKey);
    } catch (e) {
      debugPrint('Could not persist Qibla location: $e');
    }

    unawaited(
      _resolveCityName(latitude, longitude, lookupGeneration),
    );
  }

  Future<void> _resolveCityName(
    double latitude,
    double longitude,
    int lookupGeneration,
  ) async {
    try {
      final List<Placemark> places = await Geocoding()
          .placemarkFromCoordinates(latitude, longitude)
          .timeout(const Duration(seconds: 4));

      if (places.isEmpty || lookupGeneration != _locationLookupGeneration) {
        return;
      }

      final Placemark place = places.first;
      final String? city = _firstNonEmpty([
        place.locality,
        place.subAdministrativeArea,
        place.subLocality,
        place.administrativeArea,
      ]);
      final String? country = _clean(place.country);
      final String? name;

      if (city != null && country != null && city != country) {
        name = '$city، $country';
      } else {
        name = city ?? country ?? _clean(place.name);
      }

      if (name == null ||
          name.isEmpty ||
          lookupGeneration != _locationLookupGeneration) {
        return;
      }

      if (mounted) {
        setState(() {
          _lastLocationName = name!;
          _isUsingSavedLocation = false;
        });
      }
      await sharedPref.setString(_locationNameKey, name);
    } catch (e) {
      // Reverse geocoding may need a network connection on some phones.
      // The saved coordinates and Qibla direction continue to work regardless.
      debugPrint('Could not resolve city name (non-fatal): $e');
    }
  }

  String? _firstNonEmpty(List<String?> values) {
    for (final String? value in values) {
      final cleaned = _clean(value);
      if (cleaned != null) return cleaned;
    }
    return null;
  }

  String? _clean(String? value) {
    if (value == null) return null;
    final String cleaned = value.trim();
    return cleaned.isEmpty ? null : cleaned;
  }

  void _setFailure(String message, {bool isGpsIssue = false}) {
    if (!mounted) return;
    setState(() {
      _isLoading = false;
      _isSupported = false;
      _errorMessage = message;
      _isGpsDisabledError = isGpsIssue;
    });
  }

  // Angle calculations do not need Internet or any online API.
  double _degToRad(double degrees) => degrees * pi / 180.0;
  double _radToDeg(double radians) => radians * 180.0 / pi;

  double _calculateQiblaBearing(double latitude, double longitude) {
    final double phi1 = _degToRad(latitude);
    final double phi2 = _degToRad(_kaabaLat);
    final double deltaLambda = _degToRad(_kaabaLon - longitude);
    final double y = sin(deltaLambda) * cos(phi2);
    final double x =
        cos(phi1) * sin(phi2) - sin(phi1) * cos(phi2) * cos(deltaLambda);
    final double theta = atan2(y, x);
    return (_radToDeg(theta) + 360) % 360;
  }

  Future<void> loadAllTranslations() async {
    try {
      final List<Translation> list =
          await loadTranslation(sharedPref.getString('selectedValue'));
      if (mounted && list.isNotEmpty) {
        setState(() => translation = list.first);
      }
    } catch (e) {
      debugPrint('Could not load translations: $e');
    }
  }

  String get _savedLocationText {
    return translation != null
        ? translation!.qiblaSavedLocation
        : 'آخر موقع محفوظ';
  }

  String get _coordinatesLocationText {
    return translation != null
        ? translation!.qiblaCoordinatesLocation
        : 'موقع محدد بإحداثيات GPS';
  }

  String get _locationCaption {
    return translation != null
        ? translation!.qiblaLocationUsed
        : 'الموقع المستخدم';
  }

  bool _wasAligned = false;

  String get _northLabels => appLanguage == 'ar' ? 'شقجغ' : 'NESW';

  @override
  Widget build(BuildContext context) {
    return GroundScaffold(
      title: S.tabQibla,
      sheet: false,
      actions: [
        if (translation != null && !_isLoading)
          RIconButton(
            icon: Icons.my_location_rounded,
            tooltip: S.refreshLocation,
            onGround: true,
            onPressed: _checkHardwareAndPermissions,
          ),
      ],
      body: Padding(
        padding: EdgeInsets.only(bottom: tabBarInset(context)),
        child: _buildBody(context),
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    if (_isLoading) return const RLoader(onGround: true);

    final t = translation;
    if (t == null) {
      return RStateView(
        onGround: true,
        icon: Icons.error_outline_rounded,
        title: S.loadFailed,
        body: _errorMessage.isEmpty ? null : _errorMessage,
        actionLabel: tr.retry,
        onAction: _initialize,
      );
    }

    if (!_isSupported || _cachedQibla == null) {
      return RStateView(
        onGround: true,
        icon: _isGpsDisabledError
            ? Icons.location_off_outlined
            : Icons.explore_off_outlined,
        title: _isGpsDisabledError ? t.locationDisabled : t.compassNotSupported,
        body: _errorMessage,
        actionLabel: _isGpsDisabledError ? t.openLocationSettings : t.retry,
        onAction: () async {
          if (_isGpsDisabledError) {
            await Geolocator.openLocationSettings();
          } else {
            await _checkHardwareAndPermissions();
          }
        },
      );
    }

    final p = context.palette;
    final type = context.type;
    final qibla = _cachedQibla!;

    return StreamBuilder<CompassEvent>(
      stream: FlutterCompass.events,
      builder: (context, snapshot) {
        final double? heading = snapshot.data?.heading;
        final bool live = !snapshot.hasError && heading != null;

        // Signed angle between where the phone points and the Qibla.
        final double delta =
            live ? ((qibla - heading + 540) % 360) - 180 : 0;
        final bool aligned = live && delta.abs() <= 3;

        if (aligned && !_wasAligned) HapticFeedback.mediumImpact();
        _wasAligned = aligned;

        return LayoutBuilder(
          builder: (context, constraints) {
            final double size = math.min(
              constraints.maxWidth - 72 - RSpace.xxl * 2,
              constraints.maxHeight * 0.52,
            );

            return SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Semantics(
                      label: '${t.qiblaDirection} ${qibla.toStringAsFixed(0)}°',
                      child: SizedBox.square(
                        dimension: size + 72,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            // The dial turns with the phone, so north on the
                            // dial is north in the room and the Kaaba marker
                            // stays over the true direction.
                            Transform.rotate(
                              angle: live ? -heading * math.pi / 180 : 0,
                              child: SizedBox.square(
                                dimension: size,
                                child: Stack(
                                  alignment: Alignment.center,
                                  children: [
                                    Positioned.fill(
                                      child: CustomPaint(
                                        painter: _DialPainter(
                                          color: p.onGround,
                                          labels: _northLabels,
                                          aligned: aligned,
                                          fill: p.ground,
                                        ),
                                      ),
                                    ),
                                    Positioned.fill(
                                      child: Transform.rotate(
                                        angle: qibla * math.pi / 180,
                                        child: Align(
                                          alignment: Alignment.topCenter,
                                          child: Transform.translate(
                                            offset: const Offset(0, -18),
                                            child: Container(
                                              width: 44,
                                              height: 44,
                                              padding: const EdgeInsets.all(8),
                                              decoration: BoxDecoration(
                                                color: p.onGround,
                                                shape: BoxShape.circle,
                                                border: Border.all(
                                                  color: p.ground,
                                                  width: 3,
                                                ),
                                              ),
                                              child: Image.asset(
                                                'assets/images/kaaba.png',
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            // Fixed index mark: the top of the phone. The
                            // Kaaba marker comes to rest directly under it.
                            Align(
                              alignment: Alignment.topCenter,
                              child: AnimatedContainer(
                                duration: RMotion.base,
                                width: 4,
                                height: 12,
                                decoration: BoxDecoration(
                                  color: aligned
                                      ? p.onGround
                                      : p.onGround.withValues(alpha: 0.55),
                                  borderRadius: BorderRadius.circular(2),
                                ),
                              ),
                            ),
                            Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  '${qibla.round()}°',
                                  textScaler: TextScaler.noScaling,
                                  style: type.display.copyWith(
                                    fontSize: size * 0.2,
                                    height: 1.1,
                                    fontWeight: FontWeight.w400,
                                    color: p.onGround,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                                Text(
                                  S.fromNorth,
                                  style: type.caption
                                      .copyWith(color: p.onGroundMuted),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: RSpace.xxl),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: RSpace.xxxl,
                      ),
                      child: Column(
                        children: [
                          AnimatedSwitcher(
                            duration: RMotion.base,
                            child: Row(
                              key: ValueKey(aligned),
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (aligned) ...[
                                  Icon(
                                    Icons.check_circle_rounded,
                                    color: p.onGround,
                                    size: 22,
                                  ),
                                  const SizedBox(width: RSpace.sm),
                                ],
                                Flexible(
                                  child: Text(
                                    !live
                                        ? t.compassCalibration
                                        : aligned
                                            ? S.facingQibla
                                            : S.turnToQibla,
                                    textAlign: TextAlign.center,
                                    style: type.title.copyWith(
                                      fontSize: 20,
                                      color: p.onGround,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: RSpace.md),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                _isUsingSavedLocation
                                    ? Icons.history_rounded
                                    : Icons.location_on_outlined,
                                color: p.onGroundMuted,
                                size: 18,
                              ),
                              const SizedBox(width: RSpace.xs + 2),
                              Flexible(
                                child: Text(
                                  _lastLocationName.isEmpty
                                      ? _locationCaption
                                      : _lastLocationName,
                                  textAlign: TextAlign.center,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: type.bodyMuted
                                      .copyWith(color: p.onGroundMuted),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: RSpace.lg),
                          Text(
                            t.explanationOfCalibration,
                            textAlign: TextAlign.center,
                            style: type.caption.copyWith(
                              color: p.onGround.withValues(alpha: 0.5),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}

/// Compass face: a tick every 5°, a longer one every 30°, and the four
/// cardinal letters. It brightens when the phone faces the Qibla.
class _DialPainter extends CustomPainter {
  _DialPainter({
    required this.color,
    required this.labels,
    required this.aligned,
    required this.fill,
  });

  final Color color;
  final String labels;
  final bool aligned;
  final Color fill;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2;

    canvas.drawCircle(c, r, Paint()..color = fill.withValues(alpha: 0.55));
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = aligned ? 2.4 : 1.2
        ..color = color.withValues(alpha: aligned ? 1 : 0.35),
    );

    final tick = Paint()..strokeCap = StrokeCap.round;
    for (var d = 0; d < 360; d += 5) {
      final major = d % 30 == 0;
      final a = (d - 90) * math.pi / 180;
      final dir = Offset(math.cos(a), math.sin(a));
      canvas.drawLine(
        c + dir * (r - 10),
        c + dir * (r - (major ? 24 : 16)),
        tick
          ..strokeWidth = major ? 1.6 : 1
          ..color = color.withValues(alpha: major ? 0.75 : 0.3),
      );
    }

    for (var i = 0; i < 4; i++) {
      final tp = TextPainter(
        text: TextSpan(
          text: labels[i],
          style: TextStyle(
            fontSize: r * 0.13,
            fontWeight: i == 0 ? FontWeight.w800 : FontWeight.w500,
            color: color.withValues(alpha: i == 0 ? 1 : 0.6),
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      canvas.save();
      canvas.translate(c.dx, c.dy);
      canvas.rotate(i * math.pi / 2);
      tp.paint(canvas, Offset(-tp.width / 2, -r + 30));
      canvas.restore();
    }

    // Star at the hub, behind the bearing readout.
    canvas.drawPath(
      octagramPath(c, r * 0.5),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..strokeJoin = StrokeJoin.round
        ..color = color.withValues(alpha: 0.18),
    );
  }

  @override
  bool shouldRepaint(_DialPainter old) =>
      old.color != color ||
      old.labels != labels ||
      old.aligned != aligned ||
      old.fill != fill;
}
