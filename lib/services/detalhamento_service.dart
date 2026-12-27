import 'dart:math';

class ResultadosDetalhamento {
  // Comprimento de ancoragem
  final double alpha;
  final double alpha5;
  final double eta1;
  final double eta2;
  final double fbdMPa;
  final double lbCm;
  final double lbNecCm; // lb,nec * α5
  final double lbMinCm;
  final double rMais55PhiCm; // Rφ
  final double lbeCm;
  final double lbnCm;
  final double lbiCm;

  // Ganchos
  final double raioDobramentoCm; // r
  final double gancho90Cm; // g
  final double descontoDobra90Cm; // d90

  // Traspasse
  final double alpha0t;
  final double l0tCm;
  final double l0cCm;
  final double l0tMinCm;
  final double l0cMinCm;

  const ResultadosDetalhamento({
    required this.alpha,
    required this.alpha5,
    required this.eta1,
    required this.eta2,
    required this.fbdMPa,
    required this.lbCm,
    required this.lbNecCm,
    required this.lbMinCm,
    required this.rMais55PhiCm,
    required this.lbeCm,
    required this.lbnCm,
    required this.lbiCm,
    required this.raioDobramentoCm,
    required this.gancho90Cm,
    required this.descontoDobra90Cm,
    required this.alpha0t,
    required this.l0tCm,
    required this.l0cCm,
    required this.l0tMinCm,
    required this.l0cMinCm,
  });
}

class DetalhamentoService {
  static const List<String> opcoesTipoAncoragem = [
    'Reta',
    'Com gancho',
  ];

  static const List<String> opcoesCondicoesConcretagem = [
    'Boa aderência',
    'Má aderência',
  ];

  static const List<String> opcoesPorcentagemEmendadas = [
    '≤ 20',
    '25',
    '33',
    '50',
    '> 50',
  ];

  static double _calcularEta1(double fykMPa) {
    final fykRound = fykMPa.round();
    if (fykRound == 240 || fykRound == 250) return 1.0;
    if (fykRound == 320 || fykRound == 400) return 1.8;
    return 2.25;
  }

  static double _calcularAlpha0t(String porcentagem) {
    switch (porcentagem) {
      case '≤ 20':
        return 1.2;
      case '25':
        return 1.4;
      case '33':
        return 1.6;
      case '50':
        return 1.8;
      case '> 50':
        return 2.0;
      default:
        return 1.2;
    }
  }

  static ResultadosDetalhamento calcular({
    // Entradas da aba Detalhamento
    required double phiAncoMm,
    required String tipoAncoragem, // "Reta" ou "Com gancho"
    required String condicaoConcretagem, // "Boa aderência" ou "Má aderência"
    required double pressaoTransversalMPa, // p
    required double beta, // As Calculado / As Efetivo
    required String porcentagemEmendadas, // "≤ 20", "25", "33", "50", "> 50"
    // Dados vindos de Materiais
    required double fykMPa,
    required double fydMPa,
    required double fctdMPa,
  }) {
    final double phiCm = phiAncoMm / 10.0;
    final double betaValidado = beta.clamp(0.0, 1.0).toDouble();
    final double pressaoValidada = max(0.0, pressaoTransversalMPa);

    // 1. Coeficientes de ancoragem
    final double alpha = tipoAncoragem == 'Com gancho' ? 0.7 : 1.0;
    final double alpha5Calc = 1.0 - 0.04 * pressaoValidada;
    final double alpha5 = alpha5Calc.clamp(0.7, 1.0).toDouble();

    final double eta1 = _calcularEta1(fykMPa);
    final double eta2 = condicaoConcretagem == 'Boa aderência' ? 1.0 : 0.7;
    // Sem redução adicional por diâmetro (eta3 = 1.0) na formulação atual.
    const double eta3 = 1.0;

    // 2. Resistência de aderência e comprimentos
    final double fbdMPa = eta1 * eta2 * eta3 * fctdMPa;

    final double lbCm =
        fbdMPa > 0 ? (phiCm * fydMPa) / (4.0 * fbdMPa) : 0.0;

    final double lbNecBaseCm = alpha * lbCm * betaValidado;
    final double lbNecCm = lbNecBaseCm * alpha5;

    final double lbMinCm = max(0.3 * lbCm, max(10.0 * phiCm, 10.0));

    final double rCm = phiAncoMm <= 16.0 ? 2.5 * phiCm : 4.0 * phiCm;
    final double rMais55PhiCm = max(6.0, rCm + 5.5 * phiCm);

    final double gCm = 9.0 * phiCm + rCm;
    final double lbiCm = 10.0 * phiCm;
    final double lbeCm = max(25.0 * phiCm, max(lbMinCm, lbNecCm));

    final double fbdMaAderencia = eta1 * 0.7 * eta3 * fctdMPa;
    final double lbnCm =
        fbdMaAderencia > 0 ? (phiCm * fydMPa) / (4.0 * fbdMaAderencia) : 0.0;

    // 3. Ganchos (90°)
    final double d90Cm =
        (rCm + phiCm / 2.0) * (pi / 2.0) - 2.0 * (rCm - phiCm);

    // 4. Traspasse (emendas)
    final double alpha0t = _calcularAlpha0t(porcentagemEmendadas);
    final double l0tCm = max(alpha0t * lbNecBaseCm, 0.0);
    final double l0cCm = max(lbCm * betaValidado, 0.0);

    final double l0tMinCm =
        max(0.3 * alpha0t * lbCm, max(15.0 * phiCm, 20.0));
    final double l0cMinCm = max(0.6 * lbCm, max(15.0 * phiCm, 20.0));

    return ResultadosDetalhamento(
      alpha: alpha,
      alpha5: alpha5,
      eta1: eta1,
      eta2: eta2,
      fbdMPa: fbdMPa,
      lbCm: lbCm,
      lbNecCm: lbNecCm,
      lbMinCm: lbMinCm,
      rMais55PhiCm: rMais55PhiCm,
      lbeCm: lbeCm,
      lbnCm: lbnCm,
      lbiCm: lbiCm,
      raioDobramentoCm: rCm,
      gancho90Cm: gCm,
      descontoDobra90Cm: d90Cm,
      alpha0t: alpha0t,
      l0tCm: l0tCm,
      l0cCm: l0cCm,
      l0tMinCm: l0tMinCm,
      l0cMinCm: l0cMinCm,
    );
  }
}