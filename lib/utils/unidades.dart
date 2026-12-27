enum UnidadeTensao {
  mpa('MPa', 1.0),
  kncm2('kN/cm²', 0.1),
  kgfcm2('kgf/cm²', 10.1971621),
  knm2('kN/m²', 1000.0),
  gpa('GPa', 0.001);

  final String rotulo;
  final double fatorDeMPa; // 1 MPa * fator = unidade alvo
  const UnidadeTensao(this.rotulo, this.fatorDeMPa);

  double converterDeMPa(double valorMPa) => valorMPa * fatorDeMPa;
  double converterParaMPa(double valor) => valor / fatorDeMPa;
}

enum UnidadeDeformacao {
  porMil('‰', 1.0),
  porCento('%', 0.1),
  adimensional('mm/mm', 0.001);

  final String rotulo;
  final double fatorDePorMil;
  const UnidadeDeformacao(this.rotulo, this.fatorDePorMil);

  double converterDePorMil(double valorPorMil) => valorPorMil * fatorDePorMil;
}

enum UnidadeTaxa {
  porCento('%', 1.0),
  porMil('‰', 10.0),
  decimal('adim.', 0.01);

  final String rotulo;
  final double fatorDePorCento;
  const UnidadeTaxa(this.rotulo, this.fatorDePorCento);

  double converterDePorCento(double valorPorCento) =>
      valorPorCento * fatorDePorCento;
}

enum UnidadeComprimento {
  cm('cm', 1.0),
  m('m', 0.01),
  mm('mm', 10.0);

  final String rotulo;
  final double fatorDeCm; // 1 cm * fator = unidade alvo
  const UnidadeComprimento(this.rotulo, this.fatorDeCm);

  double converterDeCm(double valorCm) => valorCm * fatorDeCm;
  double converterParaCm(double valor) => valor / fatorDeCm;
}

enum UnidadeArea {
  cm2('cm²', 1.0),
  m2('m²', 1e-4),
  mm2('mm²', 100.0);

  final String rotulo;
  final double fatorDeCm2;
  const UnidadeArea(this.rotulo, this.fatorDeCm2);

  double converterDeCm2(double valorCm2) => valorCm2 * fatorDeCm2;
}

enum UnidadeModuloResistencia {
  cm3('cm³', 1.0),
  m3('m³', 1e-6),
  mm3('mm³', 1000.0);

  final String rotulo;
  final double fatorDeCm3;
  const UnidadeModuloResistencia(this.rotulo, this.fatorDeCm3);

  double converterDeCm3(double valorCm3) => valorCm3 * fatorDeCm3;
}

enum UnidadeInercia {
  cm4('cm⁴', 1.0),
  m4('m⁴', 1e-8),
  mm4('mm⁴', 10000.0);

  final String rotulo;
  final double fatorDeCm4;
  const UnidadeInercia(this.rotulo, this.fatorDeCm4);

  double converterDeCm4(double valorCm4) => valorCm4 * fatorDeCm4;
}

enum UnidadeForca {
  kn('kN', 1.0),
  n('N', 1000.0),
  tf('tf', 0.10197162),
  kgf('kgf', 101.97162);

  final String rotulo;
  final double fatorDeKN;
  const UnidadeForca(this.rotulo, this.fatorDeKN);

  double converterDeKN(double valorKN) => valorKN * fatorDeKN;
  double converterParaKN(double valor) => valor / fatorDeKN;
}

enum UnidadeMomento {
  knm('kN·m', 1.0),
  kncm('kN·cm', 100.0),
  tfm('tf·m', 0.10197162),
  nm('N·m', 1000.0);

  final String rotulo;
  final double fatorDeKNm;
  const UnidadeMomento(this.rotulo, this.fatorDeKNm);

  double converterDeKNm(double valorKNm) => valorKNm * fatorDeKNm;
  double converterParaKNm(double valor) => valor / fatorDeKNm;
}