import 'dart:math';

enum TipoElemento {
  viga('Viga'),
  laje('Laje');

  final String rotulo;
  const TipoElemento(this.rotulo);
}

enum TipoGeometria {
  retangular('Seção Retangular'),
  secaoT('Seção Tê'),
  secaoTInvertido('Seção Tê Invertido'),
  secaoI('Seção I');

  final String rotulo;
  const TipoGeometria(this.rotulo);
}

class ResultadosSecao {
  final double h09; // 0.9 * h (cm)
  final double ac; // cm²
  final double u; // cm
  final double ycg; // cm (a partir da face inferior)
  final double w0Sup; // cm³
  final double w0Inf; // cm³
  final double i0; // cm⁴

  const ResultadosSecao({
    required this.h09,
    required this.ac,
    required this.u,
    required this.ycg,
    required this.w0Sup,
    required this.w0Inf,
    required this.i0,
  });
}

class SecaoService {
  static ResultadosSecao calcular({
    required TipoGeometria geometria,
    required double bw, // cm
    required double h, // cm
    required double bf, // cm
    required double hf, // cm
  }) {
    final bwSafe = bw > 0 ? bw : 0.0;
    final hSafe = h > 0 ? h : 0.0;
    final bfSafe = bf > 0 ? bf : 0.0;
    final hfSafe = hf > 0 ? hf : 0.0;
    final h09 = 0.9 * hSafe;

    // Seção Tê (mesa superior)
    if (geometria == TipoGeometria.secaoT &&
        bfSafe > bwSafe &&
        hfSafe > 0 &&
        hfSafe < hSafe) {
      final hAlma = hSafe - hfSafe;
      final aMesa = bfSafe * hfSafe;
      final aAlma = bwSafe * hAlma;
      final ac = aMesa + aAlma;

      final yMesa = hAlma + (hfSafe / 2.0);
      final yAlma = hAlma / 2.0;
      final ycg = ac > 0 ? (aMesa * yMesa + aAlma * yAlma) / ac : 0.0;

      final iMesa =
          (bfSafe * pow(hfSafe, 3) / 12.0) + aMesa * pow(yMesa - ycg, 2);
      final iAlma =
          (bwSafe * pow(hAlma, 3) / 12.0) + aAlma * pow(yAlma - ycg, 2);
      final i0 = iMesa + iAlma;

      final u = 2.0 * (bfSafe + hSafe);
      final ySup = hSafe - ycg;
      final w0Sup = ySup > 0 ? i0 / ySup : 0.0;
      final w0Inf = ycg > 0 ? i0 / ycg : 0.0;

      return ResultadosSecao(
        h09: h09,
        ac: ac,
        u: u,
        ycg: ycg,
        w0Sup: w0Sup,
        w0Inf: w0Inf,
        i0: i0,
      );
    }

    // Seção Tê Invertido (mesa inferior)
    if (geometria == TipoGeometria.secaoTInvertido &&
        bfSafe > bwSafe &&
        hfSafe > 0 &&
        hfSafe < hSafe) {
      final hAlma = hSafe - hfSafe;
      final aMesa = bfSafe * hfSafe;
      final aAlma = bwSafe * hAlma;
      final ac = aMesa + aAlma;

      final yMesa = hfSafe / 2.0;
      final yAlma = hfSafe + (hAlma / 2.0);
      final ycg = ac > 0 ? (aMesa * yMesa + aAlma * yAlma) / ac : 0.0;

      final iMesa =
          (bfSafe * pow(hfSafe, 3) / 12.0) + aMesa * pow(yMesa - ycg, 2);
      final iAlma =
          (bwSafe * pow(hAlma, 3) / 12.0) + aAlma * pow(yAlma - ycg, 2);
      final i0 = iMesa + iAlma;

      final u = 2.0 * (bfSafe + hSafe);
      final ySup = hSafe - ycg;
      final w0Sup = ySup > 0 ? i0 / ySup : 0.0;
      final w0Inf = ycg > 0 ? i0 / ycg : 0.0;

      return ResultadosSecao(
        h09: h09,
        ac: ac,
        u: u,
        ycg: ycg,
        w0Sup: w0Sup,
        w0Inf: w0Inf,
        i0: i0,
      );
    }

    // Seção I (simétrica: duas mesas iguais bf x hf)
    if (geometria == TipoGeometria.secaoI &&
        bfSafe > bwSafe &&
        hfSafe > 0 &&
        2.0 * hfSafe < hSafe) {
      final hAlma = hSafe - 2.0 * hfSafe;
      final ac = (2.0 * bfSafe * hfSafe) + (bwSafe * hAlma);
      final ycg = hSafe / 2.0;

      final i0 =
          (bfSafe * pow(hSafe, 3) - (bfSafe - bwSafe) * pow(hAlma, 3)) / 12.0;

      // Perímetro externo da Seção I
      final u = 2.0 * (2.0 * bfSafe - bwSafe + hSafe);
      final w0 = ycg > 0 ? i0 / ycg : 0.0;

      return ResultadosSecao(
        h09: h09,
        ac: ac,
        u: u,
        ycg: ycg,
        w0Sup: w0,
        w0Inf: w0,
        i0: i0,
      );
    }

    // Seção Retangular
    final ac = bwSafe * hSafe;
    final u = 2.0 * (bwSafe + hSafe);
    final ycg = hSafe / 2.0;
    final i0 = bwSafe * pow(hSafe, 3) / 12.0;
    final w0 = ycg > 0 ? i0 / ycg : 0.0;

    return ResultadosSecao(
      h09: h09,
      ac: ac,
      u: u,
      ycg: ycg,
      w0Sup: w0,
      w0Inf: w0,
      i0: i0,
    );
  }
}