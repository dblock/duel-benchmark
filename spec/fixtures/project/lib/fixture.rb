# frozen_string_literal: true

module Fixture
  def self.parse(text) = text.split(',').map(&:to_i)
end
