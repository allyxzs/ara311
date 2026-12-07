#!/bin/sh
# Exemplos de uso do ARA 311.
# Rode da raiz do projeto:
#   sh examples/exemplos.sh

BIN=./bin/ara311

"$BIN" "montante de 1000 a 1% ao mês por 12 meses"
echo
"$BIN" "juros simples de 1000 a 2% ao mês por 6 meses"
echo
"$BIN" "parcela de 10000 em 12 vezes a 2% ao mês"
echo
"$BIN" "tabela SAC de 12000 em 12 vezes a 1% ao mês"
echo
"$BIN" "valor futuro com aporte mensal de 500 a 0,8% ao mês por 24 meses"
echo
"$BIN" "VPL com taxa de 10% e fluxo -1000, 300, 400, 500"
echo
"$BIN" "TIR do fluxo -1000, 300, 400, 500"
echo
"$BIN" "taxa nominal de 12% ao ano com capitalização mensal"
