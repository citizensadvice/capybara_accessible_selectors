# frozen_string_literal: true

require "rbconfig"

module CapybaraAccessibleSelectors
  # The modifier for shortcuts such as select all: Cmd on an Apple platform,
  # Ctrl elsewhere. With Selenium the browser under test decides, since a grid
  # can run it on another OS than this host.
  module BrowserPlatform
    module_function

    def command_modifier(session)
      apple?(session) ? :meta : :control
    end

    def apple?(session)
      platform_name(session).match?(/mac|darwin|ios/i)
    end

    # Selenium reports the platform of a possibly remote browser. Cuprite is
    # left to the host OS: Ferrum turns the host's select-all chord (Cmd on
    # macOS, Ctrl elsewhere) into the CDP selectAll command, whatever OS the
    # browser runs on.
    def platform_name(session)
      reported = selenium_platform_name(session.driver).to_s
      reported.empty? ? RbConfig::CONFIG["host_os"] : reported
    end

    def selenium_platform_name(driver)
      return unless defined?(::Capybara::Selenium::Driver) && driver.is_a?(::Capybara::Selenium::Driver)

      driver.browser.capabilities.platform_name
    end
  end
end
