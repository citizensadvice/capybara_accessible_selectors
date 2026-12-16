# frozen_string_literal: true

RSpec.describe CapybaraAccessibleSelectors::BrowserPlatform do
  def session_for(driver)
    instance_double(Capybara::Session, driver:)
  end

  def cuprite_driver(user_agent)
    Capybara::Cuprite::Driver.allocate.tap do |driver|
      version = instance_double(Ferrum::Browser::VersionInfo, user_agent:)
      allow(driver).to receive(:browser).and_return(instance_double(Ferrum::Browser, version:))
    end
  end

  def selenium_driver(platform_name)
    Capybara::Selenium::Driver.allocate.tap do |driver|
      capabilities = instance_double(Selenium::WebDriver::Remote::Capabilities, platform_name:)
      allow(driver).to receive(:browser).and_return(instance_double(Selenium::WebDriver::Driver, capabilities:))
    end
  end

  it "uses the platform a Selenium browser reports" do
    stub_const("RbConfig::CONFIG", RbConfig::CONFIG.merge("host_os" => "linux-gnu"))

    expect(described_class.command_modifier(session_for(selenium_driver("mac")))).to eq :meta
  end

  it "follows Ferrum's host OS mapping for Cuprite, whatever the browser's platform" do
    # Ferrum turns the host's select-all chord into the CDP selectAll command
    stub_const("RbConfig::CONFIG", RbConfig::CONFIG.merge("host_os" => "darwin24"))
    user_agent = "Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0"

    expect(described_class.command_modifier(session_for(cuprite_driver(user_agent)))).to eq :meta
  end

  it "falls back to the host OS for other drivers" do
    stub_const("RUBY_PLATFORM", "java")
    stub_const("RbConfig::CONFIG", RbConfig::CONFIG.merge("host_os" => "darwin24"))

    expect(described_class.command_modifier(session_for(Capybara::RackTest::Driver.allocate))).to eq :meta
  end

  it "uses Control on hosts other than macOS" do
    stub_const("RbConfig::CONFIG", RbConfig::CONFIG.merge("host_os" => "linux-gnu"))

    expect(described_class.command_modifier(session_for(Capybara::RackTest::Driver.allocate))).to eq :control
  end
end
