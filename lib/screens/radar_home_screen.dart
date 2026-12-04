import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../models/ble_device_signal.dart';
import '../services/ble_radar_controller.dart';
import '../widgets/radar_view.dart';
import '../widgets/signal_sparkline.dart';

class RadarHomeScreen extends StatefulWidget {
  final BleRadarController controller;

  const RadarHomeScreen({super.key, required this.controller});

  @override
  State<RadarHomeScreen> createState() => _RadarHomeScreenState();
}

class _RadarHomeScreenState extends State<RadarHomeScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    widget.controller.initialize();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _showManualMacDialog() async {
    final macController = TextEditingController();
    final nameController = TextEditingController(text: 'Mi Xiaomi Band');
    String? errorText;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: const Color(0xFF0E1B28),
              title: const Text('Buscar por dirección MAC'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Si tu pulsera oculta su nombre, puedes ver su dirección Bluetooth en Mi Fitness o Zepp Life → Dispositivo → Acerca de.',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: Colors.white.withValues(alpha: 0.72),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: macController,
                    textCapitalization: TextCapitalization.characters,
                    decoration: InputDecoration(
                      labelText: 'Dirección MAC',
                      hintText: 'C4:7C:8D:1A:2B:3C',
                      errorText: errorText,
                      border: const OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: nameController,
                    decoration: const InputDecoration(
                      labelText: 'Etiqueta opcional',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: const Text('Cancelar'),
                ),
                FilledButton(
                  onPressed: () {
                    final normalized = BleRadarController.normalizeMacAddress(
                      macController.text,
                    );
                    if (normalized == null) {
                      setDialogState(() {
                        errorText = 'Usa formato AA:BB:CC:DD:EE:FF';
                      });
                      return;
                    }
                    widget.controller.addManualMac(
                      normalized,
                      customName: nameController.text,
                    );
                    Navigator.of(dialogContext).pop();
                  },
                  child: const Text('Fijar radar'),
                ),
              ],
            );
          },
        );
      },
    );

    macController.dispose();
    nameController.dispose();
  }

  void _showTipsSheet() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF0E1B28),
      isScrollControlled: true,
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.radar, color: Color(0xFF00FFB2)),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text(
                      'Consejos para encontrar tu Mi Band',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              const _TipRow(
                icon: Icons.directions_walk,
                title: '1. Muévete despacio y observa los dBm',
                body:
                    'Bluetooth usa una sola antena, así que el radar muestra cercanía (radio), no dirección de brújula. Cuanto más cerca de 0 sea el valor (ej. -52 dBm mejor que -82 dBm), más cerca está la pulsera.',
              ),
              const _TipRow(
                icon: Icons.bluetooth_connected,
                title: '2. ¿Ya estaba conectada a tu teléfono?',
                body:
                    'Cuando la Mi Band está conectada a Mi Fitness o Zepp Life, a veces deja de anunciarse en el escaneo normal. Revisa los dispositivos marcados como "Vinculado" y usa "Rastreo GATT".',
              ),
              const _TipRow(
                icon: Icons.filter_alt_off,
                title: '3. ¿No aparece con nombre Xiaomi?',
                body:
                    'Algunos modelos emiten sin nombre si la visibilidad está desactivada. Cambia el filtro a "Todos" o agrega su dirección MAC desde la app oficial.',
              ),
              const _TipRow(
                icon: Icons.person_outline,
                title: '4. Evita tapar el teléfono con el cuerpo',
                body:
                    'El cuerpo humano bloquea la señal de 2.4 GHz. Gira 360° despacio sosteniendo el móvil frente a ti para detectar hacia qué lado sube la señal.',
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final ctrl = widget.controller;
        final devices = ctrl.filteredDevices;
        final selected = ctrl.selectedDevice;
        final now = ctrl.now;

        return Scaffold(
          backgroundColor: const Color(0xFF050B11),
          appBar: AppBar(
            backgroundColor: const Color(0xFF08131E),
            surfaceTintColor: Colors.transparent,
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Mi Band Radar',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18),
                ),
                Text(
                  ctrl.isScanning
                      ? 'Escaneando BLE en vivo • Sin anuncios'
                      : 'Radar en pausa • Sin anuncios',
                  style: TextStyle(
                    fontSize: 11.5,
                    color:
                        ctrl.isScanning
                            ? const Color(0xFF00FFB2)
                            : Colors.white60,
                  ),
                ),
              ],
            ),
            actions: [
              IconButton(
                tooltip:
                    ctrl.hapticsEnabled
                        ? 'Desactivar pulso háptico'
                        : 'Activar pulso háptico',
                onPressed: () => ctrl.setHapticsEnabled(!ctrl.hapticsEnabled),
                icon: Icon(
                  ctrl.hapticsEnabled ? Icons.vibration : Icons.mobile_off,
                  color:
                      ctrl.hapticsEnabled
                          ? const Color(0xFF00FFB2)
                          : Colors.white54,
                ),
              ),
              IconButton(
                tooltip: 'Consejos de búsqueda',
                onPressed: _showTipsSheet,
                icon: const Icon(Icons.help_outline),
              ),
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: FilledButton.icon(
                  onPressed: ctrl.toggleScan,
                  style: FilledButton.styleFrom(
                    backgroundColor:
                        ctrl.isScanning
                            ? const Color(0xFF1A2F42)
                            : const Color(0xFF00FFB2),
                    foregroundColor:
                        ctrl.isScanning ? Colors.white : const Color(0xFF041016),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                  ),
                  icon: Icon(
                    ctrl.isScanning ? Icons.pause : Icons.play_arrow,
                    size: 18,
                  ),
                  label: Text(ctrl.isScanning ? 'Pausar' : 'Escanear'),
                ),
              ),
            ],
          ),
          body: CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (ctrl.adapterStatus == BleAdapterStatus.off)
                        _ActionBanner(
                          icon: Icons.bluetooth_disabled,
                          color: const Color(0xFFFFB800),
                          message:
                              'El Bluetooth está desactivado. Actívalo para buscar tu pulsera.',
                          actionLabel: 'Activar',
                          onAction: ctrl.turnOnBluetooth,
                        ),
                      if (ctrl.permissionState == BlePermissionState.denied ||
                          ctrl.permissionState ==
                              BlePermissionState.permanentlyDenied)
                        _ActionBanner(
                          icon: Icons.security,
                          color: const Color(0xFFFF6B35),
                          message:
                              ctrl.permissionState ==
                                      BlePermissionState.permanentlyDenied
                                  ? 'Permisos Bluetooth denegados en Ajustes.'
                                  : 'Permite el acceso a Bluetooth cercano para escanear.',
                          actionLabel:
                              ctrl.permissionState ==
                                      BlePermissionState.permanentlyDenied
                                  ? 'Abrir Ajustes'
                                  : 'Conceder',
                          onAction:
                              ctrl.permissionState ==
                                      BlePermissionState.permanentlyDenied
                                  ? ctrl.openAppSettingsPage
                                  : ctrl.startScan,
                        ),
                      if (ctrl.errorMessage != null)
                        _MessageBanner(
                          message: ctrl.errorMessage!,
                          isError: true,
                          onDismiss: ctrl.clearMessages,
                        )
                      else if (ctrl.statusMessage != null)
                        _MessageBanner(
                          message: ctrl.statusMessage!,
                          isError: false,
                          onDismiss: ctrl.clearMessages,
                        ),
                      _RadarPanel(
                        devices: devices,
                        selectedDevice: selected,
                        isScanning: ctrl.isScanning,
                        now: now,
                        onSelectDevice: (d) => ctrl.selectDevice(d.id),
                      ),
                      if (selected != null) ...[
                        const SizedBox(height: 12),
                        _LockedTargetHud(
                          device: selected,
                          now: now,
                          directGattTracking: ctrl.directGattTracking,
                          isBusyAction: ctrl.isBusyAction,
                          onUnlock: () => ctrl.selectDevice(null),
                          onVibrate: ctrl.triggerBandVibration,
                          onToggleGatt: ctrl.toggleDirectGattTracking,
                        ),
                      ],
                      const SizedBox(height: 14),
                      _ScannerControlsBar(
                        onlyXiaomi: ctrl.onlyXiaomi,
                        xiaomiCount: ctrl.xiaomiDetectedCount,
                        totalCount: ctrl.totalDiscoveredCount,
                        searchController: _searchController,
                        onOnlyXiaomiChanged: ctrl.setOnlyXiaomi,
                        onSearchChanged: ctrl.setSearchQuery,
                        onManualMacPressed: _showManualMacDialog,
                      ),
                      const SizedBox(height: 8),
                    ],
                  ),
                ),
              ),
              if (devices.isEmpty)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 28,
                    ),
                    child: Column(
                      children: [
                        Icon(
                          ctrl.onlyXiaomi
                              ? Icons.watch_off_outlined
                              : Icons.bluetooth_searching,
                          size: 40,
                          color: Colors.white38,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          ctrl.onlyXiaomi
                              ? 'Aún no se detecta una pulsera Xiaomi/Mi Band.\nPrueba cambiar a "Todos" o ingresar la MAC manual.'
                              : 'Buscando dispositivos Bluetooth cercanos…',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.65),
                            fontSize: 13.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
                  sliver: SliverList.separated(
                    itemCount: devices.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final device = devices[index];
                      return _DeviceTile(
                        device: device,
                        now: now,
                        isSelected: device.id == selected?.id,
                        onTap: () => ctrl.selectDevice(device.id),
                      );
                    },
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _RadarPanel extends StatelessWidget {
  final List<BleDeviceSignal> devices;
  final BleDeviceSignal? selectedDevice;
  final bool isScanning;
  final DateTime now;
  final ValueChanged<BleDeviceSignal> onSelectDevice;

  const _RadarPanel({
    required this.devices,
    required this.selectedDevice,
    required this.isScanning,
    required this.now,
    required this.onSelectDevice,
  });

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final radarSize = math.min(
      screenWidth - 48,
      selectedDevice != null ? 250.0 : 285.0,
    );

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 14, 12, 12),
      decoration: BoxDecoration(
        color: const Color(0xFF08131E),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: const Color(0xFF173247),
        ),
      ),
      child: Column(
        children: [
          SizedBox(
            height: radarSize,
            child: RadarView(
              devices: devices,
              selectedDevice: selectedDevice,
              isScanning: isScanning,
              now: now,
              onSelectDevice: onSelectDevice,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            selectedDevice == null
                ? 'Toca un punto verde (Xiaomi) o selecciona tu pulsera en la lista'
                : 'Camina despacio: cuanto más cerca del centro, más próxima está tu Mi Band',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 11.5,
              color: Colors.white.withValues(alpha: 0.62),
            ),
          ),
        ],
      ),
    );
  }
}

class _LockedTargetHud extends StatelessWidget {
  final BleDeviceSignal device;
  final DateTime now;
  final bool directGattTracking;
  final bool isBusyAction;
  final VoidCallback onUnlock;
  final VoidCallback onVibrate;
  final VoidCallback onToggleGatt;

  const _LockedTargetHud({
    required this.device,
    required this.now,
    required this.directGattTracking,
    required this.isBusyAction,
    required this.onUnlock,
    required this.onVibrate,
    required this.onToggleGatt,
  });

  @override
  Widget build(BuildContext context) {
    final zone = device.proximityZoneAt(now);
    final zoneColor = zone.color;
    final trend = device.trend;
    final staleSecs = device.secondsSinceSeen(now);

    IconData trendIcon;
    Color trendColor;
    switch (trend) {
      case SignalTrend.approaching:
        trendIcon = Icons.trending_up;
        trendColor = const Color(0xFF00FFB2);
      case SignalTrend.receding:
        trendIcon = Icons.trending_down;
        trendColor = const Color(0xFFFF6B35);
      case SignalTrend.stable:
        trendIcon = Icons.trending_flat;
        trendColor = Colors.white70;
    }

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF0B1824),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: zoneColor.withValues(alpha: 0.55), width: 1.4),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: zoneColor.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  zone.label,
                  style: TextStyle(
                    color: zoneColor,
                    fontWeight: FontWeight.w800,
                    fontSize: 12,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              if (device.hasSignal)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(trendIcon, size: 16, color: trendColor),
                    const SizedBox(width: 4),
                    Text(
                      trend.label,
                      style: TextStyle(
                        color: trendColor,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              const Spacer(),
              TextButton.icon(
                onPressed: onUnlock,
                icon: const Icon(Icons.close, size: 16),
                label: const Text('Soltar'),
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            device.name,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
          ),
          Text(
            '${device.id}${device.matchReason != null ? ' • ${device.matchReason}' : ''}',
            style: TextStyle(
              fontSize: 12,
              color: Colors.white.withValues(alpha: 0.60),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _HudMetric(
                label: 'Señal (RSSI)',
                value:
                    device.hasSignal
                        ? '${device.smoothedRssi.round()} dBm'
                        : '-- dBm',
                accent: zoneColor,
              ),
              _HudMetric(
                label: 'Distancia aprox.',
                value: device.formattedDistance,
                accent: Colors.white,
              ),
              _HudMetric(
                label: 'Mejor señal',
                value:
                    device.hasSignal ? '${device.bestRssi} dBm' : '--',
                accent: const Color(0xFF93C5FD),
              ),
              _HudMetric(
                label: 'Último paquete',
                value: device.hasSignal ? 'hace ${staleSecs}s' : 'pendiente',
                accent:
                    staleSecs > 5
                        ? const Color(0xFFFF6B35)
                        : Colors.white70,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            zone.hint,
            style: TextStyle(
              fontSize: 12,
              color: zoneColor.withValues(alpha: 0.92),
            ),
          ),
          const SizedBox(height: 10),
          SignalSparkline(
            samples: device.rssiHistory,
            bestRssi: device.bestRssi,
            accentColor: zoneColor,
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: isBusyAction ? null : onVibrate,
                  icon: const Icon(Icons.vibration, size: 18),
                  label: const Text('Hacer vibrar'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton.tonalIcon(
                  onPressed: isBusyAction ? null : onToggleGatt,
                  style: FilledButton.styleFrom(
                    backgroundColor:
                        directGattTracking
                            ? const Color(0xFF00FFB2).withValues(alpha: 0.20)
                            : const Color(0xFF15293B),
                  ),
                  icon: Icon(
                    directGattTracking ? Icons.link_off : Icons.link,
                    size: 18,
                  ),
                  label: Text(
                    directGattTracking ? 'Detener GATT' : 'Rastreo GATT',
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HudMetric extends StatelessWidget {
  final String label;
  final String value;
  final Color accent;

  const _HudMetric({
    required this.label,
    required this.value,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 10.5,
              color: Colors.white.withValues(alpha: 0.55),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w700,
              color: accent,
            ),
          ),
        ],
      ),
    );
  }
}

class _ScannerControlsBar extends StatelessWidget {
  final bool onlyXiaomi;
  final int xiaomiCount;
  final int totalCount;
  final TextEditingController searchController;
  final ValueChanged<bool> onOnlyXiaomiChanged;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onManualMacPressed;

  const _ScannerControlsBar({
    required this.onlyXiaomi,
    required this.xiaomiCount,
    required this.totalCount,
    required this.searchController,
    required this.onOnlyXiaomiChanged,
    required this.onSearchChanged,
    required this.onManualMacPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            ChoiceChip(
              label: Text('Xiaomi / Mi Band ($xiaomiCount)'),
              selected: onlyXiaomi,
              onSelected: (_) => onOnlyXiaomiChanged(true),
            ),
            ChoiceChip(
              label: Text('Todos BLE ($totalCount)'),
              selected: !onlyXiaomi,
              onSelected: (_) => onOnlyXiaomiChanged(false),
            ),
            ActionChip(
              avatar: const Icon(Icons.add, size: 16),
              label: const Text('MAC manual'),
              onPressed: onManualMacPressed,
            ),
          ],
        ),
        const SizedBox(height: 10),
        TextField(
          controller: searchController,
          onChanged: onSearchChanged,
          decoration: InputDecoration(
            isDense: true,
            filled: true,
            fillColor: const Color(0xFF0A1722),
            prefixIcon: const Icon(Icons.search, size: 19),
            suffixIcon:
                searchController.text.isNotEmpty
                    ? IconButton(
                      icon: const Icon(Icons.clear, size: 18),
                      onPressed: () {
                        searchController.clear();
                        onSearchChanged('');
                      },
                    )
                    : null,
            hintText: 'Filtrar por nombre o dirección MAC…',
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Color(0xFF1A3347)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Color(0xFF1A3347)),
            ),
          ),
        ),
      ],
    );
  }
}

class _DeviceTile extends StatelessWidget {
  final BleDeviceSignal device;
  final DateTime now;
  final bool isSelected;
  final VoidCallback onTap;

  const _DeviceTile({
    required this.device,
    required this.now,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final zone = device.proximityZoneAt(now);
    final bars = device.signalBarsAt(now);
    final staleSecs = device.secondsSinceSeen(now);
    final accent =
        device.isLikelyMiBand ? const Color(0xFF00FFB2) : zone.color;

    return Material(
      color:
          isSelected ? const Color(0xFF102536) : const Color(0xFF0A1621),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color:
                  isSelected
                      ? accent
                      : (device.isLikelyMiBand
                          ? accent.withValues(alpha: 0.45)
                          : const Color(0xFF152839)),
              width: isSelected ? 1.5 : 1.0,
            ),
          ),
          child: Row(
            children: [
              _SignalBarsIcon(bars: bars, color: zone.color),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            device.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 14.5,
                            ),
                          ),
                        ),
                        if (device.isLikelyMiBand) ...[
                          const SizedBox(width: 6),
                          _MiniTag(
                            text: 'XIAOMI',
                            color: const Color(0xFF00FFB2),
                          ),
                        ],
                        if (device.isBonded || device.isConnected) ...[
                          const SizedBox(width: 6),
                          _MiniTag(
                            text: device.isConnected ? 'CONECTADO' : 'VINCULADO',
                            color: const Color(0xFF60A5FA),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${device.id}${device.matchReason != null ? ' • ${device.matchReason}' : ''}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11.5,
                        color: Colors.white.withValues(alpha: 0.58),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    device.hasSignal
                        ? '${device.smoothedRssi.round()} dBm'
                        : 'Sin RSSI',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 13.5,
                      color: zone.color,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    device.hasSignal
                        ? '${device.formattedDistance} • ${staleSecs}s'
                        : 'Toca para rastrear',
                    style: TextStyle(
                      fontSize: 11,
                      color: Colors.white.withValues(alpha: 0.55),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SignalBarsIcon extends StatelessWidget {
  final int bars;
  final Color color;

  const _SignalBarsIcon({required this.bars, required this.color});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: List.generate(4, (i) {
        final active = i < bars;
        return Container(
          width: 4,
          height: 6.0 + i * 4.0,
          margin: const EdgeInsets.symmetric(horizontal: 1.2),
          decoration: BoxDecoration(
            color: active ? color : Colors.white.withValues(alpha: 0.16),
            borderRadius: BorderRadius.circular(2),
          ),
        );
      }),
    );
  }
}

class _MiniTag extends StatelessWidget {
  final String text;
  final Color color;

  const _MiniTag({required this.text, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(5),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontSize: 9.5,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.4,
        ),
      ),
    );
  }
}

class _ActionBanner extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String message;
  final String actionLabel;
  final VoidCallback onAction;

  const _ActionBanner({
    required this.icon,
    required this.color,
    required this.message,
    required this.actionLabel,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.45)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(fontSize: 12.5),
            ),
          ),
          const SizedBox(width: 8),
          FilledButton(
            onPressed: onAction,
            style: FilledButton.styleFrom(
              backgroundColor: color,
              foregroundColor: const Color(0xFF050B11),
              visualDensity: VisualDensity.compact,
            ),
            child: Text(actionLabel),
          ),
        ],
      ),
    );
  }
}

class _MessageBanner extends StatelessWidget {
  final String message;
  final bool isError;
  final VoidCallback onDismiss;

  const _MessageBanner({
    required this.message,
    required this.isError,
    required this.onDismiss,
  });

  @override
  Widget build(BuildContext context) {
    final color =
        isError ? const Color(0xFFFF6B35) : const Color(0xFF38BDF8);
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Row(
        children: [
          Icon(
            isError ? Icons.info_outline : Icons.check_circle_outline,
            color: color,
            size: 18,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(message, style: const TextStyle(fontSize: 12.5)),
          ),
          IconButton(
            onPressed: onDismiss,
            icon: const Icon(Icons.close, size: 16),
            visualDensity: VisualDensity.compact,
          ),
        ],
      ),
    );
  }
}

class _TipRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String body;

  const _TipRow({
    required this.icon,
    required this.title,
    required this.body,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: const Color(0xFF00FFB2)),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13.5,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  body,
                  style: TextStyle(
                    fontSize: 12.5,
                    color: Colors.white.withValues(alpha: 0.72),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
