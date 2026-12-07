# frozen_string_literal: true

require "bigdecimal"

module Ara311
  # Conversão de taxas de juros: nominal/efetiva, equivalentes entre
  # períodos e taxa real (descontada a inflação).
  module Taxas
    module_function

    def bd(valor)
      Formatacao.para_bigdecimal(valor)
    end

    # Taxa efetiva a partir da nominal com k capitalizações por período.
    # i_ef = (1 + i_nom / k)^k - 1
    # Ex.: nominal 12% a.a. com capitalização mensal -> 12,68% a.a.
    def nominal_para_efetiva(nominal, capitalizacoes_por_periodo)
      (1 + bd(nominal) / bd(capitalizacoes_por_periodo))**bd(capitalizacoes_por_periodo) - 1
    end

    # Taxa efetiva por período a partir da nominal anual.
    # Ex.: nominal 12% a.a. cap. mensal -> 1% a.m.
    def nominal_para_periodo(nominal_anual, capitalizacoes_por_ano)
      bd(nominal_anual) / bd(capitalizacoes_por_ano)
    end

    # Taxa equivalente: mesma taxa em outro período.
    # i_eq = (1 + i)^(novo/antigo) - 1, com os períodos em meses.
    # Ex.: 12% a.a. -> 0,95% a.m.; 1% a.m. -> 12,68% a.a.
    def equivalente(taxa, periodo_origem_meses, periodo_destino_meses)
      razao = bd(periodo_destino_meses) / bd(periodo_origem_meses)
      Formatacao.para_bigdecimal((1 + bd(taxa).to_f)**razao.to_f - 1.0)
    end

    # Taxa mensal equivalente a uma taxa anual.
    def anual_para_mensal(taxa_anual)
      equivalente(taxa_anual, 12, 1)
    end

    # Taxa anual equivalente a uma taxa mensal.
    def mensal_para_anual(taxa_mensal)
      equivalente(taxa_mensal, 1, 12)
    end

    # Taxa real: desconta a inflação da taxa nominal.
    # i_real = (1 + i_nom) / (1 + inflação) - 1
    def real(nominal, inflacao)
      (1 + bd(nominal)) / (1 + bd(inflacao)) - 1
    end

    # Taxa nominal a partir da real e da inflação.
    def nominal_a_partir_da_real(real, inflacao)
      (1 + bd(real)) * (1 + bd(inflacao)) - 1
    end

    # Taxa proporcional (juros simples): i_mensal = i_anual / 12.
    def proporcional(taxa, origem_meses, destino_meses)
      bd(taxa) * bd(destino_meses) / bd(origem_meses)
    end
  end
end
