# frozen_string_literal: true

RSpec.describe Capybara::Node::Element, "#accessible_name" do
  it "returns the accessible name of an element" do
    render <<~HTML
      <element1 id="el1" role="button" aria-labelledby="el2">content</element1>
      <element2 id="el2" hidden>
        <element3 id="el3" hidden>hello</element3>
      </element2>
    HTML
    expect(find_by_id("el1").accessible_name).to eq "hello"
  end

  it "returns no name as empty" do
    render <<~HTML
      <div>
        contents
      </div>
    HTML
    expect(find(:element, "div").accessible_name).to eq ""
  end

  it "finds an element again if it has been replaced", skip_driver: :rack_test do
    render <<~HTML
      <div id="container"><button id="target">Old</button></div>
    HTML
    target = find_by_id("target")
    page.execute_script(<<~JS)
      document.getElementById("container").innerHTML = '<a id="target" href="#">New</a>'
    JS
    expect(target.accessible_name).to eq "New"
  end
end
