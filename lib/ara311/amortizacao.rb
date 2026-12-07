# frozen_string_literal: true

require "bigdecimal"

module Ara311
  # Parcelas e financiamento: tabela Price (parcelas fixas) e tabela SAC
  # (amortização constante), com saldo devedor após k parcelas.
  module Amortizacao
    module_function

    def bd(valor)
      Formatacao.para_bigdecimal(valor)
    end

    # Valor da parcela na tabela Price: PMT = PV · i / (1 - (1+i)^-n).
    # Ex.: R$ 10.000 em 12x a 2% a.m. -> R$ 945,60.
    def parcela_price(valor_presente, taxa, parcelas)
      pv = bd(valor_presente)
      i = bd(taxa)
      n = bd(parcelas)
      return pv / n if i.zero?

      pv * i / (1 - (1 + i)**(-n))
    end

    # Tabela Price completa: [{mes:, parcela:, juros:, amortizacao:, saldo:}].
    def tabela_price(valor_presente, taxa, parcelas)
      pv = bd(valor_presente)
      i = bd(taxa)
      n = parcelas.to_i
      pmt = parcela_price(pv, i, n)
      saldo = pv
      (1..n).map do |mes|
        juros = saldo * i
        amortizacao = pmt - juros
        saldo -= amortizacao
        saldo = BigDecimal("0") if mes == n
        { mes: mes, parcela: pmt, juros: juros, amortizacao: amortizacao, saldo: saldo }
      end
    end

    # Tabela SAC completa: amortização constante = PV / n.
    def tabela_sac(valor_presente, taxa, parcelas)
      pv = bd(valor_presente)
      i = bd(taxa)
      n = parcelas.to_i
      amortizacao = pv / n
      saldo = pv
      (1..n).map do |mes|
        juros = saldo * i
        parcela = amortizacao + juros
        saldo -= amortizacao
        saldo = BigDecimal("0") if mes == n
        { mes: mes, parcela: parcela, juros: juros, amortizacao: amortizacao, saldo: saldo }
      end
    end

    # Saldo devedor após k parcelas pagas (tabela Price).
    # SD_k = PMT · (1 - (1+i)^-(n-k)) / i
    def saldo_devedor_price(valor_presente, taxa, parcelas, pagas)
      pv = bd(valor_presente)
      i = bd(taxa)
      n = parcelas.to_i
      k = pagas.to_i
      return pv if k <= 0
      return BigDecimal("0") if k >= n

      pmt = parcela_price(pv, i, n)
      return pv * (1 - BigDecimal(k.to_s) / n) if i.zero?

      pmt * (1 - (1 + i)**(-(n - k))) / i
    end

    # Saldo devedor após k parcelas pagas (tabela SAC).
    # SD_k = PV · (1 - k/n)
    def saldo_devedor_sac(valor_presente, parcelas, pagas)
      pv = bd(valor_presente)
      n = parcelas.to_i
      k = pagas.to_i
      return pv if k <= 0
      return BigDecimal("0") if k >= n

      pv * (1 - BigDecimal(k.to_s) / n)
    end

    # Totais de uma tabela (Price ou SAC).
    def totais(tabela)
      {
        total_pago: tabela.sum { |linha| linha[:parcela] },
        total_juros: tabela.sum { |linha| linha[:juros] },
        total_amortizado: tabela.sum { |linha| linha[:amortizacao] }
      }
    end
  end
end
