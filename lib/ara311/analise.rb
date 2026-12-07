# frozen_string_literal: true

require "bigdecimal"

module Ara311
  # Análise de projetos: VPL, TIR (por bisseção) e payback simples
  # e descontado.
  module Analise
    module_function

    def bd(valor)
      Formatacao.para_bigdecimal(valor)
    end

    # Valor presente líquido: VPL = Σ CF_t / (1+i)^t.
    # O fluxo inclui o investimento inicial (valor negativo no t = 0).
    def vpl(fluxos, taxa)
      i = bd(taxa)
      fluxos.each_with_index.sum do |fluxo, t|
        bd(fluxo) / (1 + i)**t
      end
    end

    # Taxa interna de retorno: a taxa que zera o VPL.
    # Bisseção com expansão de intervalo; devolve nil se não houver raiz.
    def tir(fluxos, precisao: BigDecimal("0.0000000001"))
      valores = fluxos.map { |f| bd(f) }
      return nil if valores.empty?
      return nil unless valores.any?(&:negative?) && valores.any?(&:positive?)

      f = ->(taxa) { valores.each_with_index.sum { |fluxo, t| fluxo / (1 + taxa)**t } }

      baixo = BigDecimal("-0.9999")
      alto = BigDecimal("1")
      f_baixo = f.call(baixo)
      f_alto = f.call(alto)
      # Expande o teto até trocar de sinal (ou desistir).
      while f_baixo * f_alto > 0 && alto < BigDecimal("100")
        alto *= 2
        f_alto = f.call(alto)
      end
      return nil if f_baixo * f_alto > 0

      200.times do
        meio = (baixo + alto) / 2
        f_meio = f.call(meio)
        break if f_meio.abs < precisao || (alto - baixo).abs < precisao

        if f_baixo * f_meio <= 0
          alto = meio
          f_alto = f_meio
        else
          baixo = meio
          f_baixo = f_meio
        end
      end
      (baixo + alto) / 2
    end

    # Payback simples: primeiro período em que o acumulado fica >= 0.
    # Devolve {periodo:, fracao:, acumulado_antes:} ou nil se não houver.
    def payback_simples(fluxos)
      acumulado = BigDecimal("0")
      fluxos.each_with_index do |fluxo, t|
        anterior = acumulado
        acumulado += bd(fluxo)
        next unless acumulado >= 0 && anterior < 0

        entrada = bd(fluxo)
        fracao = entrada.zero? ? BigDecimal("0") : -anterior / entrada
        return { periodo: t, fracao: fracao, acumulado_antes: anterior }
      end
      nil
    end

    # Payback descontado: igual ao simples, com fluxos trazidos a valor
    # presente pela taxa informada.
    def payback_descontado(fluxos, taxa)
      i = bd(taxa)
      descontados = fluxos.each_with_index.map { |fluxo, t| bd(fluxo) / (1 + i)**t }
      payback_simples(descontados)
    end

    # Fluxo acumulado período a período (útil para explicar o payback).
    def acumulado(fluxos)
      total = BigDecimal("0")
      fluxos.map do |fluxo|
        total += bd(fluxo)
        total
      end
    end
  end
end
