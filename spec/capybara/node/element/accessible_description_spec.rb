# frozen_string_literal: true

RSpec.describe Capybara::Node::Element, "#accessible_description" do
  describe "aria-describedby" do
    it "returns an accessible name from aria-describedby" do
      render <<~HTML
        <div role="group" aria-describedby="id2 id1" data-test-id="test">Contents</div>
        <span id="id1">description</span>
        <span id="id2">Accessible</span>
      HTML

      expect(find(:test_id, "test").accessible_description).to eq "Accessible description"
    end

    it "joins aria-describedby references in id list order" do
      render <<~HTML
        <div role="group" aria-describedby="a c b" data-test-id="test">Contents</div>
        <span id="a">A</span>
        <span id="b">B</span>
        <span id="c">C</span>
      HTML

      expect(find(:test_id, "test").accessible_description).to eq "A C B"
    end

    it "excludes hidden text if description block is not hidden" do
      render <<~HTML
        <button aria-describedby="id" data-test-id="test">xxx</button>
        <div id="id">
          foo
          <span hidden>a</span>
          <span style="display:none">c</span>
          <span style="visibility:hidden">d</span>
        </div>
      HTML

      expect(find(:test_id, "test").accessible_description).to eq "foo"
    end

    it "includes hidden text if description block is hidden" do
      render <<~HTML
        <button aria-describedby="id" data-test-id="test">xxx</button>
        <div id="id" hidden>
          foo
          <span hidden>a</span>
          <span aria-hidden="true">b</span>
          <span style="display:none">c</span>
          <span style="visibility:hidden">d</span>
        </div>
      HTML

      expect(find(:test_id, "test").accessible_description).to eq "foo a b c d"
    end

    it "uses the alt of an image in the referenced element" do
      render <<~HTML
        <button aria-describedby="id" data-test-id="test">Go</button>
        <span id="id"><img alt="Pending approval" src="x.png"></span>
      HTML

      expect(find(:test_id, "test").accessible_description).to eq "Pending approval"
    end

    it "uses aria-label of an element in the referenced element" do
      render <<~HTML
        <button aria-describedby="id" data-test-id="test">Go</button>
        <span id="id"><span aria-label="Label">x</span></span>
      HTML

      expect(find(:test_id, "test").accessible_description).to eq "Label"
    end

    it "excludes aria-hidden content in a visible referenced element" do
      render <<~HTML
        <button aria-describedby="id" data-test-id="test">Go</button>
        <div id="id">Hint <span aria-hidden="true">is required</span></div>
      HTML

      expect(find(:test_id, "test").accessible_description).to eq "Hint"
    end

    it "excludes inert content in a visible referenced element" do
      render <<~HTML
        <button aria-describedby="id" data-test-id="test">Go</button>
        <div id="id">Hint <span inert>is required</span></div>
      HTML

      expect(find(:test_id, "test").accessible_description).to eq "Hint"
    end

    it "separates content at a line break" do
      render <<~HTML
        <button aria-describedby="id" data-test-id="test">Go</button>
        <div id="id">Line one<br>Line two</div>
      HTML

      expect(find(:test_id, "test").accessible_description).to eq "Line one Line two"
    end

    it "joins inline content without spaces and block content with spaces" do
      render <<~HTML
        <button aria-describedby="id" data-test-id="test">Go</button>
        <div id="id">Hint<b>!</b><div>a</div><div>b</div></div>
      HTML

      expect(find(:test_id, "test").accessible_description).to eq "Hint! a b"
    end

    it "masks the value of a password field in the referenced element" do
      render <<~HTML
        <button aria-describedby="id" data-test-id="test">Go</button>
        <div id="id">Pass <input type="password" value="s3cret"></div>
      HTML

      expect(find(:test_id, "test").accessible_description).to eq "Pass ••••••"
    end

    it "uses the value of a labelled field in the referenced element" do
      render <<~HTML
        <button aria-describedby="id" data-test-id="test">Go</button>
        <div id="id">Count <input aria-label="Label" value="2"> <select aria-label="Label"><option>One</option></select></div>
      HTML

      expect(find(:test_id, "test").accessible_description).to eq "Count 2 One"
    end

    it "uses the aria-label of an empty field in the referenced element" do
      render <<~HTML
        <button aria-describedby="id" data-test-id="test">Go</button>
        <div id="id">Count <input aria-label="Label" value=""></div>
      HTML

      expect(find(:test_id, "test").accessible_description).to eq "Count Label"
    end

    it "separates inline-block content with spaces" do
      render <<~HTML
        <button aria-describedby="id" data-test-id="test">Go</button>
        <div id="id"><span style="display:inline-block">Due</span><span>today</span></div>
      HTML

      expect(find(:test_id, "test").accessible_description).to eq "Due today"
    end

    it "does not follow aria-describedby within a referenced element" do
      render <<~HTML
        <button aria-describedby="id" data-test-id="test">Go</button>
        <div id="id">Outer <span aria-describedby="nested">in</span></div>
        <span id="nested">Nested</span>
      HTML

      expect(find(:test_id, "test").accessible_description).to eq "Outer in"
    end

    it "resolves ids with CSS special characters" do
      render <<~HTML
        <button aria-describedby="a.b" data-test-id="test">Go</button>
        <span id="a.b">description</span>
      HTML

      expect(find(:test_id, "test").accessible_description).to eq "description"
    end

    it "uses the browser's computed description, including generated content",
       skip_driver: %i[selenium_chrome selenium rack_test safari firefox_aurora edge chrome_canary] do
      render <<~HTML
        <style>#id::before { content: "Generated "; }</style>
        <button aria-describedby="id" data-test-id="test">Go</button>
        <span id="id">text</span>
      HTML

      expect(find(:test_id, "test").accessible_description).to eq "Generated text"
    end

    it "handles missing ids" do
      render <<~HTML
        <div role="group" aria-describedby="id2 id1" data-test-id="test">Contents</div>
        <span id="id2">Accessible</span>
      HTML

      expect(find(:test_id, "test").accessible_description).to eq "Accessible"
    end

    it "does not use if matching the accessible name" do
      render <<~HTML
        <div role="group" aria-labelledby="id" aria-describedby="id" data-test-id="test">Contents</div>
        <span id="id">xxx</span>
      HTML

      expect(find(:test_id, "test").accessible_description).to eq ""
    end
  end

  describe "aria-description" do
    it "returns an accessible description from aria-description" do
      render <<~HTML
        <div role="group" aria-description="Accessible description" data-test-id="test" title="title">Contents</div>
      HTML

      expect(find(:test_id, "test").accessible_description).to eq "Accessible description"
    end

    it "uses aria-description if aria-describedby is empty" do
      render <<~HTML
        <div role="group" aria-describedby="" aria-description="Accessible description" data-test-id="test">Contents</div>
      HTML

      expect(find(:test_id, "test").accessible_description).to eq "Accessible description"
    end

    it "uses aria-description if no aria-describedby id resolves" do
      render <<~HTML
        <div role="group" aria-describedby="missing" aria-description="Accessible description" data-test-id="test">Contents</div>
      HTML

      expect(find(:test_id, "test").accessible_description).to eq "Accessible description"
    end

    it "does not use aria-description if the referenced element is empty" do
      render <<~HTML
        <div role="group" aria-describedby="id" aria-description="Accessible description" data-test-id="test">Contents</div>
        <span id="id"> </span>
      HTML

      expect(find(:test_id, "test").accessible_description).to eq ""
    end

    it "does not use if matching the accessible name" do
      render <<~HTML
        <div role="group" title="title" aria-description="title" data-test-id="test">Contents</div>
      HTML

      expect(find(:test_id, "test").accessible_description).to eq ""
    end
  end

  describe "native" do
    %w[button submit reset].each do |type|
      context "with an <input> type #{type}" do
        it "calculates from value" do
          render <<~HTML
            <label for="id1">label</label>
            <input type="#{type}" id="id1" value="value" title="foo">
          HTML

          expect(find(:element, "input").accessible_description).to eq "value"
        end

        it "does not use if matching the accessible name" do
          render <<~HTML
            <input type="#{type}" value="value" title="title">
          HTML

          expect(find(:element, "input").accessible_description).to eq "title"
        end
      end
    end

    context "with an <table>" do
      it "uses the caption" do
        render <<~HTML
          <table title="title" aria-label="xxx">
            <caption>caption</caption>
            <tr><td>cell</td><td>cell</td></tr>
            <tr><td>cell</td><td>cell</td></tr>
          </table>
        HTML

        expect(find(:element, "table").accessible_description).to eq "caption"
      end

      it "does not use the title if the caption is empty" do
        render <<~HTML
          <table title="title" aria-label="xxx">
            <caption></caption>
            <tr><td>cell</td><td>cell</td></tr>
            <tr><td>cell</td><td>cell</td></tr>
          </table>
        HTML

        expect(find(:element, "table").accessible_description).to eq ""
      end

      it "does not use the caption if the accessible name" do
        render <<~HTML
          <table title="title">
            <caption>caption</caption>
            <tr><td>cell</td><td>cell</td></tr>
            <tr><td>cell</td><td>cell</td></tr>
          </table>
        HTML

        expect(find(:element, "table").accessible_description).to eq "title"
      end
    end
  end

  describe "tooltip" do
    it "calculates from title" do
      render <<~HTML
        <article aria-label="xxx" title="title">
          Contents
        </article>
      HTML

      expect(find(:element, "article").accessible_description).to eq "title"
    end

    it "does not return an accessible description from tooltip if an empty aria-description is supplied" do
      render <<~HTML
        <div aria-label="xxx" role="group" aria-description="" title="title" data-test-id="test">Contents</div>
      HTML

      expect(find(:test_id, "test").accessible_description).to eq ""
    end

    it "does not use if matching the accessible name" do
      render <<~HTML
        <div role="group" title="title" data-test-id="test">Contents</div>
      HTML

      expect(find(:test_id, "test").accessible_description).to eq ""
    end
  end

  describe "elements without a role" do
    %w[date time color].each do |type|
      it "returns a description for an <input> type #{type}" do
        render <<~HTML
          <input type="#{type}" aria-describedby="id" data-test-id="test">
          <span id="id">Format</span>
        HTML

        expect(find(:test_id, "test").accessible_description).to eq "Format"
      end
    end

    it "returns a description for a <time>" do
      render <<~HTML
        <time aria-describedby="id" data-test-id="test">noon</time>
        <span id="id">Format</span>
      HTML

      expect(find(:test_id, "test").accessible_description).to eq "Format"
    end

    it "returns no description for an <input> type hidden" do
      render <<~HTML
        <input type="hidden" aria-describedby="id" data-test-id="test">
        <span id="id">Format</span>
      HTML

      expect(find(:test_id, "test", visible: :all).accessible_description).to eq ""
    end

    it "returns no description for an <audio> without controls" do
      render <<~HTML
        <audio aria-description="description" data-test-id="test"></audio>
      HTML

      expect(find(:test_id, "test", visible: :all).accessible_description).to eq ""
    end

    it "returns a description for an <audio> with controls" do
      render <<~HTML
        <audio controls aria-description="description" data-test-id="test"></audio>
      HTML

      expect(find(:test_id, "test", visible: :all).accessible_description).to eq "description"
    end

    it "drops the description of a role-less control when it equals the name" do
      render <<~HTML
        <input type="date" aria-label="Format" aria-describedby="id" data-test-id="test">
        <span id="id">Format</span>
      HTML

      expect(find(:test_id, "test").accessible_description).to eq ""
    end

    it "does not use a title that is the name of an element with a name-prohibited role" do
      render <<~HTML
        <abbr title="expanded" data-test-id="test">ab</abbr>
      HTML

      expect(find(:test_id, "test").accessible_description).to eq ""
    end
  end
end
