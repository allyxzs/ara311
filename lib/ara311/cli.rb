# frozen_string_literal: true

require "json"
require "optparse"

module Ara311
  # Interface de linha de comando do ARA 311.
  class CLI
    BANNER = <<~TEXT

         ____    ___    ___       _____ __  _____
        / __ \\  /   |  /   |     |__  // / / <  /
       / /_/ / / /| | / /| |      /_ </ / / // /
      / _, _/ / ___ |/ ___ |    ___/ / /_/ // /
     /_/ |_| /_/  |_/_/  |_|   /____/\\____//_/
            matemática financeira em Ruby
    TEXT

    EXAMPLES = [
      "montante de 1000 a 1% ao mês por 12 meses",
      "juros simples de 1000 a 2% ao mês por 6 meses",
      "parcela de 10000 em 12 vezes a 2% ao mês",
      "tabela SAC de 12000 em 12 vezes a 1% ao mês",
      "valor futuro com aporte mensal de 500 a 0,8% ao mês por 24 meses",
      "VPL com taxa de 10% e fluxo -1000, 300, 400, 500",
      "TIR do fluxo -1000, 300, 400, 500",
      "taxa nominal de 12% ao ano com capitalização mensal"
    ].freeze

    def self.run(argv, out: $stdout, err: $stderr)
      options = { json: false, latex: false, serve: false, port: 3110 }
      parser = OptionParser.new do |opts|
        opts.banner = "Uso: ara311 [opções] \"pedido\""
        opts.on("--json", "Resposta em JSON") { options[:json] = true }
        opts.on("--latex", "Mostra só o LaTeX do resultado") { options[:latex] = true }
        opts.on("--serve", "Sobe a interface web local") { options[:serve] = true }
        opts.on("--port PORTA", Integer, "Porta da interface web") { |port| options[:port] = port }
        opts.on("--version", "Mostra a versão") do
          out.puts "ARA 311 #{VERSION}"
          return 0
        end
        opts.on("-h", "--help", "Mostra esta ajuda") do
          out.puts opts
          return 0
        end
      end
      prompt = parser.parse(argv).join(" ")

      if options[:serve]
        Web.serve(port: options[:port], out: out)
        return 0
      end

      agent = Agent.new
      return answer(agent, prompt, options, out, err) unless prompt.empty?

      out.puts BANNER
      out.puts "Exemplos:"
      EXAMPLES.each { |example| out.puts "  • #{example}" }
      out.puts "\nDigite 'sair' para encerrar.\n\n"
      loop do
        out.print "ARA 311 › "
        line = $stdin.gets
        break if line.nil?

        line = line.dup.force_encoding("UTF-8").strip
        break if %w[sair exit quit].include?(line.downcase)
        next if line.empty?

        answer(agent, line, options, out, err)
        out.puts
      end
      0
    end

    def self.answer(agent, prompt, options, out, err)
      result = agent.solve(prompt)
      if options[:json]
        out.puts JSON.pretty_generate(result.to_h)
      elsif options[:latex]
        out.puts result.latex
      else
        out.puts result.render
      end
      0
    rescue ArgumentError => e
      err.puts "Não consegui resolver isso: #{e.message}"
      1
    end
  end
end
