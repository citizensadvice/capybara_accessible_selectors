# frozen_string_literal: true

module CapybaraAccessibleSelectors
  module DriverNodeExtensions; end
  module NodeElementExtensions; end
  module SeleniumNodeExtensions; end
  module RackTestNodeExtensions; end
  module CupriteNodeExtensions; end

  ::Capybara::Driver::Node.include DriverNodeExtensions
  ::Capybara::Node::Element.include NodeElementExtensions
  ::Capybara::Selenium::Node.include SeleniumNodeExtensions
  ::Capybara::RackTest::Node.include RackTestNodeExtensions
  ::Capybara::Node::Simple.include RackTestNodeExtensions

  # Cuprite is optional, so only extend it if it has already been loaded.
  # Support requires Cuprite 1.0, which depends on Ferrum 1.0
  if defined?(::Capybara::Cuprite::Node)
    if defined?(::Ferrum::VERSION) && Gem::Version.new(::Ferrum::VERSION) >= Gem::Version.new("1.0")
      ::Capybara::Cuprite::Node.include CupriteNodeExtensions
    else
      warn "capybara_accessible_selectors: Cuprite support requires Cuprite 1.0 or later and has not been enabled"
    end
  end
end

require "capybara_accessible_selectors/node/accessible_description"
require "capybara_accessible_selectors/node/accessible_name"
require "capybara_accessible_selectors/node/role"
