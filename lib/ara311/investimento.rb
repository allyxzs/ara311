# frozen_string_literal: true

require "bigdecimal"

module Ara311
  # Investimentos: valor futuro com aportes mensais, rendimento e tempo
  # para atingir uma meta.
  module Investimento
    module_function

    def bd(valor)
      Formatacao.para_bigdecimal(valor)
    end

    # Valor futuro com aportes no fim de cada período:
    # VF = VP (1+i)^n + A · ((1+i)^n - 1) / i
    def valor_futuro(capital_inicial, aporte, taxa, periodos)
      vp = bd(capital_inicial)
      a = bd(aporte)
      i = bd(taxa)
      n = bd(periodos)
      return vp + a * n if i.zero?

      vp * (1 + i)**n + a * (((1 + i)**n - 1) / i)
    end

    # Valor futuro só com aportes (sem capital inicial).
    def valor_futuro_aportes(aporte, taxa, periodos)
      valor_futuro(0, aporte, taxa, periodos)
    end

    # Quanto foi investido no total (capital inicial + aportes).
    def total_investido(capital_inicial, aporte, periodos)
      bd(capital_inicial) + bd(aporte) * bd(periodos)
    end

    # Rendimento = valor futuro - total investido.
    def rendimento(capital_inicial, aporte, taxa, periodos)
      valor_futuro(capital_inicial, aporte, taxa, periodos) -
        total_investido(capital_inicial, aporte, periodos)
    end

    # Tempo (em períodos) para atingir uma meta, com aportes regulares.
    # n = ln((Meta·i + A) / (VP·i + A)) / ln(1 + i)
    # Sem aportes: n = ln(Meta / VP) / ln(1 + i).
    def tempo_para_meta(meta, capital_inicial, aporte, taxa)
      meta = bd(meta)
      vp = bd(capital_inicial)
      a = bd(aporte)
      i = bd(taxa)
      raise ArgumentError, "A meta precisa ser maior que o valor já investido." if meta <= vp && a.zero?
      raise ArgumentError, "A taxa precisa ser maior que zero para calcular o tempo." if i <= 0 && a.zero?

      if i.zero?
        return (meta - vp) / a
      end

      numerador = (meta * i + a).to_f
      denominador = (vp * i + a).to_f
      raise ArgumentError, "Com esses valores a meta nunca é atingida." if numerador <= 0 || denominador <= 0

      bd(Math.log(numerador / denominador) / Math.log((1 + i).to_f))
    end

    # Aporte mensal necessário para atingir uma meta em n períodos.
    # A = (Meta - VP(1+i)^n) · i / ((1+i)^n - 1)
    def aporte_para_meta(meta, capital_inicial, taxa, periodos)
      meta = bd(meta)
      vp = bd(capital_inicial)
      i = bd(taxa)
      n = bd(periodos)
      return (meta - vp) / n if i.zero?

      (meta - vp * (1 + i)**n) * i / ((1 + i)**n - 1)
    end

    # Evolução mês a mês do saldo (para gráficos): com e sem aportes.
    def evolucao(capital_inicial, aporte, taxa, periodos)
      vp = bd(capital_inicial)
      a = bd(aporte)
      i = bd(taxa)
      com_aporte = vp
      sem_aporte = vp
      (0..periodos.to_i).map do |mes|
        linha = { mes: mes, com_aportes: com_aporte, sem_aportes: sem_aporte }
        com_aporte = com_aporte * (1 + i) + a
        sem_aporte *= (1 + i)
        linha
      end
    end
  end
end
