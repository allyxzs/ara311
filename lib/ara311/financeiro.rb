# frozen_string_literal: true

require "bigdecimal"
require "bigdecimal/util"

module Ara311
  # Formatação brasileira: dinheiro em R$, percentuais e números com até
  # 10 casas decimais, sem notação científica.
  module Formatacao
    module_function

    # BigDecimal -> "1.234,56" (parte numérica do dinheiro).
    def numero_br(valor, casas: 2)
      bd = para_bigdecimal(valor).round(casas, BigDecimal::ROUND_HALF_UP)
      texto = bd.to_s("F")
      inteiro, decimal = texto.split(".")
      decimal = (decimal || "").ljust(casas, "0")[0, casas]
      inteiro_com_pontos = inteiro.sub("-", "").chars.reverse.each_slice(3).map(&:join).join(".").reverse
      inteiro_com_pontos = "-#{inteiro_com_pontos}" if inteiro.start_with?("-")
      casas.zero? ? inteiro_com_pontos : "#{inteiro_com_pontos},#{decimal}"
    end

    # BigDecimal -> "R$ 1.234,56" (com sinal antes do R$ quando negativo).
    def dinheiro(valor)
      bd = para_bigdecimal(valor).round(2, BigDecimal::ROUND_HALF_UP)
      sinal = bd.negative? ? "-" : ""
      "R$ #{sinal}#{numero_br(bd.abs, casas: 2)}"
    end

    # Taxa decimal (0.02) -> "2,00%".
    def percentual(valor, casas: 2)
      "#{numero_br(para_bigdecimal(valor) * 100, casas: casas)}%"
    end

    # Número com até 10 casas decimais, sem notação científica,
    # com vírgula decimal (pt-BR). Ex.: 1126.8250301319 -> "1126,8250301319".
    def numero(valor, casas: 10)
      bd = para_bigdecimal(valor).round(casas, BigDecimal::ROUND_HALF_UP)
      texto = bd.to_s("F")
      texto = texto.sub(/(\.\d*?)0+\z/, '\1').sub(/\.\z/, "") if texto.include?(".")
      texto.sub(".", ",")
    end

    def para_bigdecimal(valor)
      case valor
      when BigDecimal then valor
      when Rational then BigDecimal(valor.numerator) / BigDecimal(valor.denominator)
      when Integer then BigDecimal(valor)
      else BigDecimal(valor.to_s)
      end
    end
  end

  # Matemática financeira básica: juros simples e compostos, desconto
  # e correção monetária. Tudo em BigDecimal para precisão monetária.
  module Financeiro
    extend Formatacao

    module_function

    # ---- juros simples: M = C (1 + i n), J = C i n ----

    def juros_simples_montante(capital, taxa, tempo)
      capital = Formatacao.para_bigdecimal(capital)
      taxa = Formatacao.para_bigdecimal(taxa)
      tempo = Formatacao.para_bigdecimal(tempo)
      capital * (1 + taxa * tempo)
    end

    def juros_simples_juros(capital, taxa, tempo)
      Formatacao.para_bigdecimal(capital) * Formatacao.para_bigdecimal(taxa) * Formatacao.para_bigdecimal(tempo)
    end

    def juros_simples_capital(montante, taxa, tempo)
      Formatacao.para_bigdecimal(montante) / (1 + Formatacao.para_bigdecimal(taxa) * Formatacao.para_bigdecimal(tempo))
    end

    def juros_simples_taxa(capital, montante, tempo)
      (Formatacao.para_bigdecimal(montante) / Formatacao.para_bigdecimal(capital) - 1) / Formatacao.para_bigdecimal(tempo)
    end

    def juros_simples_tempo(capital, montante, taxa)
      (Formatacao.para_bigdecimal(montante) / Formatacao.para_bigdecimal(capital) - 1) / Formatacao.para_bigdecimal(taxa)
    end

    # ---- juros compostos: M = C (1 + i)^n ----

    def juros_compostos_montante(capital, taxa, tempo)
      capital = Formatacao.para_bigdecimal(capital)
      taxa = Formatacao.para_bigdecimal(taxa)
      tempo = Formatacao.para_bigdecimal(tempo)
      capital * (1 + taxa)**tempo
    end

    def juros_compostos_juros(capital, taxa, tempo)
      juros_compostos_montante(capital, taxa, tempo) - Formatacao.para_bigdecimal(capital)
    end

    def juros_compostos_capital(montante, taxa, tempo)
      Formatacao.para_bigdecimal(montante) / (1 + Formatacao.para_bigdecimal(taxa))**Formatacao.para_bigdecimal(tempo)
    end

    # i = (M / C)^(1/n) - 1
    def juros_compostos_taxa(capital, montante, tempo)
      capital = Formatacao.para_bigdecimal(capital)
      montante = Formatacao.para_bigdecimal(montante)
      tempo = Formatacao.para_bigdecimal(tempo)
      razao = (montante / capital).to_f
      Formatacao.para_bigdecimal(razao**(1.0 / tempo.to_f) - 1.0)
    end

    # n = ln(M / C) / ln(1 + i)
    def juros_compostos_tempo(capital, montante, taxa)
      capital = Formatacao.para_bigdecimal(capital)
      montante = Formatacao.para_bigdecimal(montante)
      taxa = Formatacao.para_bigdecimal(taxa)
      Formatacao.para_bigdecimal(Math.log((montante / capital).to_f) / Math.log((1 + taxa).to_f))
    end

    # ---- correção monetária / inflação ----

    # Inflação acumulada de uma lista de taxas por período.
    def inflacao_acumulada(taxas)
      taxas.reduce(BigDecimal("1")) { |acc, t| acc * (1 + Formatacao.para_bigdecimal(t)) } - 1
    end

    # Valor corrigido por uma inflação acumulada (ou lista de taxas).
    def valor_corrigido(valor, inflacao)
      inflacao = inflacao.is_a?(Array) ? inflacao_acumulada(inflacao) : Formatacao.para_bigdecimal(inflacao)
      Formatacao.para_bigdecimal(valor) * (1 + inflacao)
    end

    # ---- desconto de títulos ----

    # Desconto simples (comercial): A = N (1 - d n); D = N d n.
    def desconto_simples_valor_atual(nominal, taxa, tempo)
      Formatacao.para_bigdecimal(nominal) * (1 - Formatacao.para_bigdecimal(taxa) * Formatacao.para_bigdecimal(tempo))
    end

    def desconto_simples_valor(nominal, taxa, tempo)
      Formatacao.para_bigdecimal(nominal) * Formatacao.para_bigdecimal(taxa) * Formatacao.para_bigdecimal(tempo)
    end

    # Desconto composto: A = N (1 - d)^n; D = N - A.
    def desconto_composto_valor_atual(nominal, taxa, tempo)
      Formatacao.para_bigdecimal(nominal) * (1 - Formatacao.para_bigdecimal(taxa))**Formatacao.para_bigdecimal(tempo)
    end

    def desconto_composto_valor(nominal, taxa, tempo)
      Formatacao.para_bigdecimal(nominal) - desconto_composto_valor_atual(nominal, taxa, tempo)
    end
  end
end
