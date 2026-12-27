import 'dart:math';

enum TipoAgregado {
  basalto('Basalto ou diabásio', 1.2),
  granito('Granito e gnaisse', 1.0),
  calcario('Calcário', 0.9),
  arenito('Arenito', 0.7);

  final String rotulo;
  final double alphaE;
  const TipoAgregado(this.rotulo, this.alphaE);
}

enum ClasseAco {
  ca25('CA25', 250.0),
  ca50('CA50', 500.0),
  ca60('CA60', 600.0);

  final String rotulo;
  final double valorMPa;
  const ClasseAco(this.rotulo, this.valorMPa);
}

class Bitola {
  final String rotulo;
  final double diametroMm;
  const Bitola(this.rotulo, this.diametroMm);
}

class ResultadosMateriais {
  final double fcd;
  final double alphaV2;
  final double fcd1;
  final double fcd2;
  final double fcd3;
  final double fctm;
  final double fctkInf;
  final double fctkSup;
  final double fctd;
  final double alphaI;
  final double eci;
  final double ecs;
  final double gc;
  final double etaC;
  final double epsC2; // ‰
  final double epsCu; // ‰
  final double alphaC;
  final double lambda;
  final double fyd;
  final double fywd;
  final double es;
  final double epsYd; // ‰
  final double rhoMin; // %
  final List<Bitola> bitolas;
  final List<Bitola> bitolasEstribo;

  const ResultadosMateriais({
    required this.fcd,
    required this.alphaV2,
    required this.fcd1,
    required this.fcd2,
    required this.fcd3,
    required this.fctm,
    required this.fctkInf,
    required this.fctkSup,
    required this.fctd,
    required this.alphaI,
    required this.eci,
    required this.ecs,
    required this.gc,
    required this.etaC,
    required this.epsC2,
    required this.epsCu,
    required this.alphaC,
    required this.lambda,
    required this.fyd,
    required this.fywd,
    required this.es,
    required this.epsYd,
    required this.rhoMin,
    required this.bitolas,
    required this.bitolasEstribo,
  });
}

class MateriaisService {
  static const List<int> opcoesFck = [
    20, 25, 30, 35, 40, 45, 50, 55, 60, 65, 70, 75, 80, 85, 90,
  ];

  static const List<Bitola> _bitolasCA60 = [
    Bitola('3,4 mm', 3.4),
    Bitola('3,8 mm', 3.8),
    Bitola('4,2 mm', 4.2),
    Bitola('4,5 mm', 4.5),
    Bitola('5 mm', 5.0),
    Bitola('5,6 mm', 5.6),
    Bitola('6 mm', 6.0),
    Bitola('7,1 mm', 7.1),
    Bitola('8 mm', 8.0),
    Bitola('9 mm', 9.0),
    Bitola('10 mm', 10.0),
    Bitola('Nenhuma', 0.0),
  ];

  static const List<Bitola> _bitolasPadrao = [
    Bitola('5 mm', 5.0),
    Bitola('6,3 mm', 6.3),
    Bitola('8 mm', 8.0),
    Bitola('10 mm', 10.0),
    Bitola('12,5 mm', 12.5),
    Bitola('16 mm', 16.0),
    Bitola('20 mm', 20.0),
    Bitola('25 mm', 25.0),
    Bitola('32 mm', 32.0),
    Bitola('Nenhuma', 0.0),
  ];

  static ResultadosMateriais calcular({
    required double gammaS,
    required double gammaC,
    required int fck,
    required TipoAgregado agregado,
    required ClasseAco acoFyk,
    required ClasseAco acoFywk,
  }) {
    final gS = gammaS > 0 ? gammaS : 1.15;
    final gC = gammaC > 0 ? gammaC : 1.4;
    final fckD = fck.toDouble();

    // Propriedades do Concreto
    final fcd = fckD / gC;
    final alphaV2 = 1.0 - (fckD / 250.0);
    final fcd1 = fcd * alphaV2 * 0.85;
    final fcd2 = fcd * alphaV2 * 0.6;
    final fcd3 = fcd * alphaV2 * 0.72;

    final fctm = fck <= 50
        ? 0.3 * pow(fckD, 2.0 / 3.0).toDouble()
        : 2.12 * log(1.0 + 0.1 * (fckD + 8.0));
    final fctkInf = 0.7 * fctm;
    final fctkSup = 1.3 * fctm;
    final fctd = fctkInf / gC;

    final alphaI = 0.8 + 0.2 * (fckD / 80.0);
    final eci = fck <= 50
        ? agregado.alphaE * 5600.0 * sqrt(fckD)
        : 21.5e3 * agregado.alphaE * pow((fckD / 10.0) + 1.25, 1.0 / 3.0).toDouble();
    final ecs = alphaI * eci;
    final gc = ecs / 2.4;
    final etaC = fck <= 40 ? 1.0 : pow(40.0 / fckD, 1.0 / 3.0).toDouble();

    // Parâmetros do diagrama retangular
    final lambda = fck <= 50 ? 0.8 : 0.8 - ((fckD - 50.0) / 400.0);
    final alphaC = fck <= 50 ? 0.85 : 0.85 * (1.0 - ((fckD - 50.0) / 200.0));
    final epsC2 = fck <= 50
        ? 2.0
        : 2.6 + 0.085 * pow(fckD - 50.0, 0.53).toDouble();
    final epsCu = fck <= 50
        ? 3.5
        : 2.6 + 35.0 * pow((90.0 - fckD) / 100.0, 4).toDouble();

    // Propriedades do Aço
    final fyd = acoFyk.valorMPa / gS;
    final fywd = acoFywk.valorMPa / gS;
    const es = 210000.0;
    final epsYd = (-fyd / es) * 1000.0;

    // Taxa mínima ρ (%)
    final rhoMin = _calcularRhoMin(fck);

    // Escolha de bitolas
    final bitolas = acoFyk.valorMPa == 600.0 ? _bitolasCA60 : _bitolasPadrao;

    return ResultadosMateriais(
      fcd: fcd,
      alphaV2: alphaV2,
      fcd1: fcd1,
      fcd2: fcd2,
      fcd3: fcd3,
      fctm: fctm,
      fctkInf: fctkInf,
      fctkSup: fctkSup,
      fctd: fctd,
      alphaI: alphaI,
      eci: eci,
      ecs: ecs,
      gc: gc,
      etaC: etaC,
      epsC2: epsC2,
      epsCu: epsCu,
      alphaC: alphaC,
      lambda: lambda,
      fyd: fyd,
      fywd: fywd,
      es: es,
      epsYd: epsYd,
      rhoMin: rhoMin,
      bitolas: bitolas,
      bitolasEstribo: _bitolasPadrao,
    );
  }

  static double _calcularRhoMin(int fck) {
    const tabela = {
      25: 0.15,
      30: 0.15,
      35: 0.164,
      40: 0.179,
      45: 0.194,
      50: 0.208,
      55: 0.21,
      60: 0.219,
      65: 0.226,
      70: 0.233,
      75: 0.239,
      80: 0.245,
      85: 0.251,
      90: 0.256,
    };
    return tabela[fck] ?? 0.15;
  }
}