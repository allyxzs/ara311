# frozen_string_literal: true

require "minitest/autorun"
require_relative "../lib/ara311"

class TestAra311 < Minitest::Test
  def setup
    @agent = Ara311::Agent.new
  end

  # ------------------------------------------------------ juros simples
  def test_montante_juros_simples
    assert_equal "R$ 1.120,00",
                 @agent.solve("juros simples de 1000 a 2% ao mês por 6 meses").result
  end

  def test_juros_simples_valor_dos_juros
    assert_equal "R$ 120,00",
                 @agent.solve("quantos juros em juros simples de 1000 a 2% ao mês por 6 meses").result
  end

  def test_capital_juros_simples
    assert_equal "R$ 1.000,00",
                 @agent.solve("qual o capital para ter montante de 1120 a 2% ao mês em 6 meses com juros simples").result
  end

  # ---------------------------------------------------- juros compostos
  def test_montante_juros_compostos
    assert_equal "R$ 1.126,83",
                 @agent.solve("montante de 1000 a 1% ao mês por 12 meses").result
  end

  def test_montante_compostos_com_rs_e_formato_brasileiro
    assert_equal "R$ 1.126,83",
                 @agent.solve("montante de R$ 1.000,00 a 1% ao mês por 12 meses").result
  end

  def test_capital_juros_compostos
    assert_equal "R$ 1.000,00",
                 @agent.solve("qual o capital para ter montante de 1126,83 a 1% ao mês em 12 meses").result
  end

  def test_taxa_juros_compostos
    assert_includes @agent.solve("qual a taxa para ter montante de 1126,83 com capital de 1000 em 12 meses").result,
                    "1,00%"
  end

  def test_tempo_juros_compostos
    assert_includes @agent.solve("em quanto tempo 1000 vira montante de 1126,83 a 1% ao mês").result,
                    "12"
  end

  def test_tempo_para_dobrar
    assert_includes @agent.solve("em quanto tempo dobrar 1000 a 1% ao mês").result,
                    "69,66071689"
  end

  # ------------------------------------------------------------- taxas
  def test_taxa_nominal_para_efetiva
    assert_includes @agent.solve("taxa nominal de 12% ao ano com capitalização mensal").result,
                    "12,68%"
  end

  def test_taxa_equivalente_mensal
    assert_includes @agent.solve("taxa mensal equivalente a 12% ao ano").result,
                    "0,95%"
  end

  def test_taxa_equivalente_anual
    assert_includes @agent.solve("taxa anual equivalente a 1% ao mês").result,
                    "12,68%"
  end

  def test_taxa_real
    assert_includes @agent.solve("taxa real com nominal 10% e inflação 4%").result,
                    "5,77%"
  end

  # -------------------------------------------------- correção/inflação
  def test_inflacao_acumulada
    assert_includes @agent.solve("inflação acumulada de 2%, 3% e 1,5%").result,
                    "6,64%"
  end

  def test_correcao_monetaria
    assert_equal "R$ 1.085,00",
                 @agent.solve("corrigir 1000 pela inflação acumulada de 8,5%").result
  end

  # --------------------------------------------------------- desconto
  def test_desconto_simples
    assert_equal "R$ 4.700,00",
                 @agent.solve("desconto simples de um título de 5000 a 3% ao mês por 2 meses").result
  end

  def test_desconto_composto
    assert_equal "R$ 4.704,50",
                 @agent.solve("desconto composto de um título de 5000 a 3% ao mês por 2 meses").result
  end

  # ------------------------------------------------------- financiamento
  def test_parcela_price
    assert_includes @agent.solve("parcela de 10000 em 12 vezes a 2% ao mês").result,
                    "R$ 945,60"
  end

  def test_tabela_sac_primeira_e_ultima_parcelas
    result = @agent.solve("tabela SAC de 12000 em 12 vezes a 1% ao mês").result
    assert_includes result, "R$ 1.120,00"
    assert_includes result, "R$ 1.010,00"
  end

  def test_tabela_sac_juros_total
    assert_includes @agent.solve("tabela SAC de 12000 em 12 vezes a 1% ao mês").steps.join(" "),
                    "R$ 780,00"
  end

  def test_tabela_price_primeira_linha
    result = @agent.solve("tabela price de 10000 em 12 vezes a 2% ao mês").result
    assert_includes result, "R$ 945,60"
  end

  def test_saldo_devedor_price
    assert_equal "R$ 5.296,69",
                 @agent.solve("saldo devedor após 6 parcelas de um financiamento de 10000 em 12 vezes a 2% ao mês").result
  end

  def test_saldo_devedor_sac
    assert_equal "R$ 6.000,00",
                 @agent.solve("saldo devedor SAC após 6 parcelas de um financiamento de 12000 em 12 vezes a 1% ao mês").result
  end

  # ------------------------------------------------------- investimento
  def test_valor_futuro_com_aportes
    assert_equal "R$ 13.171,58",
                 @agent.solve("valor futuro com aporte mensal de 500 a 0,8% ao mês por 24 meses").result
  end

  def test_valor_futuro_com_aportes_e_capital_inicial
    assert_includes @agent.solve("valor futuro com capital inicial de 1000 e aporte mensal de 500 a 0,8% ao mês por 24 meses").result,
                    "R$ 14.382,32"
  end

  def test_rendimento_com_aportes
    assert_equal "R$ 1.171,58",
                 @agent.solve("rendimento com aporte mensal de 500 a 0,8% ao mês por 24 meses").result
  end

  def test_tempo_para_meta
    assert_includes @agent.solve("tempo para atingir 50000 com aporte de 1000 a 1% ao mês").result,
                    "40,7489071561"
  end

  # ------------------------------------------------------------ análise
  def test_vpl
    assert_includes @agent.solve("VPL com taxa de 10% e fluxo -1000, 300, 400, 500").result,
                    "R$ -21,04"
  end

  def test_vpl_outro_fluxo
    assert_includes @agent.solve("VPL com taxa de 10% e fluxo -1000, 400, 400, 400").result,
                    "R$ -5,26"
  end

  def test_tir
    assert_includes @agent.solve("TIR do fluxo -1000, 300, 400, 500").result,
                    "8,90%"
  end

  def test_payback_simples
    assert_includes @agent.solve("payback do fluxo -1000, 300, 400, 500").result,
                    "3,6"
  end

  def test_payback_descontado_sem_retorno
    assert_equal "o projeto não se paga",
                 @agent.solve("payback descontado do fluxo -1000, 300, 400, 500 com taxa de 10%").result
  end

  # ------------------------------------------------------ formato/agente
  def test_formatacao_monetaria_brasileira
    assert_equal "R$ 1.234,56", Ara311::Formatacao.dinheiro(BigDecimal("1234.56"))
    assert_equal "R$ 1.126,83", Ara311::Formatacao.dinheiro(BigDecimal("1126.8250301319697"))
  end

  def test_numero_sem_notacao_cientifica
    assert_equal "0,0000000001", Ara311::Formatacao.numero(BigDecimal("0.0000000001"))
    refute_includes Ara311::Formatacao.numero(BigDecimal("123456789.123456789")), "e"
  end

  def test_resultado_tem_passos_e_latex
    result = @agent.solve("montante de 1000 a 1% ao mês por 12 meses")
    assert_equal "Montante (juros compostos)", result.operation
    refute_empty result.steps
    assert_includes result.latex, "1126,825030132"
    assert_equal "R$ 1.126,83", result.result
  end

  def test_pedido_vazio_ou_desconhecido
    assert_raises(ArgumentError) { @agent.solve("") }
    assert_raises(ArgumentError) { @agent.solve("qual é o sentido da vida?") }
  end

  def test_modulos_puros
    assert_equal BigDecimal("1126.8250301319697").round(10),
                 Ara311::Financeiro.juros_compostos_montante(1000, BigDecimal("0.01"), 12).round(10)
    assert_in_delta 0.1268250301, Ara311::Taxas.nominal_para_efetiva(BigDecimal("0.12"), 12).to_f, 0.0000001
    assert_in_delta(-21.0368144252, Ara311::Analise.vpl([-1000, 300, 400, 500], BigDecimal("0.10")).to_f, 0.0000001)
  end
end
