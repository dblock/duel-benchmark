# frozen_string_literal: true

# Writes assets/logo.svg: two crossed swords over an amber pivot, for a duel.
# Run it from the project root: ruby assets/generate_logo.rb

RUBY_RED = '#CC342D'
INK = '#2B2F3A'
STEEL = '#AEB6C2'
AMBER = '#F2A33A'
PIVOT = [100, 96].freeze

def sword(angle)
  <<~SVG
    <g transform="rotate(#{angle} #{PIVOT.join(' ')})">
      <polygon points="94,26 100,6 106,26 106,130 94,130" fill="#{STEEL}" stroke="#{INK}" stroke-width="4" stroke-linejoin="round"/>
      <line x1="100" y1="30" x2="100" y2="122" stroke="#{INK}" stroke-width="2" stroke-linecap="round" opacity="0.45"/>
      <rect x="76" y="130" width="48" height="11" rx="4" fill="#{RUBY_RED}" stroke="#{INK}" stroke-width="4"/>
      <rect x="95" y="141" width="10" height="30" fill="#{INK}"/>
      <circle cx="100" cy="178" r="9" fill="#{RUBY_RED}" stroke="#{INK}" stroke-width="4"/>
    </g>
  SVG
end

svg = <<~SVG
  <svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 200 200" width="200" height="200" role="img" aria-labelledby="title">
    <title id="title">duel-benchmark-ips: two crossed swords</title>
    #{sword(-40)}
    #{sword(40)}
    <circle cx="#{PIVOT[0]}" cy="#{PIVOT[1]}" r="10" fill="#{AMBER}" stroke="#{INK}" stroke-width="4"/>
  </svg>
SVG

File.write(File.join(__dir__, 'logo.svg'), svg)
