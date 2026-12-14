# frozen_string_literal: true

Duel.configure do |c|
  c.library = 'fixture'
  c.use :ips, scripts: 'bench/**/*.rb'
end
