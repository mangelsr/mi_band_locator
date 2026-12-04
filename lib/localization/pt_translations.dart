import 'translation_keys.dart';

const Map<String, String> ptTranslations = {
  TranslationKeys.appTitle: 'Mi Band Radar',
  TranslationKeys.subtitleScanning: 'Escaneando BLE ao vivo • Sem anúncios',
  TranslationKeys.subtitlePaused: 'Radar pausado • Sem anúncios',

  TranslationKeys.actionScan: 'Escanear',
  TranslationKeys.actionPause: 'Pausar',
  TranslationKeys.actionEnableBluetooth: 'Ativar',
  TranslationKeys.actionGrantPermission: 'Permitir',
  TranslationKeys.actionOpenSettings: 'Abrir Configurações',
  TranslationKeys.actionCancel: 'Cancelar',
  TranslationKeys.actionLockRadar: 'Fixar radar',
  TranslationKeys.actionUnlockTarget: 'Soltar',
  TranslationKeys.actionVibrate: 'Fazer vibrar',
  TranslationKeys.actionStartGatt: 'Rastreio GATT',
  TranslationKeys.actionStopGatt: 'Parar GATT',

  TranslationKeys.tooltipToggleHapticsOn: 'Desativar pulso tátil',
  TranslationKeys.tooltipToggleHapticsOff: 'Ativar pulso tátil',
  TranslationKeys.tooltipTips: 'Dicas de busca',
  TranslationKeys.tooltipLanguage: 'Idioma',

  TranslationKeys.languageSpanish: 'Español',
  TranslationKeys.languageEnglish: 'English',
  TranslationKeys.languagePortuguese: 'Português',

  TranslationKeys.bannerBluetoothOff:
      'O Bluetooth está desligado. Ative-o para buscar sua pulseira.',
  TranslationKeys.bannerPermissionDenied:
      'Permita o acesso ao Bluetooth próximo para escanear.',
  TranslationKeys.bannerPermissionPermanent:
      'Permissões Bluetooth negadas nas Configurações.',

  TranslationKeys.radarHintOverview:
      'Toque em um ponto verde (Xiaomi) ou selecione sua pulseira na lista',
  TranslationKeys.radarHintLocked:
      'Caminhe devagar: quanto mais perto do centro, mais próxima está sua Mi Band',

  TranslationKeys.zoneImmediateLabel: 'ESTÁ AQUI!',
  TranslationKeys.zoneImmediateHint: 'Procure a menos de 1 metro ao seu redor',
  TranslationKeys.zoneNearLabel: 'MUITO PERTO',
  TranslationKeys.zoneNearHint: 'Você está na área certa, mova-se devagar',
  TranslationKeys.zoneMediumLabel: 'PERTO',
  TranslationKeys.zoneMediumHint: 'No mesmo cômodo ou muito próximo',
  TranslationKeys.zoneFarLabel: 'LONGE',
  TranslationKeys.zoneFarHint: 'Sinal fraco, aproxime-se buscando maior dBm',
  TranslationKeys.zoneVeryFarLabel: 'MUITO LONGE',
  TranslationKeys.zoneVeryFarHint: 'No limite do alcance Bluetooth',
  TranslationKeys.zoneLostLabel: 'SEM SINAL',
  TranslationKeys.zoneLostHint: 'Sem pacotes recentes; caminhe pela área',

  TranslationKeys.trendApproaching: 'Aproximando',
  TranslationKeys.trendReceding: 'Afastando',
  TranslationKeys.trendStable: 'Estável',

  TranslationKeys.matchName: 'Nome Xiaomi / Mi Band',
  TranslationKeys.matchHuami: 'Fabricante Huami / Zepp (0x0157)',
  TranslationKeys.matchXiaomi: 'Fabricante Xiaomi (0x038F)',
  TranslationKeys.matchService: 'Serviço BLE @token',
  TranslationKeys.matchBonded: 'Pulseira pareada no sistema',
  TranslationKeys.matchManualMac: 'MAC adicionado manualmente',

  TranslationKeys.unnamedBleDevice: 'Dispositivo BLE sem nome',
  TranslationKeys.manualBandDefaultLabel: 'Minha Xiaomi Band',

  TranslationKeys.hudMetricRssi: 'Sinal (RSSI)',
  TranslationKeys.hudMetricDistance: 'Distância aprox.',
  TranslationKeys.hudMetricBestSignal: 'Melhor sinal',
  TranslationKeys.hudMetricLastPacket: 'Último pacote',
  TranslationKeys.hudLastSeenSeconds: 'há @seconds s',
  TranslationKeys.hudPending: 'pendente',
  TranslationKeys.sparklineWaiting:
      'Aguardando mais pacotes RSSI para exibir o gráfico…',

  TranslationKeys.filterXiaomiOnly: 'Xiaomi / Mi Band (@count)',
  TranslationKeys.filterAllBle: 'Todos BLE (@count)',
  TranslationKeys.filterManualMac: 'MAC manual',
  TranslationKeys.searchHint: 'Filtrar por nome ou endereço MAC…',

  TranslationKeys.emptyXiaomiOnly:
      'Nenhuma pulseira Xiaomi/Mi Band detectada ainda.\nTente mudar para "Todos BLE" ou inserir o MAC manualmente.',
  TranslationKeys.emptyAllDevices: 'Buscando dispositivos Bluetooth próximos…',

  TranslationKeys.tagXiaomi: 'XIAOMI',
  TranslationKeys.tagConnected: 'CONECTADO',
  TranslationKeys.tagBonded: 'PAREADO',
  TranslationKeys.tileNoRssi: 'Sem RSSI',
  TranslationKeys.tileTapToTrack: 'Toque para rastrear',
  TranslationKeys.tileDistanceAndAge: '@distance • @seconds s',

  TranslationKeys.dialogMacTitle: 'Buscar por endereço MAC',
  TranslationKeys.dialogMacHelper:
      'Se sua pulseira oculta o nome, veja o endereço Bluetooth em Mi Fitness ou Zepp Life → Dispositivo → Sobre.',
  TranslationKeys.dialogMacFieldLabel: 'Endereço MAC',
  TranslationKeys.dialogMacError: 'Use o formato AA:BB:CC:DD:EE:FF',
  TranslationKeys.dialogMacAliasLabel: 'Rótulo opcional',

  TranslationKeys.tipsTitle: 'Dicas para encontrar sua Mi Band',
  TranslationKeys.tip1Title: '1. Caminhe devagar e observe os dBm',
  TranslationKeys.tip1Body:
      'O Bluetooth usa uma única antena, então o radar mostra proximidade (raio), não direção da bússola. Quanto mais perto de 0 (ex: -52 dBm melhor que -82 dBm), mais perto está a pulseira.',
  TranslationKeys.tip2Title: '2. Já estava conectada ao seu celular?',
  TranslationKeys.tip2Body:
      'Quando conectada ao Mi Fitness ou Zepp Life, a Mi Band pode parar de anunciar no scan normal. Veja dispositivos marcados como "PAREADO" e use "Rastreio GATT".',
  TranslationKeys.tip3Title: '3. Não aparece com nome Xiaomi?',
  TranslationKeys.tip3Body:
      'Alguns modelos anunciam sem nome se a visibilidade estiver desligada. Mude para "Todos BLE" ou adicione o endereço MAC manualmente.',
  TranslationKeys.tip4Title: '4. Evite bloquear o sinal com o corpo',
  TranslationKeys.tip4Body:
      'O corpo humano bloqueia sinais de 2.4 GHz. Gire 360° devagar segurando o celular à frente para notar onde o sinal aumenta.',
  TranslationKeys.privacyNote:
      '100% privado: sem anúncios, sem contas e nenhum dado sai do seu aparelho.',

  TranslationKeys.msgBleUnsupported:
      'Este dispositivo não suporta Bluetooth Low Energy.',
  TranslationKeys.msgPermPermanent:
      'Permissões Bluetooth negadas permanentemente. Abra as Configurações.',
  TranslationKeys.msgPermRequired:
      'Permissões Bluetooth são necessárias para buscar sua Mi Band.',
  TranslationKeys.msgLocationRequired:
      'No Android 11 ou inferior, a Localização (GPS) precisa estar ativada para escanear BLE.',
  TranslationKeys.msgEnableBluetooth:
      'Ative o Bluetooth para iniciar o radar.',
  TranslationKeys.msgScanFailed: 'Não foi possível iniciar o scan BLE: @error',
  TranslationKeys.msgBluetoothTurnOnFailed:
      'Não foi possível ativar o Bluetooth automaticamente.',
  TranslationKeys.msgInvalidMac:
      'Formato MAC inválido. Exemplo: C4:7C:8D:1A:2B:3C',
  TranslationKeys.msgRadarLockedMac:
      'Radar fixado em @mac. Caminhe devagar para captar sinal.',
  TranslationKeys.msgGattConnecting: 'Conectando via GATT a @mac…',
  TranslationKeys.msgGattActive:
      'Rastreio direto GATT ativo (lendo RSSI ao vivo).',
  TranslationKeys.msgGattFailed:
      'Não foi possível conectar via GATT. Se estiver longe, use o scan BLE normal.',
  TranslationKeys.msgVibratingTry: 'Tentando fazer a pulseira vibrar…',
  TranslationKeys.msgVibrationSent: 'Alerta de vibração enviado à pulseira!',
  TranslationKeys.msgAlertNotificationSent:
      'Notificação de busca enviada (se estiver pareada).',
  TranslationKeys.msgVibrationUnsupported:
      'Este modelo exige o app oficial para vibrar; use o radar RSSI para encontrá-la.',
  TranslationKeys.msgVibrationFailed:
      'Não foi possível enviar alerta de vibração (pode estar fora de alcance ou exigir Zepp/Mi Fitness).',
};
