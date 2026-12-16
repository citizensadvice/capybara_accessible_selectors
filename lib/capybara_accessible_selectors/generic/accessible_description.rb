# frozen_string_literal: true

# https://www.w3.org/TR/accname-1.2/#mapping_additional_nd_description
# https://www.w3.org/TR/html-aam-1.0/#accessible-name-and-description-computation
# https://www.w3.org/TR/wai-aria-1.3/

module CapybaraAccessibleSelectors
  module Generic
    class AccessibleDescription
      # Computes the text of the aria-describedby targets in the browser, in one call,
      # following Chrome: text alternatives (aria-label, alt) are used, and hidden or inert
      # content within a visible target is skipped. Returns null if no target resolves.
      DESCRIBED_BY_SCRIPT = <<~JS
        (function (element) {
          var root = element.getRootNode();
          var ids = (element.getAttribute("aria-describedby") || "").split(/\\s+/).filter(Boolean);
          var targets = ids.map(function (id) {
            return root.getElementById ? root.getElementById(id) : document.getElementById(id);
          }).filter(Boolean);
          if (targets.length === 0) return null;

          function ancestorsOrSelf(node) {
            var list = [];
            for (var n = node; n && n.nodeType === 1; n = n.parentNode || (n.getRootNode() !== n && n.getRootNode().host)) list.push(n);
            return list;
          }

          function inert(node) {
            return ancestorsOrSelf(node).some(function (n) { return n.hasAttribute("inert"); });
          }

          function hidden(node) {
            var style = getComputedStyle(node);
            return node.getAttribute("aria-hidden") === "true" || node.hasAttribute("hidden") ||
              style.display === "none" || style.visibility === "hidden" || style.visibility === "collapse";
          }

          function targetHidden(node) {
            return ancestorsOrSelf(node).some(function (n) {
              return n.getAttribute("aria-hidden") === "true" || n.hasAttribute("hidden") ||
                getComputedStyle(n).display === "none";
            }) || getComputedStyle(node).visibility !== "visible";
          }

          function text(node, includeHidden) {
            if (node.nodeType === 3) return node.data;
            if (node.nodeType !== 1) return "";
            if (node.hasAttribute("inert")) return "";
            if (!includeHidden && hidden(node)) return "";

            var tag = node.localName;
            // An embedded control's value comes before its label, unless empty
            var value = "";
            if (tag === "textarea" || (tag === "input" && !/^(button|submit|reset|hidden|checkbox|radio|file|image)$/.test(node.type))) {
              value = node.type === "password" ? node.value.replace(/./g, "\u2022") : node.value;
            } else if (tag === "select") {
              value = Array.prototype.map.call(node.selectedOptions, function (o) { return o.text; }).join(" ");
            }
            if (value.trim()) return " " + value + " ";

            var label = (node.getAttribute("aria-label") || "").trim();
            if (label) return " " + label + " ";
            if (tag === "img" || tag === "area" || (tag === "input" && node.type === "image")) {
              return " " + (node.getAttribute("alt") || node.getAttribute("title") || "") + " ";
            }
            if (tag === "br") return " ";

            var content = Array.prototype.map.call(node.childNodes, function (child) {
              return text(child, includeHidden);
            }).join("");
            var display = getComputedStyle(node).display;
            // Only plain inline boxes run into their neighbours; inline-block and the like do not
            return display === "inline" || display === "contents" ? content : " " + content + " ";
          }

          return targets.map(function (target) {
            if (inert(target)) return "";
            return text(target, targetHidden(target));
          }).join(" ");
        })(arguments[0])
      JS

      def self.resolve(...)
        new(...).resolve
      end

      def initialize(node)
        @node = node
      end

      def resolve
        # A rough implementation that does not take account of
        # aria-hidden, inert, name prohibited,
        # or the full naming algorithm
        # Like Chrome, leave out elements that are not in the accessibility tree
        return if @node.tag_name == "input" && @node[:type].to_s.downcase == "hidden"
        # Selenium reports the controls property, so absent is "false"
        return if @node.tag_name == "audio" && [nil, "false"].include?(@node[:controls])

        @accessible_name = @node.accessible_name

        resolved = description_from_aria_described_by ||
                   description_from_attribute(:"aria-description") ||
                   description_from_host_language ||
                   description_from_attribute(:title)

        resolved == @accessible_name ? nil : resolved
      end

      private

      def description_from_aria_described_by
        return unless @node[:"aria-describedby"]

        # nil when no referenced element exists, so later sources apply;
        # a referenced element with no text still ends the search
        text = @node.driver.evaluate_script(DESCRIBED_BY_SCRIPT, @node)
        normalised(text) unless text.nil?
      end

      def description_from_host_language
        case @node.tag_name
        when "table"
          description_from_caption
        when "input"
          description_from_value if %w[button submit reset].include?(@node[:type])
        end
      end

      def description_from_caption
        caption = @node.find_xpath(XPath.child(:caption).to_s).first
        return unless caption

        # Like Chrome, an empty caption ends the search, but one used as the name does not
        text = normalised(caption.visible_text)
        return if text == @accessible_name

        text
      end

      def description_from_value
        value = description_from_attribute(:value)
        return if value == ""
        return if value == @accessible_name

        value
      end

      def description_from_attribute(name)
        value = @node[name]
        return unless value

        normalised(value)
      end

      def normalised(value)
        value.to_s.strip.gsub(/\s+/, " ")
      end
    end
  end
end
