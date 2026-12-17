# frozen_string_literal: true

RSpec.describe CapybaraAccessibleSelectors::BrowserPlatform do
  def session_for(driver)
    instance_double(Capybara::Session, driver:)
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

    expect(described_class.command_modifier(session_for(Capybara::Cuprite::Driver.allocate))).to eq :meta
  end

  it "falls back to the host OS for other drivers" do
    stub_const("RbConfig::CONFIG", RbConfig::CONFIG.merge("host_os" => "darwin24"))

    expect(described_class.command_modifier(session_for(Capybara::RackTest::Driver.allocate))).to eq :meta
  end

  it "uses Control on hosts other than macOS" do
    stub_const("RbConfig::CONFIG", RbConfig::CONFIG.merge("host_os" => "linux-gnu"))

    expect(described_class.command_modifier(session_for(Capybara::RackTest::Driver.allocate))).to eq :control
  end
end
