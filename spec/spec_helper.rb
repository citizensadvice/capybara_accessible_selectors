# frozen_string_literal: true

ENV["APP_ENV"] = "test"

Warning[:deprecated] = true
Warning[:performance] = true if RUBY_VERSION >= "3.3.0"

require "debug"
require "capybara/rspec"
require "capybara/cuprite"
require "selenium-webdriver"
require "capybara_accessible_selectors"
require "sinatra"

# Suppress gecko driver warnings
# https://github.com/teamcapybara/capybara/issues/2779
Selenium::WebDriver.logger.ignore(:clear_local_storage, :clear_session_storage)

set :public_folder, "./spec/fixtures"

class Object
  # Provide a way to enter debug when the calling context is a C function
  # This is generally the case with selectors
  def _enter_debug(*args, **kwargs)
    binding.b # rubocop:disable Lint/Debugger
  end
end

module CapybaraAccessibleSelectors
  class TestApplication < Sinatra::Application
    get "/pages/new" do
      erb <<~HTML
        <!doctype html>
        <html>
          <head><meta charset="UTF-8" /><%= params[:head] %></head>
          <body><%= params[:body] %></body>
        </html>
      HTML
    end
  end
end

class String
  def squish
    strip.gsub(/[[:space:]]+/, " ")
  end
end

Capybara.configure do |config|
  config.server = :puma, { Silent: true }
  config.test_id = "data-test-id"
  config.app = CapybaraAccessibleSelectors::TestApplication
end

Capybara.register_driver :selenium_chrome_headless do |app|
  options = Selenium::WebDriver::Chrome::Options.new.tap do |opts|
    opts.add_argument("--headless=new")
    # Workaround https://bugs.chromium.org/p/chromedriver/issues/detail?id=2650&q=load&sort=-id&colspec=ID%20Status%20Pri%20Owner%20Summary
    opts.add_argument("--disable-site-isolation-trials")

    # https://github.com/teamcapybara/capybara/issues/2796#issuecomment-2678172710
    opts.add_argument("disable-background-timer-throttling")
    opts.add_argument("disable-backgrounding-occluded-windows")
    opts.add_argument("disable-renderer-backgrounding")
  end

  Capybara::Selenium::Driver.new(
    app,
    browser: :remote,
    url: ENV.fetch("SELENIUM_REMOTE_URL", "http://localhost:4444"),
    options: options
  )
end

Capybara.register_driver :selenium_firefox_headless do |app|
  options = Selenium::WebDriver::Options.firefox
  options.add_argument("-headless")

  Capybara::Selenium::Driver.new(
    app,
    browser: :remote,
    url: ENV.fetch("SELENIUM_REMOTE_URL", "http://localhost:4444"),
    options: options
  )
end

Capybara.register_driver :cuprite_chrome_headless do |app|
  Capybara::Cuprite::Driver.new(app, browser_name: :chrome)
end

driver = ENV.fetch("CAPYBARA_DRIVER", "rack_test").to_sym

case driver
when :selenium_chrome_headless, :selenium_firefox_headless
  Capybara.server_host = "0.0.0.0"
  Capybara.server_port = 3001
  Capybara.app_host = "http://#{IPSocket.getaddress(Socket.gethostname)}:3001"
end

Capybara.default_driver = driver

RSpec.configure do |config|
  config.expect_with :rspec do |expectations|
    expectations.syntax = :expect
    expectations.max_formatted_output_length = 1000
  end

  config.define_derived_metadata do |metadata|
    metadata[:type] = :feature
  end

  config.before do |example|
    next if ENV["IGNORE_DRIVER_SKIPS"]

    current_driver = Capybara.current_driver.to_s.gsub(/_headless$/, "").to_sym
    skip_driver = Array(example.metadata[:skip_driver])

    next unless skip_driver.include?(current_driver)

    skip "not compatible with current driver"
  end

  config.include(Module.new do
    def render(html)
      visit("/pages/new?body=#{CGI.escape(html.strip)}")
    end

    def render_in_head(html)
      visit("/pages/new?head=#{CGI.escape(html.strip)}")
    end
  end)
end

Capybara::Node::Base.prepend(Module.new do
  def synchronize(seconds = nil, *, **)
    start_time = Time.now
    super
  rescue Capybara::ElementNotFound => e
    seconds ||= Capybara.default_max_wait_time
    unless seconds.zero? || Time.now - start_time <= seconds
      stack = caller.select { _1.start_with?(Dir.pwd) }.map { _1.slice(Dir.pwd.length..) }.drop(1)
      warn("selector has timed out #{stack}")
    end
    raise e
  end
end)
