<div align="center">

<img src="assets/logo.png" alt="Logo do ARA 311" width="190">

# ARA 311

### Um agente com uma função específica: **matemática financeira em Ruby**, passo a passo.

[![Ruby](https://img.shields.io/badge/Ruby-3.0%2B-CC342D?style=for-the-badge&logo=ruby&logoColor=white)](https://www.ruby-lang.org/)
[![Dependências](https://img.shields.io/badge/depend%C3%AAncias-zero-22c55e?style=for-the-badge)](#instala%C3%A7%C3%A3o)
[![Licença](https://img.shields.io/badge/licen%C3%A7a-MIT-f5c542?style=for-the-badge)](LICENSE)
[![Status](https://img.shields.io/badge/status-v0.1.0-4ade80?style=for-the-badge)](#roadmap)

**Juros · Taxas · Financiamento · Investimentos · VPL e TIR**

Projeto de **allyxzs**

<img src="assets/banner.png" alt="Banner do ARA 311" width="100%">

</div>

---

## ◆ O que é o ARA 311?

O **ARA 311** é um agente em **Ruby puro** — zero gems, só biblioteca
padrão — especializado em uma única área da matemática: **matemática
financeira**. Ele entende pedidos em português, resolve com **precisão
monetária** (`BigDecimal`, sem erro de ponto flutuante) e explica o
caminho até a resposta, sempre em **reais** (`R$ 1.234,56`).

```text
Você:  montante de 1000 a 1% ao mês por 12 meses
ARA:   R$ 1.126,83
       1. Aplico a fórmula M = C(1 + i)^n.
       2. M = R$ 1.000,00 · (1 + 1,00%)^12 = R$ 1.126,83.
       3. Juros: R$ 126,83.
```

Ele funciona de quatro formas, a partir do mesmo núcleo:

| Interface | Para quem | Como abrir |
|---|---|---|
| 🖥️ **CLI** | terminal e automação | `ara311 "montante de 1000 a 1% ao mês por 12 meses"` |
| 💬 **Conversa** | estudar sem sair do terminal | `ara311` |
| 🌐 **Web local** | uso visual, com exemplos clicáveis | `ara311 --serve` |
| 💎 **Biblioteca/gem** | embutir em outro projeto Ruby | `require "ara311"` |

---

## 🎬 Demonstração

<div align="center">
  <img src="assets/demo.gif" alt="GIF demonstrativo do ARA 311 calculando um montante" width="760">
  <br>
  <sub>O ARA 311 calculando <code>montante de 1000 a 1% ao mês por 12 meses</code>, com resultado em reais.</sub>
</div>

---

## 📸 Prints

### Interface web

![Interface web do ARA 311](assets/screenshot-web.png)

### Linha de comando

![CLI do ARA 311](assets/screenshot-cli.png)

### Investimento com aportes vs. sem aportes

![Evolução de um investimento de R$ 1.000 + R$ 500 por mês a 0,8% a.m.](assets/screenshot-stats.png)

> R$ 1.000 iniciais + R$ 500 por mês a 0,8% a.m. por 24 meses chegam a
> **R$ 14.382,32** — sem os aportes, os mesmos R$ 1.000 virariam apenas
> **R$ 1.210,75**. Aportar todo mês faz quase toda a diferença.

---

## 🧮 O que ele sabe resolver

### Juros simples e compostos

| Operação | Exemplo de pedido | Resultado |
|---|---|---|
| Montante (compostos) | `montante de 1000 a 1% ao mês por 12 meses` | `R$ 1.126,83` |
| Montante (simples) | `juros simples de 1000 a 2% ao mês por 6 meses` | `R$ 1.120,00` |
| Juros | `quantos juros em juros simples de 1000 a 2% ao mês por 6 meses` | `R$ 120,00` |
| Capital | `qual o capital para ter montante de 1126,83 a 1% ao mês em 12 meses` | `R$ 1.000,00` |
| Taxa | `qual a taxa para ter montante de 1126,83 com capital de 1000 em 12 meses` | `1,00% a.m.` |
| Tempo | `em quanto tempo 1000 vira montante de 1126,83 a 1% ao mês` | `12 meses` |
| Tempo para dobrar | `em quanto tempo dobrar 1000 a 1% ao mês` | `69,6607168936 meses` |

### Taxas

| Operação | Exemplo de pedido | Resultado |
|---|---|---|
| Nominal → efetiva | `taxa nominal de 12% ao ano com capitalização mensal` | `12,68% a.a.` |
| Taxa equivalente | `taxa mensal equivalente a 12% ao ano` | `0,95% a.m.` |
| Taxa equivalente | `taxa anual equivalente a 1% ao mês` | `12,68% a.a.` |
| Taxa real | `taxa real com nominal 10% e inflação 4%` | `5,77%` |

### Correção monetária e inflação

| Operação | Exemplo de pedido | Resultado |
|---|---|---|
| Inflação acumulada | `inflação acumulada de 2%, 3% e 1,5%` | `6,64%` |
| Correção monetária | `corrigir 1000 pela inflação acumulada de 8,5%` | `R$ 1.085,00` |

### Financiamento e parcelas

| Operação | Exemplo de pedido | Resultado |
|---|---|---|
| Parcela (Price) | `parcela de 10000 em 12 vezes a 2% ao mês` | `R$ 945,60 por mês` |
| Tabela SAC | `tabela SAC de 12000 em 12 vezes a 1% ao mês` | `1ª R$ 1.120,00 · última R$ 1.010,00 · juros R$ 780,00` |
| Tabela Price | `tabela price de 10000 em 12 vezes a 2% ao mês` | `12 parcelas de R$ 945,60` |
| Saldo devedor | `saldo devedor após 6 parcelas de um financiamento de 10000 em 12 vezes a 2% ao mês` | `R$ 5.296,69` |

### Investimentos

| Operação | Exemplo de pedido | Resultado |
|---|---|---|
| Valor futuro com aportes | `valor futuro com aporte mensal de 500 a 0,8% ao mês por 24 meses` | `R$ 13.171,58` |
| Rendimento com aportes | `rendimento com aporte mensal de 500 a 0,8% ao mês por 24 meses` | `R$ 1.171,58` |
| Tempo para a meta | `tempo para atingir 50000 com aporte de 1000 a 1% ao mês` | `40,7489071561 meses` |

### Análise de projetos

| Operação | Exemplo de pedido | Resultado |
|---|---|---|
| VPL | `VPL com taxa de 10% e fluxo -1000, 300, 400, 500` | `R$ -21,04 — projeto inviável (VPL < 0)` |
| TIR | `TIR do fluxo -1000, 300, 400, 500` | `8,90% por período` |
| Payback simples | `payback do fluxo -1000, 300, 400, 500` | `3,6 períodos` |
| Payback descontado | `payback descontado do fluxo -1000, 300, 400, 500 com taxa de 10%` | `o projeto não se paga` |

### Desconto de títulos

| Operação | Exemplo de pedido | Resultado |
|---|---|---|
| Desconto simples | `desconto simples de um título de 5000 a 3% ao mês por 2 meses` | `R$ 4.700,00` |
| Desconto composto | `desconto composto de um título de 5000 a 3% ao mês por 2 meses` | `R$ 4.704,50` |

### Notação aceita

- Valores em reais no formato brasileiro: `R$ 1.234,56`, `1000` ou
  `1.000,00` — o separador de milhares é o ponto e o decimal é a
  vírgula;
- Taxas como `1% ao mês`, `12% ao ano`, `0,8% a.m.` ou `2% a.a.`;
- Tempos como `12 meses`, `24 meses` ou `2 anos`;
- Fluxos de caixa como `-1000, 300, 400, 500` (use `;` entre valores
  com centavos, ex.: `-1000; 300,50; 400`);
- Taxas mensais e anuais são convertidas automaticamente quando o
  tempo está em outro período (taxa equivalente nos juros compostos,
  proporcional nos juros simples).

Erros são explicados em português, sem stack trace: falta de dados,
fluxo sem TIR e projeto que não se paga têm mensagens próprias.

---

## 🚀 Instalação

Requer **Ruby 3.0+** e mais nada — nenhuma gem é necessária.

```bash
# 1. Clone o repositório (ou extraia o .zip dele)
git clone <url-do-repositorio>
cd ara-311

# 2. Rode direto, sem instalar
./bin/ara311 "montante de 1000 a 1% ao mês por 12 meses"
```

> ⚠️ **Atenção ao subir pelo site do GitHub:** o upload via web perde o
> bit executável de `bin/ara311`. Depois de clonar, rode
> `chmod +x bin/ara311` — ou execute com `ruby bin/ara311`.

Para instalar como gem (comando `ara311` disponível no sistema):

```bash
gem build ara311.gemspec
gem install ./ara311-0.1.0.gem
ara311 --version
```

---

## 💻 Uso

### Pergunta única

```bash
ara311 "parcela de 10000 em 12 vezes a 2% ao mês"
```

```text
ARA 311 · Parcela (tabela Price)
  Entrada  : PV = R$ 10.000,00, i = 2,00% a.m., n = 12 parcelas
  Resultado: R$ 945,60 por mês
  Passo a passo:
    1. PMT = PV · i / (1 − (1+i)^−n).
    2. PMT = R$ 10.000,00 · 2,00% / (1 − (1 + 2,00%)^−12) = R$ 945,60.
    3. Total pago: R$ 11.347,15; total de juros: R$ 1.347,15.
  LaTeX    : PMT = \frac{10000 \cdot 0,02}{1 - (1 + 0,02)^{-12}} = 945,5959662295
```

### Modo conversa

```bash
ara311
```

```text
ARA 311 › VPL com taxa de 10% e fluxo -1000, 300, 400, 500
ARA 311 · VPL — valor presente líquido
  Resultado: R$ -21,04 — projeto inviável (VPL < 0)
```

### Saída em JSON ou LaTeX

```bash
ara311 --json "TIR do fluxo -1000, 300, 400, 500"
ara311 --latex "montante de 1000 a 1% ao mês por 12 meses"
# M = 1000(1 + 0,01)^{12} = 1126,825030132
```

### Interface web

```bash
ara311 --serve            # http://127.0.0.1:3110
ara311 --serve --port 8080
```

O servidor web é escrito com `TCPServer` da biblioteca padrão: sem
framework, sem build, sem CDN — funciona offline.

### Como biblioteca

```ruby
require "ara311"

agent = Ara311::Agent.new
result = agent.solve("montante de 1000 a 1% ao mês por 12 meses")

result.operation # => "Montante (juros compostos)"
result.result    # => "R$ 1.126,83"
result.steps     # => explicação passo a passo
result.latex     # => "M = 1000(1 + 0,01)^{12} = 1126,825030132"
result.to_h      # => hash pronto para JSON
```

Veja mais em [`examples/exemplos.sh`](examples/exemplos.sh).

---

## 🏗️ Como funciona

```mermaid
flowchart LR
    A["Pedido em português<br/>'parcela de 10000 em 12 vezes<br/>a 2% ao mês'"] --> B["Parser<br/>valores, taxas e prazos"]
    B --> C{"Intenção"}
    C --> D["Juros / taxas"]
    C --> E["Price / SAC"]
    C --> F["Investimentos"]
    C --> G["VPL / TIR / payback"]
    D & E & F & G --> H["Result<br/>resultado + passos + LaTeX"]
    H --> I["CLI"]
    H --> J["Web local"]
    H --> K["JSON / biblioteca"]
```

1. **Interpretação** — o agente identifica a operação pedida
   (*montante*, *parcela*, *VPL*, *TIR*, *taxa real*…) e extrai os
   valores, taxas e prazos do texto em português.
2. **Precisão monetária** — cada valor vira um `BigDecimal` do Ruby;
   dinheiro sai em `R$ 1.234,56` e números com até 10 casas decimais,
   sem notação científica.
3. **Motores especializados** — juros, taxas, amortização (Price e
   SAC), investimentos e análise de projetos, cada um em seu módulo.
4. **Explicação** — cada resposta carrega os passos, o resultado e o
   LaTeX no mesmo objeto `Result`, para todas as interfaces.

---

## 📁 Estrutura do projeto

```text
ara-311/
├── bin/
│   └── ara311               # executável
├── lib/
│   ├── ara311.rb            # entrada da biblioteca e versão
│   └── ara311/
│       ├── financeiro.rb    # formatação BR + juros + desconto + correção
│       ├── taxas.rb         # nominal/efetiva, equivalentes, taxa real
│       ├── amortizacao.rb   # Price, SAC e saldo devedor
│       ├── investimento.rb  # valor futuro, rendimento, tempo para a meta
│       ├── analise.rb       # VPL, TIR (bisseção) e payback
│       ├── agente.rb        # o agente: parser em português e operações
│       ├── cli.rb           # terminal, modo conversa, JSON e LaTeX
│       └── web.rb           # interface web local (TCPServer) + /api/solve
├── assets/
│   ├── logo.png             # logo (PNG)
│   ├── logo.svg             # logo (vetor)
│   ├── banner.png           # banner do README
│   ├── demo.gif             # GIF demonstrativo
│   ├── screenshot-web.png
│   ├── screenshot-cli.png
│   └── screenshot-stats.png
├── examples/
│   └── exemplos.sh
├── test/
│   └── test_ara311.rb
├── tools/
│   └── generate_assets.py   # regenera logo, prints e GIF
├── ara311.gemspec
├── Gemfile
├── Rakefile
├── .ruby-version
├── CHANGELOG.md
├── LICENSE
└── README.md
```

---

## 🧪 Testes

```bash
ruby -Itest test/test_ara311.rb
# ou, com Rake:
rake test
```

Os testes (Minitest, da biblioteca padrão) cobrem juros simples e
compostos com cada variável isolada, conversão de taxas, correção
monetária, desconto simples e composto, parcela Price, tabelas SAC e
Price, saldo devedor, valor futuro com aportes, rendimento, tempo para
a meta, VPL, TIR, payback simples e descontado, a formatação brasileira
e o formato da resposta (passos + LaTeX).

---

## 🎨 Assets

Logo, banner, prints e GIF são gerados por script — nada de arquivo
binário misterioso:

```bash
pip install pillow
python3 tools/generate_assets.py
```

> O gerador de assets usa Python/Pillow apenas como ferramenta de
> design. O ARA 311 em si é 100% Ruby.

---

## 🗺️ Roadmap

- [x] Juros simples e compostos, isolando qualquer variável
- [x] Taxas nominal/efetiva, equivalentes e real
- [x] Correção monetária e inflação acumulada
- [x] Tabela Price, tabela SAC e saldo devedor
- [x] Investimentos com aportes e tempo para a meta
- [x] VPL, TIR e payback simples e descontado
- [x] Desconto simples e composto
- [x] CLI, modo conversa, JSON, LaTeX e interface web local
- [x] Empacotamento como gem (`ara311.gemspec`)
- [ ] Sistema de amortização americano (juros + principal no fim)
- [ ] Comparador de financiamentos (Price vs. SAC lado a lado)
- [ ] Inflação por índice (IPCA) com série histórica
- [ ] Publicação no RubyGems

---

## 🤝 Contribuindo

1. Faça um fork e crie uma branch: `git checkout -b minha-melhoria`
2. Implemente e adicione testes em `test/`
3. Rode `ruby -Itest test/test_ara311.rb`
4. Abra um pull request contando o que mudou e por quê

Novas operações são especialmente bem-vindas — o ARA 311 cresce
operação por operação, sempre com explicação passo a passo e
precisão monetária.

---

## 👤 Autor

<div align="center">

**allyxzs**

*ARA 311 — matemática financeira em Ruby, passo a passo.*

<img src="assets/logo.png" alt="ARA 311" width="90">

</div>

---

## 📄 Licença

Distribuído sob a licença [MIT](LICENSE). Use, estude, modifique e
compartilhe — mantendo o aviso de copyright.
