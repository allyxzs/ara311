# Changelog

## 0.1.0 — primeira versão

- Agente ARA 311 em Ruby puro (zero gems), especializado em matemática financeira.
- Juros simples e compostos: montante, juros, capital, taxa e tempo (isola qualquer variável).
- Taxas: conversão nominal/efetiva, taxas equivalentes entre períodos e taxa real.
- Correção monetária e inflação acumulada.
- Financiamento: valor da parcela (tabela Price), tabela SAC completa e saldo devedor após k parcelas.
- Investimentos: valor futuro com aportes mensais, rendimento e tempo para atingir uma meta.
- Análise de projetos: VPL, TIR (por bisseção), payback simples e descontado.
- Desconto simples/comercial e desconto composto de títulos.
- Formatação monetária brasileira (R$ 1.234,56) e percentuais, com BigDecimal.
- Pedidos em português, com passo a passo e LaTeX.
- CLI com pergunta única, modo conversa, saída JSON e LaTeX.
- Interface web local em `http://127.0.0.1:3110` (TCPServer, sem framework).
- Empacotamento como gem e logo, banner, prints e GIF gerados por script.
