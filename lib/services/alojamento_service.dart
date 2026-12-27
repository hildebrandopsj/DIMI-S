import 'dart:math';

class Brita {
  final String rotulo;
  final double dagMm; // dimensão característica máxima do agregado graúdo (mm)
  const Brita(this.rotulo, this.dagMm);
}

class CamadaAlojamento {
  final int camada; // 1..7
  final int qtd;
  final double phiMm;
  final double xCm;
  final double yCm; // Para inferior: y_p; para superior: h - y_n
  final double yInternoCm; // y_p ou y_n medido a partir da face mais próxima
  final double shCamMm;
  final double acrCm2;
  final double asCm2;

  const CamadaAlojamento({
    required this.camada,
    required this.qtd,
    required this.phiMm,
    required this.xCm,
    required this.yCm,
    required this.yInternoCm,
    required this.shCamMm,
    required this.acrCm2,
    required this.asCm2,
  });
}

class ResultadosAlojamento {
  // Espaçamentos mínimos (mm)
  final double svMm;
  final double shMm;
  final double shVibMm;

  // Baricentro e áreas totais
  final double as1RealCm2;
  final double ycgPCm;
  final double acrTotalPosCm2;
  final double as2RealCm2;
  final double ycgNCm;
  final double acrTotalNegCm2;

  // Extremos das camadas ativas (cm)
  final double? ypMinCm;
  final double? ypMaxCm;
  final double? ynMinCm;
  final double? ynMaxCm;

  // Tabelas completas (7 camadas) e ativas (qtd > 0)
  final List<CamadaAlojamento> camadasInf;
  final List<CamadaAlojamento> camadasSup;
  final List<CamadaAlojamento> camadasInfAtivas;
  final List<CamadaAlojamento> camadasSupAtivas;

  // Verificação da camada selecionada (Inferior)
  final double shInfCamMm;
  final String verifInf;

  // Verificação da camada selecionada (Superior)
  final double shSupCamMm;
  final String verifSupVib;

  const ResultadosAlojamento({
    required this.svMm,
    required this.shMm,
    required this.shVibMm,
    required this.as1RealCm2,
    required this.ycgPCm,
    required this.acrTotalPosCm2,
    required this.as2RealCm2,
    required this.ycgNCm,
    required this.acrTotalNegCm2,
    required this.ypMinCm,
    required this.ypMaxCm,
    required this.ynMinCm,
    required this.ynMaxCm,
    required this.camadasInf,
    required this.camadasSup,
    required this.camadasInfAtivas,
    required this.camadasSupAtivas,
    required this.shInfCamMm,
    required this.verifInf,
    required this.shSupCamMm,
    required this.verifSupVib,
  });
}

class AlojamentoService {
  static const List<double> opcoesVibradorMm = [
    25, 32, 35, 38, 45, 50, 55, 60, 65, 75,
  ];

  static const List<Brita> opcoesBrita = [
    Brita('Brita 0 (9,5 mm)', 9.5),
    Brita('Brita 1 (19 mm)', 19.0),
    Brita('Brita 2 (25 mm)', 25.0),
    Brita('Brita 3 (50 mm)', 50.0),
  ];

  static double _phiMaxAtivo(List<double> phiList, List<int> qtdList) {
    double maxPhi = 0.0;
    final int n = min(phiList.length, qtdList.length);
    for (int i = 0; i < n; i++) {
      if (qtdList[i] > 0 && phiList[i] > maxPhi) {
        maxPhi = phiList[i];
      }
    }
    return maxPhi;
  }

  static _GrupoCalculado _calcularGrupo({
    required List<double> phiMmList,
    required List<int> qtdList,
    required double bwCm,
    required double hCm,
    required double cCm,
    required double phiTCm,
    required double svCm,
    required int numRamos,
    required bool isSuperior,
  }) {
    final List<CamadaAlojamento> camadas = [];
    double asTotalCm2 = 0.0;
    double sTotalCm3 = 0.0;
    double acrTotalCm2 = 0.0;
    double yAnteriorCm = 0.0;
    double phiAnteriorCm = 0.0;
    bool temAnteriorAtiva = false;
    int somaQtd = 0;

    final double bsBaseCm = bwCm - 2.0 * phiTCm - 2.0 * cCm;
    final int ramosInternos = max(0, numRamos - 2);

    for (int i = 0; i < 7; i++) {
      final int q = i < qtdList.length ? max(0, qtdList[i]) : 0;
      final double phiMm = i < phiMmList.length ? max(0.0, phiMmList[i]) : 0.0;
      final double phiCm = phiMm / 10.0;

      // Área da camada (cm²)
      final double asCm2 = q * 0.25 * phiCm * phiCm * pi;
      asTotalCm2 += asCm2;
      somaQtd += q;

      // Posição y interna (cm) — ignora camadas vazias (q == 0)
      double yInternoCm;
      if (q == 0) {
        yInternoCm = 0.0;
      } else if (!temAnteriorAtiva) {
        yInternoCm = cCm + phiTCm + 0.5 * phiCm;
      } else {
        yInternoCm = yAnteriorCm + 0.5 * phiAnteriorCm + 0.5 * phiCm + svCm;
      }

      sTotalCm3 += asCm2 * yInternoCm;

      // Posição x (cm)
      final double xCm =
          q == 0 ? 0.0 : (0.5 * bwCm - cCm - phiTCm - 0.5 * phiCm);

      // Espaçamento horizontal na camada (cm)
      double shCamCm;
      if (q == 0) {
        shCamCm = 0.0;
      } else if (q == 1) {
        shCamCm = bwCm;
      } else {
        shCamCm = (bsBaseCm - phiCm * q - ramosInternos * phiTCm) / (q - 1);
      }

      // Largura b_cam da área de envolvimento (cm), limitada a bwCm
      double bCamCm;
      if (q == 0) {
        bCamCm = 0.0;
      } else if (q == 1) {
        final calc = cCm + phiTCm + 0.5 * phiCm + 7.5 * phiCm;
        bCamCm = bwCm > 0 ? min(bwCm, calc) : calc;
      } else if (shCamCm <= 15.0 * phiCm) {
        bCamCm = bwCm;
      } else {
        final calc = 2.0 * (cCm + phiTCm + 0.5 * phiCm + 7.5 * phiCm) +
            (15.0 * phiCm) * (q - 2);
        bCamCm = bwCm > 0 ? min(bwCm, calc) : calc;
      }
      bCamCm = max(0.0, bCamCm);

      // Altura h_cam da área de envolvimento (cm), limitada a hCm
      final int qProx = (i + 1 < qtdList.length) ? qtdList[i + 1] : 0;
      final int q2 = (qtdList.length > 1) ? qtdList[1] : 0;
      double hCamCm;
      if (q == 0) {
        hCamCm = 0.0;
      } else if (i == 0 && q2 == 0) {
        hCamCm = cCm + phiTCm + 0.5 * phiCm + 7.5 * phiCm;
      } else if (i == 0 && q2 > 0) {
        hCamCm = cCm + phiTCm + phiCm + 0.5 * svCm;
      } else if (i == 6) {
        hCamCm = 0.5 * svCm + 0.5 * phiCm + 7.5 * phiCm;
      } else if (qProx > 0) {
        hCamCm = svCm + phiCm;
      } else {
        hCamCm = 0.5 * svCm + 0.5 * phiCm + 7.5 * phiCm;
      }
      if (hCm > 0) {
        hCamCm = min(hCm, hCamCm);
      }
      hCamCm = max(0.0, hCamCm);

      final double acrCm2 = bCamCm * hCamCm;
      acrTotalCm2 += acrCm2;

      final double yTabelaCm =
          isSuperior ? (q == 0 ? 0.0 : hCm - yInternoCm) : yInternoCm;

      camadas.add(
        CamadaAlojamento(
          camada: i + 1,
          qtd: q,
          phiMm: phiMm,
          xCm: xCm,
          yCm: yTabelaCm,
          yInternoCm: yInternoCm,
          shCamMm: shCamCm * 10.0,
          acrCm2: acrCm2,
          asCm2: asCm2,
        ),
      );

      // Só atualiza referência da camada anterior quando a camada atual for ativa
      if (q > 0) {
        yAnteriorCm = yInternoCm;
        phiAnteriorCm = phiCm;
        temAnteriorAtiva = true;
      }
    }

    final double ycgCm =
        (somaQtd == 0 || asTotalCm2 == 0) ? 0.0 : sTotalCm3 / asTotalCm2;

    final ativas = camadas.where((c) => c.qtd > 0).toList();
    final double? yMin =
        ativas.isEmpty ? null : ativas.map((c) => c.yInternoCm).reduce(min);
    final double? yMax =
        ativas.isEmpty ? null : ativas.map((c) => c.yInternoCm).reduce(max);

    return _GrupoCalculado(
      camadas: camadas,
      ativas: ativas,
      asTotalCm2: asTotalCm2,
      ycgCm: ycgCm,
      acrTotalCm2: acrTotalCm2,
      yMinCm: yMin,
      yMaxCm: yMax,
    );
  }

  static ResultadosAlojamento calcular({
    // Entradas da aba Alojamento
    required double vibradorMm,
    required Brita brita,
    int? camadaInfSelecionada,
    int? camadaSupSelecionada,
    // Dados da aba Arranjo (7 camadas)
    required List<double> phiP,
    required List<int> qtdP,
    required List<double> phiN,
    required List<int> qtdN,
    // Dados da aba Seção / Cortante
    required double bwCm,
    required double hCm,
    required double cCm,
    double phiTMm = 6.3,
    int numRamos = 2,
  }) {
    final double phiMaxGlobal = max(
      _phiMaxAtivo(phiP, qtdP),
      _phiMaxAtivo(phiN, qtdN),
    );

    // Espaçamentos mínimos (mm)
    final double svMm = max(0.5 * brita.dagMm, max(phiMaxGlobal, 20.0));
    final double shMm = max(1.2 * brita.dagMm, max(phiMaxGlobal, 20.0));
    final double shVibMm = vibradorMm + 20.0;

    final double svCm = svMm / 10.0;
    final double phiTCm = phiTMm / 10.0;

    final inf = _calcularGrupo(
      phiMmList: phiP,
      qtdList: qtdP,
      bwCm: bwCm,
      hCm: hCm,
      cCm: cCm,
      phiTCm: phiTCm,
      svCm: svCm,
      numRamos: numRamos,
      isSuperior: false,
    );

    final sup = _calcularGrupo(
      phiMmList: phiN,
      qtdList: qtdN,
      bwCm: bwCm,
      hCm: hCm,
      cCm: cCm,
      phiTCm: phiTCm,
      svCm: svCm,
      numRamos: numRamos,
      isSuperior: true,
    );

    // Verificação inferior
    double shInfCamMm = 0.0;
    String verifInf = '-';
    if (inf.ativas.isNotEmpty) {
      final selInf = inf.ativas.firstWhere(
        (c) => c.camada == camadaInfSelecionada,
        orElse: () => inf.ativas.first,
      );
      shInfCamMm = selInf.shCamMm;
      verifInf = shMm > shInfCamMm
          ? 'Espaçamento insuficiente'
          : 'Espaçamento adequado';
    }

    // Verificação superior (passagem do vibrador)
    double shSupCamMm = 0.0;
    String verifSupVib = '-';
    if (sup.ativas.isNotEmpty) {
      final selSup = sup.ativas.firstWhere(
        (c) => c.camada == camadaSupSelecionada,
        orElse: () => sup.ativas.first,
      );
      shSupCamMm = selSup.shCamMm;
      verifSupVib = shSupCamMm < shVibMm
          ? 'Espaçamento insuficiente'
          : 'Espaçamento adequado';
    }

    return ResultadosAlojamento(
      svMm: svMm,
      shMm: shMm,
      shVibMm: shVibMm,
      as1RealCm2: inf.asTotalCm2,
      ycgPCm: inf.ycgCm,
      acrTotalPosCm2: inf.acrTotalCm2,
      as2RealCm2: sup.asTotalCm2,
      ycgNCm: sup.ycgCm,
      acrTotalNegCm2: sup.acrTotalCm2,
      ypMinCm: inf.yMinCm,
      ypMaxCm: inf.yMaxCm,
      ynMinCm: sup.yMinCm,
      ynMaxCm: sup.yMaxCm,
      camadasInf: inf.camadas,
      camadasSup: sup.camadas,
      camadasInfAtivas: inf.ativas,
      camadasSupAtivas: sup.ativas,
      shInfCamMm: shInfCamMm,
      verifInf: verifInf,
      shSupCamMm: shSupCamMm,
      verifSupVib: verifSupVib,
    );
  }
}

class _GrupoCalculado {
  final List<CamadaAlojamento> camadas;
  final List<CamadaAlojamento> ativas;
  final double asTotalCm2;
  final double ycgCm;
  final double acrTotalCm2;
  final double? yMinCm;
  final double? yMaxCm;

  const _GrupoCalculado({
    required this.camadas,
    required this.ativas,
    required this.asTotalCm2,
    required this.ycgCm,
    required this.acrTotalCm2,
    required this.yMinCm,
    required this.yMaxCm,
  });
}