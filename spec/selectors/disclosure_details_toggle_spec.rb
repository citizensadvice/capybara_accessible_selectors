# frozen_string_literal: true

describe "Disclosure details toggle state" do
  it "keeps an open details open when expanding" do
    render "<details open><summary>Help</summary>Content</details>"

    toggle_disclosure("Help", expand: true)

    expect(page).to have_selector :disclosure, "Help", expanded: true
  end

  it "closes an open details when collapsing" do
    render "<details open><summary>Help</summary>Content</details>"

    toggle_disclosure("Help", expand: false)

    expect(page).to have_selector :disclosure, "Help", expanded: false
  end

  it "keeps a closed details closed when collapsing" do
    render "<details><summary>Help</summary>Content</details>"

    toggle_disclosure("Help", expand: false)

    expect(page).to have_selector :disclosure, "Help", expanded: false
  end

  it "opens a closed details when expanding" do
    render "<details><summary>Help</summary>Content</details>"

    toggle_disclosure("Help", expand: true)

    expect(page).to have_selector :disclosure, "Help", expanded: true
  end

  it "treats any open attribute value as open when expanding" do
    render '<details open="false"><summary>Help</summary>Content</details>'

    toggle_disclosure("Help", expand: true)

    expect(page).to have_selector :disclosure, "Help", expanded: true
  end

  it "treats any open attribute value as open when collapsing" do
    render '<details open="false"><summary>Help</summary>Content</details>'

    toggle_disclosure("Help", expand: false)

    expect(page).to have_selector :disclosure, "Help", expanded: false
  end

  it "checks the open attribute regardless of the details' visibility" do
    render <<~HTML
      <details open style="visibility:hidden">
        <summary style="visibility:visible">Help</summary>
        Content
      </details>
    HTML

    find(:element, :summary, text: "Help", visible: :all).toggle_disclosure(expand: true)

    expect(page).to have_selector :element, :details, open: true, visible: :all
  end
end
