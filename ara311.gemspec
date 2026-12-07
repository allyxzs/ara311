# frozen_string_literal: true

require_relative "lib/ara311"

Gem::Specification.new do |spec|
  spec.name = "ara311"
  spec.version = Ara311::VERSION
  spec.authors = ["allyxzs"]
  spec.summary = "ARA 311 — agente especializado em matemática financeira"
  spec.description = "Juros, taxas, financiamento, investimentos e análise de projetos em Ruby, " \
                     "com pedidos em português e explicação passo a passo."
  spec.license = "MIT"
  spec.required_ruby_version = ">= 3.0"
  spec.files = Dir["lib/**/*.rb", "bin/*", "README.md", "LICENSE"]
  spec.bindir = "bin"
  spec.executables = ["ara311"]
  spec.require_paths = ["lib"]
end
