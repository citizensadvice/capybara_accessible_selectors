# frozen_string_literal: true

describe "has_validation_errors failure messages" do
  let(:matcher) { Capybara::RSpecMatchers::Matchers::HaveValidationErrors.new }

  it "uses evaluated outerHTML" do
    node = instance_double(Capybara::Node::Element)
    allow(node).to receive(:evaluate_script).with("this.outerHTML").and_return('<input required="" type="text">')
    allow(matcher).to receive(:all_invalid_elements).and_return([node])

    matcher.matches?(page) { nil }

    expect(matcher.failure_message).to eq 'expected <input required="" type="text"> to have no error'
  end

  it "falls back to native markup when the driver cannot run JavaScript" do
    node = instance_double(Capybara::Node::Element, native: '<input required="" type="text">')
    allow(node).to receive(:evaluate_script).and_raise(Capybara::NotSupportedByDriverError)
    allow(matcher).to receive(:all_invalid_elements).and_return([node])

    matcher.matches?(page) { nil }

    expect(matcher.failure_message).to eq 'expected <input required="" type="text"> to have no error'
  end

  it "uses native markup for a string node" do
    html = Capybara.string('<input aria-invalid="true" type="text">')

    matcher.matches?(html) { nil }

    expect(matcher.failure_message).to eq 'expected <input aria-invalid="true" type="text"> to have no error'
  end
end
