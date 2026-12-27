import 'dart:math';

class ResultadosFadiga {
  // Propriedades da seção no Estádio II
  final double x2Cm;
  final double z2Cm;
  final double i2Cm4;
  final String classificacaoSecao; // sc

  // Tensões normais nas armaduras longitudinais (MPa)
  final double sigmaSMaxLongMPa;
  final double sigmaSMinLongMPa;
  final double deltaSigmaSLongMPa;
  final double deltaFsdFadLongMPa;
  final String verificacaoLong; // "OK" / "Reprovada"

  // Tensões nas armaduras transversais
  final double vcFadKN;
  final double thetaCorrGraus;
  final double vswMaxKN;
  final double vswMinKN;
  final double sigmaSMaxTransMPa;
  final double sigmaSMinTransMPa;
  final double deltaSigmaSTransMPa;
  final double deltaFsdFadTransMPa;
  final String verificacaoTrans; // "OK" / "Reprovada"

  const ResultadosFadiga({
    required this.x2Cm,
    required this.z2Cm,
    required this.i2Cm4,
    required this.classificacaoSecao,
    required this.sigmaSMaxLongMPa,
    required this.sigmaSMinLongMPa,
    required this.deltaSigmaSLongMPa,
    required this.deltaFsdFadLongMPa,
    required this.verificacaoLong,
    required this.vcFadKN,
    required this.thetaCorrGraus,
    required this.vswMaxKN,
    required this.vswMinKN,
    required this.sigmaSMaxTransMPa,
    required this.sigmaSMinTransMPa,
    required this.deltaSigmaSTransMPa,
    required this.deltaFsdFadTransMPa,
    required this.verificacaoTrans,
  });
}

class FadigaService {
  static ResultadosFadiga calcular({
    // Entradas da aba Fadiga
    required double mFadMaxKNm,
    required double mFadMinKNm,
    required double alphaE,
    required double vFadMaxKN,
    required double vFadMinKN,
    // Dados de Materiais
    required double fydMPa,
    // Dados de Seção
    required String geo, // "Seção Retangular", "Seção Tê", "Seção Tê Invertido", "Seção I"
    required double bwCm,
    required double bfCm,
    required double hfCm,
    required double dCm,
    // Dados de Cortante
    required int modeloCalculo, // 1 ou 2
    required double thetaGraus,
    required double vc1KN,
    // Dados de Armaduras
    required double asTracionadaCm2, // As (cm²)
    required double aswTransCm2PorM, // Asd,t (cm²/m)
    double deltaFsdFadLongMPa = 85.0,
    double deltaFsdFadTransMPa = 85.0,
  }) {
    // 1. Propriedades da seção no Estádio II
    double x2Cm = 0.0;
    double i2Cm4 = 0.0;
    double z2Cm = 0.0;
    String sc = 'Seção Retangular';

    final bool isMesaComprimida =
        (geo == 'Seção Tê' && mFadMaxKNm > 0) ||
        (geo == 'Seção Tê Invertido' && mFadMaxKNm < 0) ||
        (geo == 'Seção I' && mFadMaxKNm != 0);

    if (isMesaComprimida && bfCm > 0) {
      double a = 0.5 * bfCm;
      double b = alphaE * asTracionadaCm2;
      double c = -alphaE * asTracionadaCm2 * dCm;
      double delta = max(0.0, b * b - 4.0 * a * c);
      x2Cm = a > 0 ? (-b + sqrt(delta)) / (2.0 * a) : 0.0;
      i2Cm4 = (bfCm * pow(x2Cm, 3)) / 3.0 +
          alphaE * asTracionadaCm2 * pow(dCm - x2Cm, 2);

      if (x2Cm > hfCm && bwCm > 0) {
        a = 0.5 * bwCm;
        b = alphaE * asTracionadaCm2 + (bfCm - bwCm) * hfCm;
        c = -((bfCm - bwCm) * hfCm * hfCm / 2.0 +
            alphaE * asTracionadaCm2 * dCm);
        delta = max(0.0, b * b - 4.0 * a * c);
        x2Cm = (-b + sqrt(delta)) / (2.0 * a);
        i2Cm4 = (bfCm * pow(x2Cm, 3)) / 3.0 -
            ((bfCm - bwCm) * pow(x2Cm - hfCm, 3)) / 3.0 +
            alphaE * asTracionadaCm2 * pow(dCm - x2Cm, 2);

        final numY = (bfCm * x2Cm * x2Cm) / 3.0 -
            ((bfCm - bwCm) * pow(x2Cm - hfCm, 3)) / (3.0 * x2Cm);
        final denY = (bfCm * x2Cm) / 2.0 -
            ((bfCm - bwCm) * pow(x2Cm - hfCm, 2)) / (2.0 * x2Cm);
        final y = denY.abs() > 1e-9 ? numY / denY : (2.0 / 3.0) * x2Cm;
        z2Cm = dCm - x2Cm + y;
        sc = 'Seção Tê Verdadeira';
      } else {
        final y = x2Cm * (2.0 / 3.0);
        z2Cm = dCm - x2Cm + y;
        sc = 'Seção Tê Falsa';
      }
    } else {
      final a = 0.5 * bwCm;
      final b = alphaE * asTracionadaCm2;
      final c = -alphaE * asTracionadaCm2 * dCm;
      final delta = max(0.0, b * b - 4.0 * a * c);
      x2Cm = a > 0 ? (-b + sqrt(delta)) / (2.0 * a) : 0.0;
      i2Cm4 = (bwCm * pow(x2Cm, 3)) / 3.0 +
          alphaE * asTracionadaCm2 * pow(dCm - x2Cm, 2);
      final y = x2Cm * (2.0 / 3.0);
      z2Cm = dCm - x2Cm + y;
      sc = 'Seção Retangular';
    }

    // 2. Tensões normais nas armaduras longitudinais
    final double denomLong = z2Cm * asTracionadaCm2;
    final double sigmaSMaxLongCalc =
        denomLong > 0 ? (mFadMaxKNm.abs() * 1000.0) / denomLong : 0.0;
    final double sigmaSMinLongCalc =
        denomLong > 0 ? (mFadMinKNm.abs() * 1000.0) / denomLong : 0.0;

    final double sigmaSMaxLongMPa = min(sigmaSMaxLongCalc, fydMPa);
    final double sigmaSMinLongMPa = min(sigmaSMinLongCalc, fydMPa);
    final double deltaSigmaSLongMPa = sigmaSMaxLongMPa - sigmaSMinLongMPa;
    final String verificacaoLong =
        deltaSigmaSLongMPa.abs() < deltaFsdFadLongMPa ? 'OK' : 'Reprovada';

    // 3. Tensões nas armaduras transversais
    final double vcFadKN = vc1KN * 0.5;
    final double thetaRad = thetaGraus * pi / 180.0;
    final double thetaCorrRad = modeloCalculo == 1
        ? thetaRad
        : atan(sqrt(max(0.0, tan(thetaRad))));
    final double thetaCorrGraus = thetaCorrRad * 180.0 / pi;
    final double cotThetaCorr =
        tan(thetaCorrRad).abs() > 1e-9 ? 1.0 / tan(thetaCorrRad) : 0.0;

    final double vswMaxKN = max(0.0, vFadMaxKN.abs() - vcFadKN);
    final double vswMinKN = max(0.0, vFadMinKN.abs() - vcFadKN);

    // Asw em cm²/m -> /100 para cm²/cm; kN/cm² -> *10 para MPa => fator 1000
    final double denomTrans = 0.9 * dCm * aswTransCm2PorM * cotThetaCorr;
    final double sigmaSMaxTransMPa =
        denomTrans > 0 ? (vswMaxKN * 1000.0) / denomTrans : 0.0;
    final double sigmaSMinTransMPa =
        denomTrans > 0 ? (vswMinKN * 1000.0) / denomTrans : 0.0;
    final double deltaSigmaSTransMPa = sigmaSMaxTransMPa - sigmaSMinTransMPa;
    final String verificacaoTrans =
        deltaSigmaSTransMPa.abs() < deltaFsdFadTransMPa ? 'OK' : 'Reprovada';

    return ResultadosFadiga(
      x2Cm: x2Cm,
      z2Cm: z2Cm,
      i2Cm4: i2Cm4,
      classificacaoSecao: sc,
      sigmaSMaxLongMPa: sigmaSMaxLongMPa,
      sigmaSMinLongMPa: sigmaSMinLongMPa,
      deltaSigmaSLongMPa: deltaSigmaSLongMPa,
      deltaFsdFadLongMPa: deltaFsdFadLongMPa,
      verificacaoLong: verificacaoLong,
      vcFadKN: vcFadKN,
      thetaCorrGraus: thetaCorrGraus,
      vswMaxKN: vswMaxKN,
      vswMinKN: vswMinKN,
      sigmaSMaxTransMPa: sigmaSMaxTransMPa,
      sigmaSMinTransMPa: sigmaSMinTransMPa,
      deltaSigmaSTransMPa: deltaSigmaSTransMPa,
      deltaFsdFadTransMPa: deltaFsdFadTransMPa,
      verificacaoTrans: verificacaoTrans,
    );
  }
}