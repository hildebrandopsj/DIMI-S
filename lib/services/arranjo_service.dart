import 'dart:math';

class ResultadosArranjo {
  final List<double> phiP; // Bitolas inferiores (mm) - 7 camadas
  final List<int> qtdP; // Quantidades inferiores - 7 camadas
  final List<double> phiN; // Bitolas superiores (mm) - 7 camadas
  final List<int> qtdN; // Quantidades superiores - 7 camadas

  final double phiL; // φl da primeira camada inferior ativa (mm)
  final double phiMaxP; // max(φp) entre camadas ativas (mm)
  final double phiMaxN; // max(φn) entre camadas ativas (mm)

  final double asInfCm2; // Área total inferior (cm²)
  final double asSupCm2; // Área total superior (cm²)

  const ResultadosArranjo({
    required this.phiP,
    required this.qtdP,
    required this.phiN,
    required this.qtdN,
    required this.phiL,
    required this.phiMaxP,
    required this.phiMaxN,
    required this.asInfCm2,
    required this.asSupCm2,
  });
}

class ArranjoService {
  static double _areaBarrasCm2(List<double> phiMm, List<int> qtd) {
    double area = 0.0;
    final int n = min(phiMm.length, qtd.length);
    for (int i = 0; i < n; i++) {
      final int q = max(0, qtd[i]);
      final double dCm = max(0.0, phiMm[i]) / 10.0;
      area += q * (pi * dCm * dCm) / 4.0;
    }
    return area;
  }

  static double _phiMaxAtivo(List<double> phiMm, List<int> qtd) {
    double maxPhi = 0.0;
    final int n = min(phiMm.length, qtd.length);
    for (int i = 0; i < n; i++) {
      if (qtd[i] > 0 && phiMm[i] > maxPhi) {
        maxPhi = phiMm[i];
      }
    }
    return maxPhi;
  }

  static double _primeiraBitolaAtiva(List<double> phiMm, List<int> qtd) {
    final int n = min(phiMm.length, qtd.length);
    for (int i = 0; i < n; i++) {
      if (qtd[i] > 0 && phiMm[i] > 0) {
        return phiMm[i];
      }
    }
    return 0.0;
  }

  static ResultadosArranjo calcular({
    required List<double> phiP,
    required List<int> qtdP,
    required List<double> phiN,
    required List<int> qtdN,
  }) {
    final phiL = _primeiraBitolaAtiva(phiP, qtdP);
    final phiMaxP = _phiMaxAtivo(phiP, qtdP);
    final phiMaxN = _phiMaxAtivo(phiN, qtdN);

    return ResultadosArranjo(
      phiP: List.unmodifiable(phiP),
      qtdP: List.unmodifiable(qtdP),
      phiN: List.unmodifiable(phiN),
      qtdN: List.unmodifiable(qtdN),
      phiL: phiL,
      phiMaxP: phiMaxP,
      phiMaxN: phiMaxN,
      asInfCm2: _areaBarrasCm2(phiP, qtdP),
      asSupCm2: _areaBarrasCm2(phiN, qtdN),
    );
  }
}