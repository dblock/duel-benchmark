# frozen_string_literal: true

require 'spec_helper'

RSpec.describe Duel::Ips do
  it 'has a version' do
    expect(Duel::Ips::VERSION).to match(/\A\d+\.\d+\.\d+\z/)
  end
end
