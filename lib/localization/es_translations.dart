import 'translation_keys.dart';

const Map<String, String> esTranslations = {
  TranslationKeys.appTitle: 'Mi Band Radar',
  TranslationKeys.subtitleScanning: 'Escaneando BLE en vivo • Sin anuncios',
  TranslationKeys.subtitlePaused: 'Radar en pausa • Sin anuncios',

  TranslationKeys.actionScan: 'Escanear',
  TranslationKeys.actionPause: 'Pausar',
  TranslationKeys.actionEnableBluetooth: 'Activar',
  TranslationKeys.actionGrantPermission: 'Conceder',
  TranslationKeys.actionOpenSettings: 'Abrir Ajustes',
  TranslationKeys.actionCancel: 'Cancelar',
  TranslationKeys.actionLockRadar: 'Fijar radar',
  TranslationKeys.actionUnlockTarget: 'Soltar',
  TranslationKeys.actionVibrate: 'Hacer vibrar',
  TranslationKeys.actionStartGatt: 'Rastreo GATT',
  TranslationKeys.actionStopGatt: 'Detener GATT',

  TranslationKeys.tooltipToggleHapticsOn: 'Desactivar pulso háptico',
  TranslationKeys.tooltipToggleHapticsOff: 'Activar pulso háptico',
  TranslationKeys.tooltipTips: 'Consejos de búsqueda',
  TranslationKeys.tooltipLanguage: 'Idioma',

  TranslationKeys.languageSpanish: 'Español',
  TranslationKeys.languageEnglish: 'English',
  TranslationKeys.languagePortuguese: 'Português',

  TranslationKeys.bannerBluetoothOff:
      'El Bluetooth está desactivado. Actívalo para buscar tu pulsera.',
  TranslationKeys.bannerPermissionDenied:
      'Permite el acceso a Bluetooth cercano para escanear.',
  TranslationKeys.bannerPermissionPermanent:
      'Permisos Bluetooth denegados en Ajustes.',

  TranslationKeys.radarHintOverview:
      'Toca un punto verde (Xiaomi) o selecciona tu pulsera en la lista',
  TranslationKeys.radarHintLocked:
      'Camina despacio: cuanto más cerca del centro, más próxima está tu Mi Band',

  TranslationKeys.zoneImmediateLabel: '¡AQUÍ ESTÁ!',
  TranslationKeys.zoneImmediateHint: 'Revisa a menos de 1 metro a tu alrededor',
  TranslationKeys.zoneNearLabel: 'MUY CERCA',
  TranslationKeys.zoneNearHint: 'Estás en la zona correcta, muévete despacio',
  TranslationKeys.zoneMediumLabel: 'CERCA',
  TranslationKeys.zoneMediumHint: 'En la misma habitación o muy próximo',
  TranslationKeys.zoneFarLabel: 'LEJOS',
  TranslationKeys.zoneFarHint: 'Señal débil, acércate buscando que suba dBm',
  TranslationKeys.zoneVeryFarLabel: 'MUY LEJOS',
  TranslationKeys.zoneVeryFarHint: 'Al límite del alcance Bluetooth',
  TranslationKeys.zoneLostLabel: 'SIN SEÑAL',
  TranslationKeys.zoneLostHint: 'Sin paquetes recientes; camina por la zona',

  TranslationKeys.trendApproaching: 'Acercándote',
  TranslationKeys.trendReceding: 'Alejándote',
  TranslationKeys.trendStable: 'Estable',

  TranslationKeys.matchName: 'Nombre Xiaomi / Mi Band',
  TranslationKeys.matchHuami: 'Fabricante Huami / Zepp (0x0157)',
  TranslationKeys.matchXiaomi: 'Fabricante Xiaomi (0x038F)',
  TranslationKeys.matchService: 'Servicio BLE @token',
  TranslationKeys.matchBonded: 'Pulsera vinculada en el sistema',
  TranslationKeys.matchManualMac: 'MAC agregada manualmente',

  TranslationKeys.unnamedBleDevice: 'Dispositivo BLE sin nombre',
  TranslationKeys.manualBandDefaultLabel: 'Mi Xiaomi Band',

  TranslationKeys.hudMetricRssi: 'Señal (RSSI)',
  TranslationKeys.hudMetricDistance: 'Distancia aprox.',
  TranslationKeys.hudMetricBestSignal: 'Mejor señal',
  TranslationKeys.hudMetricLastPacket: 'Último paquete',
  TranslationKeys.hudLastSeenSeconds: 'hace @seconds s',
  TranslationKeys.hudPending: 'pendiente',
  TranslationKeys.sparklineWaiting:
      'Esperando más paquetes RSSI para graficar tendencia…',

  TranslationKeys.filterXiaomiOnly: 'Xiaomi / Mi Band (@count)',
  TranslationKeys.filterAllBle: 'Todos BLE (@count)',
  TranslationKeys.filterManualMac: 'MAC manual',
  TranslationKeys.searchHint: 'Filtrar por nombre o dirección MAC…',

  TranslationKeys.emptyXiaomiOnly:
      'Aún no se detecta una pulsera Xiaomi/Mi Band.\nPrueba cambiar a "Todos BLE" o ingresar la MAC manual.',
  TranslationKeys.emptyAllDevices: 'Buscando dispositivos Bluetooth cercanos…',

  TranslationKeys.tagXiaomi: 'XIAOMI',
  TranslationKeys.tagConnected: 'CONECTADO',
  TranslationKeys.tagBonded: 'VINCULADO',
  TranslationKeys.tileNoRssi: 'Sin RSSI',
  TranslationKeys.tileTapToTrack: 'Toca para rastrear',
  TranslationKeys.tileDistanceAndAge: '@distance • @seconds s',

  TranslationKeys.dialogMacTitle: 'Buscar por dirección MAC',
  TranslationKeys.dialogMacHelper:
      'Si tu pulsera oculta su nombre, puedes ver su dirección Bluetooth en Mi Fitness o Zepp Life → Dispositivo → Acerca de.',
  TranslationKeys.dialogMacFieldLabel: 'Dirección MAC',
  TranslationKeys.dialogMacError: 'Usa formato AA:BB:CC:DD:EE:FF',
  TranslationKeys.dialogMacAliasLabel: 'Etiqueta opcional',

  TranslationKeys.tipsTitle: 'Consejos para encontrar tu Mi Band',
  TranslationKeys.tip1Title: '1. Muévete despacio y observa los dBm',
  TranslationKeys.tip1Body:
      'Bluetooth usa una sola antena, así que el radar muestra cercanía (radio), no dirección de brújula. Cuanto más cerca de 0 sea el valor (ej. -52 dBm mejor que -82 dBm), más cerca está la pulsera.',
  TranslationKeys.tip2Title: '2. ¿Ya estaba conectada a tu teléfono?',
  TranslationKeys.tip2Body:
      'Cuando la Mi Band está conectada a Mi Fitness o Zepp Life, a veces deja de anunciarse en el escaneo normal. Revisa los dispositivos marcados como "VINCULADO" y usa "Rastreo GATT".',
  TranslationKeys.tip3Title: '3. ¿No aparece con nombre Xiaomi?',
  TranslationKeys.tip3Body:
      'Algunos modelos emiten sin nombre si la visibilidad está desactivada. Cambia el filtro a "Todos BLE" o agrega su dirección MAC desde la app oficial.',
  TranslationKeys.tip4Title: '4. Evita tapar el teléfono con el cuerpo',
  TranslationKeys.tip4Body:
      'El cuerpo humano bloquea la señal de 2.4 GHz. Gira 360° despacio sosteniendo el móvil frente a ti para detectar hacia qué lado sube la señal.',
  TranslationKeys.privacyNote:
      '100% privada: sin anuncios, sin cuentas y sin enviar datos fuera de tu dispositivo.',

  TranslationKeys.msgBleUnsupported:
      'Este dispositivo no tiene soporte Bluetooth Low Energy.',
  TranslationKeys.msgPermPermanent:
      'Permisos Bluetooth denegados permanentemente. Ábrelos en Ajustes.',
  TranslationKeys.msgPermRequired:
      'Se necesitan permisos de Bluetooth para escanear tu Mi Band.',
  TranslationKeys.msgLocationRequired:
      'En Android 11 o inferior debes activar la Ubicación (GPS) para escanear Bluetooth.',
  TranslationKeys.msgEnableBluetooth:
      'Activa el Bluetooth para iniciar el radar.',
  TranslationKeys.msgScanFailed: 'No se pudo iniciar el escaneo BLE: @error',
  TranslationKeys.msgBluetoothTurnOnFailed:
      'No se pudo activar el Bluetooth automáticamente.',
  TranslationKeys.msgInvalidMac:
      'Formato MAC inválido. Ejemplo: C4:7C:8D:1A:2B:3C',
  TranslationKeys.msgRadarLockedMac:
      'Radar fijado en @mac. Camina despacio para captar señal.',
  TranslationKeys.msgGattConnecting: 'Conectando por GATT a @mac…',
  TranslationKeys.msgGattActive:
      'Rastreo directo GATT activo (leyendo RSSI en vivo).',
  TranslationKeys.msgGattFailed:
      'No se pudo conectar por GATT. Si la pulsera está lejos, usa el escaneo BLE normal.',
  TranslationKeys.msgVibratingTry: 'Intentando hacer vibrar la pulsera…',
  TranslationKeys.msgVibrationSent: '¡Alerta de vibración enviada a la pulsera!',
  TranslationKeys.msgAlertNotificationSent:
      'Notificación de búsqueda enviada (si está vinculada).',
  TranslationKeys.msgVibrationUnsupported:
      'Este modelo requiere la app oficial para vibrar; usa el radar RSSI para ubicarla.',
  TranslationKeys.msgVibrationFailed:
      'No se pudo enviar alerta de vibración (puede estar fuera de alcance o requerir Zepp/Mi Fitness).',
};
