import 'package:dimis/utils/unidades.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Unidades de conversão', () {
    test('UnidadeTensao converte ida e volta', () {
      expect(UnidadeTensao.mpa.converterDeMPa(30.0), closeTo(30.0, 1e-9));
      expect(UnidadeTensao.kncm2.converterDeMPa(30.0), closeTo(3.0, 1e-9));
      expect(UnidadeTensao.knm2.converterDeMPa(30.0), closeTo(30000.0, 1e-9));
      expect(UnidadeTensao.gpa.converterDeMPa(210000.0), closeTo(210.0, 1e-9));
      expect(
        UnidadeTensao.kgfcm2.converterParaMPa(
          UnidadeTensao.kgfcm2.converterDeMPa(25.0),
        ),
        closeTo(25.0, 1e-9),
      );
    });

    test('UnidadeDeformacao e UnidadeTaxa convertem corretamente', () {
      expect(UnidadeDeformacao.porMil.converterDePorMil(3.5), closeTo(3.5, 1e-9));
      expect(UnidadeDeformacao.porCento.converterDePorMil(3.5), closeTo(0.35, 1e-9));
      expect(
        UnidadeDeformacao.adimensional.converterDePorMil(3.5),
        closeTo(0.0035, 1e-9),
      );

      expect(UnidadeTaxa.porCento.converterDePorCento(1.5), closeTo(1.5, 1e-9));
      expect(UnidadeTaxa.porMil.converterDePorCento(1.5), closeTo(15.0, 1e-9));
      expect(UnidadeTaxa.decimal.converterDePorCento(1.5), closeTo(0.015, 1e-9));
    });

    test('UnidadeComprimento converte ida e volta', () {
      expect(UnidadeComprimento.mm.converterDeCm(2.5), closeTo(25.0, 1e-9));
      expect(UnidadeComprimento.m.converterDeCm(250.0), closeTo(2.5, 1e-9));
      expect(
        UnidadeComprimento.mm.converterParaCm(
          UnidadeComprimento.mm.converterDeCm(12.34),
        ),
        closeTo(12.34, 1e-9),
      );
    });

    test('UnidadeArea, UnidadeModuloResistencia e UnidadeInercia convertem de base cm', () {
      expect(UnidadeArea.mm2.converterDeCm2(4.0), closeTo(400.0, 1e-9));
      expect(UnidadeArea.m2.converterDeCm2(10000.0), closeTo(1.0, 1e-9));

      expect(
        UnidadeModuloResistencia.mm3.converterDeCm3(2.0),
        closeTo(2000.0, 1e-9),
      );
      expect(
        UnidadeModuloResistencia.m3.converterDeCm3(1e6),
        closeTo(1.0, 1e-9),
      );

      expect(UnidadeInercia.mm4.converterDeCm4(1.0), closeTo(10000.0, 1e-9));
      expect(UnidadeInercia.m4.converterDeCm4(1e8), closeTo(1.0, 1e-9));
    });

    test('UnidadeForca e UnidadeMomento convertem ida e volta', () {
      expect(UnidadeForca.n.converterDeKN(12.5), closeTo(12500.0, 1e-9));
      expect(
        UnidadeForca.tf.converterParaKN(UnidadeForca.tf.converterDeKN(50.0)),
        closeTo(50.0, 1e-9),
      );
      expect(
        UnidadeForca.kgf.converterParaKN(UnidadeForca.kgf.converterDeKN(80.0)),
        closeTo(80.0, 1e-9),
      );

      expect(UnidadeMomento.kncm.converterDeKNm(3.0), closeTo(300.0, 1e-9));
      expect(UnidadeMomento.nm.converterDeKNm(3.0), closeTo(3000.0, 1e-9));
      expect(
        UnidadeMomento.tfm.converterParaKNm(
          UnidadeMomento.tfm.converterDeKNm(120.0),
        ),
        closeTo(120.0, 1e-9),
      );
    });
  });
}