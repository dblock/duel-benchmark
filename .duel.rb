# frozen_string_literal: true

# Duel runs the plugin on its own scripts in bench/, which use benchmark-ips and benchmark-memory.
Duel.configure do |c|
  c.library = 'duel/benchmark'
  c.use :benchmark, scripts: 'bench/*_bench.rb'
end
