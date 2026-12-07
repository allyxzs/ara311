# frozen_string_literal: true

require "bigdecimal"

module Ara311
  # Resposta estruturada do agente: resultado, explicação e LaTeX.
  Result = Struct.new(:operation, :prompt, :expression, :result, :latex, :steps, keyword_init: true) do
    def to_h
      {
        operation: operation, prompt: prompt, expression: expression,
        result: result, latex: latex, steps: steps
      }
    end

    def render
      lines = [
        "ARA 311 · #{operation}",
        "  Entrada  : #{expression}",
        "  Resultado: #{result}"
      ]
      unless steps.empty?
        lines << "  Passo a passo:"
        steps.each_with_index { |step, i| lines << "    #{i + 1}. #{step}" }
      end
      lines << "  LaTeX    : #{latex}"
      lines.join("\n")
    end
  end

  # Agente especializado em matemática financeira: juros, taxas,
  # financiamento, investimentos e análise de projetos.
  #
  #   agent = Ara311::Agent.new
  #   agent.solve("montante de 1000 a 1% ao mês por 12 meses").result
  #   # => "R$ 1.126,83"
  #
  # Toda a aritmética monetária usa BigDecimal; números são exibidos
  # com até 10 casas decimais, sem notação científica.
  class Agent
    NAME = "ARA 311"
    DESCRIPTION = "Agente especializado em matemática financeira: juros, taxas, financiamento, investimentos e análise de projetos."

    PERIODOS_CAPITALIZACAO = {
      "mensal" => 12, "bimestral" => 6, "trimestral" => 4,
      "quadrimestral" => 3, "semestral" => 2, "anual" => 1, "diária" => 360, "diaria" => 360
    }.freeze

    def solve(prompt)
      text = prompt.to_s.dup.force_encoding("UTF-8").strip.gsub(/\s+/, " ")
      raise ArgumentError, "Escreva um pedido, por exemplo: 'montante de 1000 a 1% ao mês por 12 meses'." if text.empty?

      lower = text.downcase
      case lower
      when /vpl|valor presente l[ií]quido/ then vpl_result(text)
      when /\btir\b|taxa interna de retorno/ then tir_result(text)
      when /payback/ then payback_result(text)
      when /saldo devedor/ then saldo_devedor_result(text)
      when /\bsac\b|tabela sac|amortiza[çc][ãa]o constante/ then sac_result(text)
      when /tabela price/ then tabela_price_result(text)
      when /parcela|financiamento|presta[çc][ãa]o/ then parcela_result(text)
      when /desconto/ then desconto_result(text)
      when /taxa nominal|taxa efetiva|equivalente|taxa real|converter.*taxa|convers[aã]o de taxa/ then taxas_result(text)
      when /corre[çc][ãa]o monet[áa]ria|infla[çc][ãa]o|corrigir/ then correcao_result(text)
      when /valor futuro|aporte|atingir.*meta|tempo para.*meta|rendimento/ then investimento_result(text)
      when /juros|montante|capital|dobrar|triplicar|qual a taxa|que taxa|em quanto tempo|quanto tempo/ then juros_result(text)
      else
        raise ArgumentError, "Não reconheci o pedido. Tente 'montante de 1000 a 1% ao mês por 12 meses', " \
                             "'parcela de 10000 em 12 vezes a 2% ao mês' ou 'VPL com taxa de 10% e fluxo -1000, 300, 400, 500'."
      end
    end

    # ---------------------------------------------------------- parsing
    # Converte número em formato brasileiro ("1.234,56", "0,8", "1000")
    # para BigDecimal.
    def parse_num(token)
      texto = token.to_s.strip.sub(/\AR\$\s*/, "")
      if texto.include?(",")
        texto = texto.delete(".").tr(",", ".")
      elsif texto.match?(/\A\d{1,3}(\.\d{3})+\z/)
        texto = texto.delete(".")
      end
      BigDecimal(texto)
    rescue ArgumentError
      raise ArgumentError, "Não entendi o número '#{token}'."
    end

    # Primeiro número após um rótulo, ex.: "capital de R$ 1.000".
    def extract_labeled(text, *rotulos)
      rotulos.each do |rotulo|
        match = text.match(/#{rotulo}[^0-9R$\-]*R?\$?\s*(-?[\d.,]+)/i)
        return parse_num(match[1]) if match
      end
      nil
    end

    # Primeira quantia em dinheiro do texto (R$ ou número solto, sem ser
    # taxa nem tempo).
    def extract_first_money(text)
      match = text.match(/R\$\s*([\d.,]+)/)
      return parse_num(match[1]) if match

      limpo = text.gsub(/[\d.,]+\s*%/, "").gsub(/\d+\s*(meses|m[eê]s|anos|ano|vezes|parcelas|x)\b/i, "")
      match = limpo.match(/(-?[\d.,]+)/)
      parse_num(match[1]) if match
    end

    # Taxa percentual do texto -> [taxa decimal BigDecimal, período :mes/:ano].
    # O período é lido no contexto imediato do "%" ("12% ao ano", "1% ao mês").
    def extract_rate(text)
      match = text.match(/(-?[\d.,]+)\s*%/)
      raise ArgumentError, "Informe uma taxa, por exemplo '1% ao mês'." unless match

      taxa = parse_num(match[1]) / 100
      depois = text[match.end(0), 15] || ""
      antes = text[[match.begin(0) - 20, 0].max...match.begin(0)]
      periodo =
        if depois.match?(/a\.?m\.?|ao m[eê]s|mensal/i) || antes.match?(/mensal/i) then :mes
        elsif depois.match?(/a\.?a\.?|ao ano|anual/i) || antes.match?(/anual/i) then :ano
        else :mes
        end
      [taxa, periodo]
    end

    # Todas as taxas do texto, na ordem, com o rótulo que as precede.
    def extract_all_rates(text)
      text.to_enum(:scan, /(-?[\d.,]+)\s*%/).map do
        md = Regexp.last_match
        contexto = text[[md.begin(0) - 25, 0].max...md.begin(0)].downcase
        rotulo =
          if contexto.include?("nominal") then :nominal
          elsif contexto.include?("infla") then :inflacao
          elsif contexto.include?("real") then :real
          else :generica
          end
        [parse_num(md[1]) / 100, rotulo]
      end
    end

    # Tempo do texto -> [quantidade BigDecimal, período :mes/:ano].
    def extract_time(text)
      match = text.match(/(\d+(?:[.,]\d+)?)\s*(meses|m[eê]s|anos|ano)/i)
      return nil unless match

      periodo = match[2].downcase.start_with?("m") ? :mes : :ano
      [parse_num(match[1]), periodo]
    end

    # Número de parcelas: "12 vezes", "12x", "12 parcelas".
    def extract_parcelas(text)
      match = text.match(/(\d+)\s*(?:vezes|parcelas|x)\b/i)
      match ? match[1].to_i : nil
    end

    # Lista de fluxos após "fluxo" ou "entradas", ex.: -1000, 300, 400, 500.
    def extract_fluxos(text)
      corpo =
        if (m = text.match(/fluxo[s]?\s*:?\s*(.+)/i))
          m[1]
        elsif (m = text.match(/entradas?\s*:?\s*(.+)/i))
          inicial = extract_labeled(text, "investimento inicial", "inicial")
          raise ArgumentError, "Informe o investimento inicial." unless inicial

          return [-inicial] + scan_numeros(m[1])
        else
          raise ArgumentError, "Informe o fluxo de caixa, por exemplo 'fluxo -1000, 300, 400, 500'."
        end
      corpo = corpo.split(/taxa|com desconto/i).first
      scan_numeros(corpo)
    end

    def scan_numeros(texto)
      texto.scan(/-?\d[\d.]*(?:,\d+)?/).map { |token| parse_num(token) }
    end

    # Converte a taxa para o período do tempo (juros compostos: taxa
    # equivalente; juros simples: taxa proporcional).
    def taxa_no_periodo(taxa, periodo_taxa, periodo_tempo, simples:)
      return taxa if periodo_taxa == periodo_tempo

      if simples
        periodo_taxa == :ano ? taxa / 12 : taxa * 12
      elsif periodo_taxa == :ano
        Taxas.anual_para_mensal(taxa)
      else
        Taxas.mensal_para_anual(taxa)
      end
    end

    def nome_periodo(periodo, quantidade = nil)
      base = periodo == :mes ? "mês" : "ano"
      return base if quantidade.nil? || quantidade == 1

      periodo == :mes ? "meses" : "anos"
    end

    # "a.m." ou "a.a.".
    def sigla_periodo(periodo)
      periodo == :mes ? "a.m." : "a.a."
    end

    # ------------------------------------------------------------ juros
    def juros_result(text)
      lower = text.downcase
      simples = lower.include?("simples")
      pergunta_capital = lower.match?(/qual (o|é o) capital|quanto (aplicar|investir|depositar)|capital necess[áa]rio/)
      pergunta_taxa = lower.match?(/qual (a|é a) taxa|que taxa/)
      pergunta_tempo = lower.match?(/em quanto tempo|quantos? (meses|anos)|quanto tempo|qual o tempo/)
      pergunta_juros = lower.match?(/quantos? juros|quanto de juros|qual o juro/)

      if pergunta_taxa
        taxa = nil
        periodo_taxa = nil
      else
        taxa, periodo_taxa = extract_rate(text)
      end
      tempo, periodo_tempo = extract_time(text) || [nil, nil]
      periodo_tempo ||= periodo_taxa || :mes

      montante = nil
      capital = extract_labeled(text, "capital", "aplicado", "investido", "principal", "valor inicial", "inicial")

      if lower.match?(/dobrar/)
        capital ||= extract_first_money(text)
        raise ArgumentError, "Informe o capital para calcular o tempo de dobrar." unless capital

        montante = capital * 2
      elsif lower.match?(/triplicar/)
        capital ||= extract_first_money(text)
        raise ArgumentError, "Informe o capital para calcular o tempo de triplicar." unless capital

        montante = capital * 3
      end

      if pergunta_capital
        montante = extract_labeled(text, "montante", "valor final", "resgate") || extract_first_money(text)
        raise ArgumentError, "Informe o montante desejado, a taxa e o tempo." unless montante && tempo
      elsif pergunta_taxa || pergunta_tempo
        capital ||= extract_first_money(text)
        montante ||= extract_labeled(text, "montante", "valor final", "resgate")
      else
        # "montante de 1000 a 1% ao mês" significa: capital de 1000,
        # calcule o montante. O montante-alvo ainda não existe aqui.
        capital ||= extract_first_money(text)
      end

      taxa = taxa_no_periodo(taxa, periodo_taxa, periodo_tempo, simples: simples) if taxa

      if pergunta_capital
        valor = simples ? Financeiro.juros_simples_capital(montante, taxa, tempo) : Financeiro.juros_compostos_capital(montante, taxa, tempo)
        formula = simples ? "C = M / (1 + i·n)" : "C = M / (1 + i)^n"
        subs = simples ? "#{fmt_money(montante)} / (1 + #{fmt_pct(taxa)} · #{fmt_num(tempo)})" : "#{fmt_money(montante)} / (1 + #{fmt_pct(taxa)})^#{fmt_num(tempo)}"
        return build("Capital necessário (#{simples ? 'juros simples' : 'juros compostos'})", text,
                     "M = #{fmt_money(montante)}, i = #{fmt_pct(taxa)} #{sigla_periodo(periodo_tempo)} n = #{fmt_num(tempo)} #{nome_periodo(periodo_tempo, tempo)}",
                     fmt_money(valor),
                     ["Isolo o capital na fórmula #{formula}.", "C = #{subs} = #{fmt_money(valor)}."],
                     latex: "C = \\frac{#{fmt_num(montante)}}{(1 + #{fmt_num(taxa)})^{#{fmt_num(tempo)}}} = #{fmt_num(valor)}")
      end

      if pergunta_taxa
        raise ArgumentError, "Informe o capital, o montante e o tempo." unless capital && montante && tempo

        valor = simples ? Financeiro.juros_simples_taxa(capital, montante, tempo) : Financeiro.juros_compostos_taxa(capital, montante, tempo)
        return build("Taxa de juros (#{simples ? 'simples' : 'compostos'})", text,
                     "C = #{fmt_money(capital)}, M = #{fmt_money(montante)}, n = #{fmt_num(tempo)} #{nome_periodo(periodo_tempo, tempo)}",
                     "#{fmt_pct(valor)} #{sigla_periodo(periodo_tempo)}",
                     ["Isolo a taxa na fórmula #{simples ? 'M = C(1 + i·n)' : 'M = C(1 + i)^n'}.",
                      "i = #{fmt_pct(valor)} ao #{nome_periodo(periodo_tempo)}."],
                     latex: "i = #{fmt_num(valor)}")
      end

      if pergunta_tempo
        raise ArgumentError, "Informe o capital, o montante e a taxa." unless capital && montante

        valor = simples ? Financeiro.juros_simples_tempo(capital, montante, taxa) : Financeiro.juros_compostos_tempo(capital, montante, taxa)
        return build("Tempo necessário (#{simples ? 'juros simples' : 'juros compostos'})", text,
                     "C = #{fmt_money(capital)}, M = #{fmt_money(montante)}, i = #{fmt_pct(taxa)} #{sigla_periodo(periodo_tempo)}",
                     "#{fmt_num(valor)} #{nome_periodo(periodo_tempo, valor)}",
                     ["Isolo o tempo na fórmula #{simples ? 'M = C(1 + i·n)' : 'M = C(1 + i)^n'}.",
                      "n = #{fmt_num(valor)} #{nome_periodo(periodo_tempo, valor)}."],
                     latex: "n = #{fmt_num(valor)}")
      end

      raise ArgumentError, "Informe o capital, a taxa e o tempo." unless capital && tempo

      montante ||= simples ? Financeiro.juros_simples_montante(capital, taxa, tempo) : Financeiro.juros_compostos_montante(capital, taxa, tempo)
      juros = montante - capital
      if pergunta_juros
        return build("Juros (#{simples ? 'simples' : 'compostos'})", text,
                     "C = #{fmt_money(capital)}, i = #{fmt_pct(taxa)} #{sigla_periodo(periodo_tempo)} n = #{fmt_num(tempo)} #{nome_periodo(periodo_tempo, tempo)}",
                     fmt_money(juros),
                     ["#{simples ? 'J = C · i · n' : 'J = M − C, com M = C(1 + i)^n'}.",
                      "Montante: #{fmt_money(montante)}; juros: #{fmt_money(juros)}."],
                     latex: "J = #{fmt_num(juros)}")
      end

      formula = simples ? "M = C(1 + i·n)" : "M = C(1 + i)^n"
      subs = simples ? "#{fmt_money(capital)} · (1 + #{fmt_pct(taxa)} · #{fmt_num(tempo)})" : "#{fmt_money(capital)} · (1 + #{fmt_pct(taxa)})^#{fmt_num(tempo)}"
      build("Montante (#{simples ? 'juros simples' : 'juros compostos'})", text,
            "C = #{fmt_money(capital)}, i = #{fmt_pct(taxa)} #{sigla_periodo(periodo_tempo)} n = #{fmt_num(tempo)} #{nome_periodo(periodo_tempo, tempo)}",
            fmt_money(montante),
            ["Aplico a fórmula #{formula}.", "M = #{subs} = #{fmt_money(montante)}.", "Juros: #{fmt_money(juros)}."],
            latex: "M = #{fmt_num(capital)}(1 + #{fmt_num(taxa)})^{#{fmt_num(tempo)}} = #{fmt_num(montante)}")
    end

    # ------------------------------------------------------------ taxas
    def taxas_result(text)
      lower = text.downcase
      if lower.match?(/taxa real/)
        taxas = extract_all_rates(text)
        nominal = taxas.find { |_, r| r == :nominal }&.first || taxas[0]&.first
        inflacao = taxas.find { |_, r| r == :inflacao }&.first || taxas[1]&.first
        raise ArgumentError, "Informe a taxa nominal e a inflação, por exemplo 'taxa real com nominal 10% e inflação 4%'." unless nominal && inflacao

        real = Taxas.real(nominal, inflacao)
        return build("Taxa real", text, "nominal = #{fmt_pct(nominal)}, inflação = #{fmt_pct(inflacao)}",
                     fmt_pct(real),
                     ["A taxa real desconta a inflação: i_real = (1 + i_nom) / (1 + π) − 1.",
                      "i_real = (1 + #{fmt_pct(nominal)}) / (1 + #{fmt_pct(inflacao)}) − 1 = #{fmt_pct(real)}."],
                     latex: "i_{real} = \\frac{1 + #{fmt_num(nominal)}}{1 + #{fmt_num(inflacao)}} - 1 = #{fmt_num(real)}")
      end

      if lower.match?(/nominal/)
        nominal, = extract_rate(text)
        cap = PERIODOS_CAPITALIZACAO.find { |nome, _| lower.include?("capitalização #{nome}") || lower.include?("capitalizacao #{nome}") }
        k = cap ? cap[1] : 12
        nome_cap = cap ? cap[0] : "mensal"
        efetiva = Taxas.nominal_para_efetiva(nominal, k)
        por_periodo = Taxas.nominal_para_periodo(nominal, k)
        return build("Taxa nominal → efetiva", text, "nominal = #{fmt_pct(nominal)} a.a., capitalização #{nome_cap}",
                     "#{fmt_pct(efetiva)} a.a.",
                     ["A taxa efetiva considera a capitalização: i_ef = (1 + i_nom/k)^k − 1, com k = #{k}.",
                      "i_ef = (1 + #{fmt_pct(nominal)}/#{k})^#{k} − 1 = #{fmt_pct(efetiva)} ao ano.",
                      "Taxa por período de capitalização: #{fmt_pct(por_periodo)} a.m."],
                     latex: "i_{ef} = (1 + \\frac{#{fmt_num(nominal)}}{#{k}})^{#{k}} - 1 = #{fmt_num(efetiva)}")
      end

      # Taxa equivalente
      taxa, periodo_taxa = extract_rate(text)
      destino =
        if lower.match?(/mensal/) && periodo_taxa == :ano then :mes
        elsif lower.match?(/anual/) && periodo_taxa == :mes then :ano
        else periodo_taxa == :ano ? :mes : :ano
        end
      origem_meses = periodo_taxa == :ano ? 12 : 1
      destino_meses = destino == :ano ? 12 : 1
      equivalente = Taxas.equivalente(taxa, origem_meses, destino_meses)
      build("Taxa equivalente", text,
            "#{fmt_pct(taxa)} #{sigla_periodo(periodo_taxa)} → #{sigla_periodo(destino)}",
            "#{fmt_pct(equivalente)} #{sigla_periodo(destino)}",
            ["Taxas equivalentes rendem o mesmo no mesmo prazo: i_eq = (1 + i)^(novo/antigo) − 1.",
             "#{fmt_pct(taxa)} #{sigla_periodo(periodo_taxa)} equivale a #{fmt_pct(equivalente)} #{sigla_periodo(destino)}."],
            latex: "i_{eq} = (1 + #{fmt_num(taxa)})^{\\frac{#{destino_meses}}{#{origem_meses}}} - 1 = #{fmt_num(equivalente)}")
    end

    # --------------------------------------------------------- correção
    def correcao_result(text)
      lower = text.downcase
      taxas = extract_all_rates(text).map(&:first)
      if lower.match?(/corrigir|corre[çc][ãa]o/)
        valor = extract_first_money(text)
        raise ArgumentError, "Informe o valor a corrigir e a inflação." unless valor && !taxas.empty?

        inflacao = taxas.size == 1 ? taxas[0] : Financeiro.inflacao_acumulada(taxas)
        corrigido = Financeiro.valor_corrigido(valor, inflacao)
        passos = ["Inflação acumulada: #{fmt_pct(inflacao)}.",
                  "Valor corrigido = #{fmt_money(valor)} · (1 + #{fmt_pct(inflacao)}) = #{fmt_money(corrigido)}."]
        return build("Correção monetária", text, "#{fmt_money(valor)} corrigido por #{fmt_pct(inflacao)}",
                     fmt_money(corrigido), passos,
                     latex: "V_{corrigido} = #{fmt_num(valor)}(1 + #{fmt_num(inflacao)}) = #{fmt_num(corrigido)}")
      end

      raise ArgumentError, "Informe as taxas de inflação, por exemplo 'inflação acumulada de 2%, 3% e 1,5%'." if taxas.empty?

      acumulada = Financeiro.inflacao_acumulada(taxas)
      build("Inflação acumulada", text, taxas.map { |t| fmt_pct(t) }.join(", "),
            fmt_pct(acumulada),
            ["Multiplico os fatores (1 + π) de cada período e subtraio 1.",
             "Inflação acumulada: #{fmt_pct(acumulada)}."],
            latex: "\\pi_{acum} = #{taxas.map { |t| "(1 + #{fmt_num(t)})" }.join('')} - 1 = #{fmt_num(acumulada)}")
    end

    # --------------------------------------------------------- desconto
    def desconto_result(text)
      lower = text.downcase
      nominal = extract_labeled(text, "título", "valor nominal", "nominal") || extract_first_money(text)
      taxa, = extract_rate(text)
      tempo, = extract_time(text) || [BigDecimal("1"), :mes]
      raise ArgumentError, "Informe o valor nominal do título, a taxa e o tempo." unless nominal

      composto = lower.include?("composto")
      if composto
        atual = Financeiro.desconto_composto_valor_atual(nominal, taxa, tempo)
        desconto = Financeiro.desconto_composto_valor(nominal, taxa, tempo)
        formula = "A = N(1 − d)^n"
        subs = "#{fmt_money(nominal)} · (1 − #{fmt_pct(taxa)})^#{fmt_num(tempo)}"
        tipo = "composto"
      else
        atual = Financeiro.desconto_simples_valor_atual(nominal, taxa, tempo)
        desconto = Financeiro.desconto_simples_valor(nominal, taxa, tempo)
        formula = "A = N(1 − d·n)"
        subs = "#{fmt_money(nominal)} · (1 − #{fmt_pct(taxa)} · #{fmt_num(tempo)})"
        tipo = "simples (comercial)"
      end
      build("Desconto #{tipo}", text,
            "N = #{fmt_money(nominal)}, d = #{fmt_pct(taxa)} a.m., n = #{fmt_num(tempo)} #{nome_periodo(:mes, tempo)}",
            fmt_money(atual),
            ["Aplico a fórmula do desconto #{tipo}: #{formula}.",
             "A = #{subs} = #{fmt_money(atual)}.",
             "Desconto: #{fmt_money(desconto)}."],
            latex: "A = #{fmt_num(nominal)}(1 - #{fmt_num(taxa)})^{#{fmt_num(tempo)}} = #{fmt_num(atual)}")
    end

    # ----------------------------------------------------- financiamento
    def parcela_result(text)
      valor = extract_labeled(text, "financiamento", "empréstimo", "valor", "de") || extract_first_money(text)
      taxa, periodo_taxa = extract_rate(text)
      parcelas = extract_parcelas(text)
      raise ArgumentError, "Informe o valor, a taxa e o número de parcelas, por exemplo 'parcela de 10000 em 12 vezes a 2% ao mês'." unless valor && parcelas

      taxa_mensal = taxa_no_periodo(taxa, periodo_taxa, :mes, simples: false)
      pmt = Amortizacao.parcela_price(valor, taxa_mensal, parcelas)
      tabela = Amortizacao.tabela_price(valor, taxa_mensal, parcelas)
      totais = Amortizacao.totais(tabela)
      build("Parcela (tabela Price)", text,
            "PV = #{fmt_money(valor)}, i = #{fmt_pct(taxa_mensal)} a.m., n = #{parcelas} parcelas",
            "#{fmt_money(pmt)} por mês",
            ["PMT = PV · i / (1 − (1+i)^−n).",
             "PMT = #{fmt_money(valor)} · #{fmt_pct(taxa_mensal)} / (1 − (1 + #{fmt_pct(taxa_mensal)})^−#{parcelas}) = #{fmt_money(pmt)}.",
             "Total pago: #{fmt_money(totais[:total_pago])}; total de juros: #{fmt_money(totais[:total_juros])}."],
            latex: "PMT = \\frac{#{fmt_num(valor)} \\cdot #{fmt_num(taxa_mensal)}}{1 - (1 + #{fmt_num(taxa_mensal)})^{-#{parcelas}}} = #{fmt_num(pmt)}")
    end

    def tabela_price_result(text)
      valor = extract_labeled(text, "financiamento", "empréstimo", "valor", "de") || extract_first_money(text)
      taxa, periodo_taxa = extract_rate(text)
      parcelas = extract_parcelas(text)
      raise ArgumentError, "Informe o valor, a taxa e o número de parcelas." unless valor && parcelas

      taxa_mensal = taxa_no_periodo(taxa, periodo_taxa, :mes, simples: false)
      tabela = Amortizacao.tabela_price(valor, taxa_mensal, parcelas)
      totais = Amortizacao.totais(tabela)
      build("Tabela Price", text,
            "PV = #{fmt_money(valor)}, i = #{fmt_pct(taxa_mensal)} a.m., n = #{parcelas} parcelas",
            format_tabela(tabela),
            ["Parcelas fixas de #{fmt_money(tabela[0][:parcela])}.",
             "Total pago: #{fmt_money(totais[:total_pago])}; total de juros: #{fmt_money(totais[:total_juros])}."],
            latex: "PMT = #{fmt_num(tabela[0][:parcela])}")
    end

    def sac_result(text)
      valor = extract_labeled(text, "financiamento", "empréstimo", "valor", "de") || extract_first_money(text)
      taxa, periodo_taxa = extract_rate(text)
      parcelas = extract_parcelas(text)
      raise ArgumentError, "Informe o valor, a taxa e o número de parcelas, por exemplo 'tabela SAC de 12000 em 12 vezes a 1% ao mês'." unless valor && parcelas

      taxa_mensal = taxa_no_periodo(taxa, periodo_taxa, :mes, simples: false)
      tabela = Amortizacao.tabela_sac(valor, taxa_mensal, parcelas)
      totais = Amortizacao.totais(tabela)
      build("Tabela SAC", text,
            "PV = #{fmt_money(valor)}, i = #{fmt_pct(taxa_mensal)} a.m., n = #{parcelas} parcelas",
            format_tabela(tabela),
            ["Amortização constante: #{fmt_money(valor)} / #{parcelas} = #{fmt_money(tabela[0][:amortizacao])} por mês.",
             "Primeira parcela: #{fmt_money(tabela[0][:parcela])}; última: #{fmt_money(tabela[-1][:parcela])}.",
             "Total pago: #{fmt_money(totais[:total_pago])}; total de juros: #{fmt_money(totais[:total_juros])}."],
            latex: "A = \\frac{#{fmt_num(valor)}}{#{parcelas}} = #{fmt_num(tabela[0][:amortizacao])}")
    end

    def saldo_devedor_result(text)
      valor = extract_labeled(text, "financiamento", "empréstimo", "valor", "de") || extract_first_money(text)
      taxa, periodo_taxa = extract_rate(text)
      sem_pagas = text.sub(/ap[óo]s\s+\d+\s*parcelas?/i, "")
      parcelas = extract_parcelas(sem_pagas)
      pagas_match = text.match(/ap[óo]s\s+(\d+)/i)
      pagas = pagas_match ? pagas_match[1].to_i : nil
      raise ArgumentError, "Informe o valor, a taxa, o total de parcelas e quantas já foram pagas." unless valor && parcelas && pagas

      taxa_mensal = taxa_no_periodo(taxa, periodo_taxa, :mes, simples: false)
      if text.downcase.include?("sac")
        saldo = Amortizacao.saldo_devedor_sac(valor, parcelas, pagas)
        tipo = "SAC"
        detalhe = "SD = PV · (1 − k/n) = #{fmt_money(valor)} · (1 − #{pagas}/#{parcelas})"
      else
        saldo = Amortizacao.saldo_devedor_price(valor, taxa_mensal, parcelas, pagas)
        tipo = "Price"
        detalhe = "SD = PMT · (1 − (1+i)^−(n−k)) / i, com k = #{pagas} parcelas pagas"
      end
      build("Saldo devedor (#{tipo})", text,
            "PV = #{fmt_money(valor)}, i = #{fmt_pct(taxa_mensal)} a.m., n = #{parcelas}, pagas = #{pagas}",
            fmt_money(saldo),
            [detalhe + " = #{fmt_money(saldo)}.", "Restam #{parcelas - pagas} parcelas."],
            latex: "SD_{#{pagas}} = #{fmt_num(saldo)}")
    end

    def format_tabela(tabela)
      linhas = ["mês | parcela | juros | amortização | saldo"]
      tabela.each do |l|
        linhas << format("%3d | %s | %s | %s | %s", l[:mes], fmt_money(l[:parcela]), fmt_money(l[:juros]), fmt_money(l[:amortizacao]), fmt_money(l[:saldo]))
      end
      linhas.join("\n")
    end

    # ----------------------------------------------------- investimento
    def investimento_result(text)
      lower = text.downcase
      aporte = extract_labeled(text, "aporte", "depósito mensal", "mensal") || BigDecimal("0")
      inicial = extract_labeled(text, "capital inicial", "inicial", "aplicação inicial", "aplicado") || BigDecimal("0")
      taxa, periodo_taxa = extract_rate(text)
      tempo, periodo_tempo = extract_time(text) || [nil, nil]
      periodo_tempo ||= periodo_taxa
      taxa = taxa_no_periodo(taxa, periodo_taxa, periodo_tempo, simples: false)

      if lower.match?(/tempo para|atingir/)
        meta = extract_labeled(text, "meta", "atingir", "alcançar") || extract_first_money(text)
        raise ArgumentError, "Informe a meta, o aporte e a taxa." unless meta

        meses = Investimento.tempo_para_meta(meta, inicial, aporte, taxa)
        unidade = nome_periodo(periodo_tempo)
        return build("Tempo para atingir a meta", text,
                     "meta = #{fmt_money(meta)}, aporte = #{fmt_money(aporte)}/#{unidade}, i = #{fmt_pct(taxa)} #{sigla_periodo(periodo_tempo)}",
                     "#{fmt_num(meses)} #{nome_periodo(periodo_tempo, meses)} (cerca de #{meses.ceil} #{nome_periodo(periodo_tempo, meses.ceil)})",
                     ["n = ln((Meta·i + A) / (VP·i + A)) / ln(1 + i).",
                      "Com aporte de #{fmt_money(aporte)} por #{unidade} a #{fmt_pct(taxa)}, a meta de #{fmt_money(meta)} é atingida em #{fmt_num(meses)} #{nome_periodo(periodo_tempo, meses)}."],
                     latex: "n = #{fmt_num(meses)}")
      end

      raise ArgumentError, "Informe o aporte, a taxa e o tempo, por exemplo 'valor futuro com aporte mensal de 500 a 0,8% ao mês por 24 meses'." unless tempo

      futuro = Investimento.valor_futuro(inicial, aporte, taxa, tempo)
      investido = Investimento.total_investido(inicial, aporte, tempo)
      ganho = futuro - investido
      if lower.match?(/rendimento/)
        return build("Rendimento com aportes", text,
                     "inicial = #{fmt_money(inicial)}, aporte = #{fmt_money(aporte)}/mês, i = #{fmt_pct(taxa)} a.m., n = #{fmt_num(tempo)} meses",
                     fmt_money(ganho),
                     ["Valor futuro: VF = VP(1+i)^n + A·((1+i)^n − 1)/i = #{fmt_money(futuro)}.",
                      "Total investido: #{fmt_money(investido)}.",
                      "Rendimento: #{fmt_money(futuro)} − #{fmt_money(investido)} = #{fmt_money(ganho)}."],
                     latex: "R = #{fmt_num(ganho)}")
      end

      build("Valor futuro com aportes", text,
            "inicial = #{fmt_money(inicial)}, aporte = #{fmt_money(aporte)}/mês, i = #{fmt_pct(taxa)} a.m., n = #{fmt_num(tempo)} meses",
            fmt_money(futuro),
            ["VF = VP(1+i)^n + A·((1+i)^n − 1)/i.",
             "VF = #{fmt_money(futuro)}.",
             "Total investido: #{fmt_money(investido)}; rendimento: #{fmt_money(ganho)}."],
            latex: "VF = #{fmt_num(inicial)}(1 + #{fmt_num(taxa)})^{#{fmt_num(tempo)}} + #{fmt_num(aporte)}\\frac{(1 + #{fmt_num(taxa)})^{#{fmt_num(tempo)}} - 1}{#{fmt_num(taxa)}} = #{fmt_num(futuro)}")
    end

    # --------------------------------------------------------- análise
    def vpl_result(text)
      fluxos = extract_fluxos(text)
      taxa, = extract_rate(text)
      valor = Analise.vpl(fluxos, taxa)
      viavel = valor.positive? ? "viável (VPL > 0)" : valor.negative? ? "inviável (VPL < 0)" : "indiferente (VPL = 0)"
      build("VPL — valor presente líquido", text,
            "fluxo = [#{fluxos.map { |f| fmt_money(f) }.join(', ')}], taxa = #{fmt_pct(taxa)}",
            "#{fmt_money(valor)} — projeto #{viavel}",
            ["VPL = Σ CF_t / (1+i)^t.",
             "Fluxos descontados: #{fluxos.each_with_index.map { |f, t| "#{fmt_money(f / (1 + taxa)**t)}" }.join(' + ')}.",
             "VPL = #{fmt_money(valor)}: projeto #{viavel}."],
            latex: "VPL = \\sum_{t=0}^{#{fluxos.size - 1}} \\frac{CF_t}{(1 + #{fmt_num(taxa)})^t} = #{fmt_num(valor)}")
    end

    def tir_result(text)
      fluxos = extract_fluxos(text)
      valor = Analise.tir(fluxos)
      raise ArgumentError, "Não foi possível calcular a TIR desse fluxo (o fluxo precisa ter entradas e saídas)." unless valor

      build("TIR — taxa interna de retorno", text,
            "fluxo = [#{fluxos.map { |f| fmt_money(f) }.join(', ')}]",
            "#{fmt_pct(valor)} por período",
            ["A TIR é a taxa que zera o VPL: Σ CF_t / (1+TIR)^t = 0.",
             "Encontrada por bisseção: TIR = #{fmt_pct(valor)} por período.",
             "Compare com a taxa mínima de atratividade: se TIR > TMA, o projeto é viável."],
            latex: "TIR = #{fmt_num(valor)}")
    end

    def payback_result(text)
      fluxos = extract_fluxos(text)
      descontado = text.downcase.include?("descontado")
      resultado =
        if descontado
          taxa, = extract_rate(text)
          Analise.payback_descontado(fluxos, taxa)
        else
          Analise.payback_simples(fluxos)
        end
      tipo = descontado ? "descontado" : "simples"
      if resultado.nil?
        return build("Payback #{tipo}", text,
                     "fluxo = [#{fluxos.map { |f| fmt_money(f) }.join(', ')}]",
                     "o projeto não se paga",
                     ["O acumulado nunca fica positivo: o investimento não é recuperado."],
                     latex: "\\text{sem payback}")
      end

      periodo = resultado[:periodo]
      total = resultado[:periodo] + resultado[:fracao]
      build("Payback #{tipo}", text,
            "fluxo = [#{fluxos.map { |f| fmt_money(f) }.join(', ')}]",
            "#{fmt_num(total)} períodos",
            ["Acumulado antes do período #{periodo}: #{fmt_money(resultado[:acumulado_antes])}.",
             "O investimento é recuperado no período #{periodo} (#{fmt_num(total)} períodos no total)."],
            latex: "payback = #{fmt_num(total)}")
    end

    # ------------------------------------------------------------ helpers
    def fmt_money(valor)
      Formatacao.dinheiro(valor)
    end

    def fmt_pct(valor, casas: 2)
      Formatacao.percentual(valor, casas: casas)
    end

    def fmt_num(valor, casas: 10)
      Formatacao.numero(valor, casas: casas)
    end

    def build(operation, prompt, expression, result, steps, latex:)
      Result.new(operation: operation, prompt: prompt, expression: expression,
                 result: result, latex: latex, steps: steps)
    end
  end
end
