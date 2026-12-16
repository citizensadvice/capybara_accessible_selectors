# frozen_string_literal: true

require "capybara_accessible_selectors/nokogiri/accessible_role"
require "capybara_accessible_selectors/nokogiri/helpers"

# https://www.w3.org/TR/accname-1.2/#mapping_additional_nd_description
# https://www.w3.org/TR/html-aam-1.0/#accessible-name-and-description-computation
# https://www.w3.org/TR/wai-aria-1.3/

module CapybaraAccessibleSelectors
  module Nokogiri
    class AccessibleDescription
      include Helpers

      def self.resolve(...)
        new(...).resolve
      end

      def initialize(node)
        @node = node
      end

      def resolve
        return nil if inert?(@node)
        return nil if !@include_hidden && (hidden?(@node) || aria_hidden?(@node))
        return nil unless describable?

        # Like Chrome, any role can have a description, and a name is still
        # computed for the comparison below when the role prohibits one
        @accessible_name = AccessibleName.new(@node, ignore_role: true).resolve

        description = description_from_aria_described_by ||
                      description_from_aria_description ||
                      description_from_host_language ||
                      description_from_tooltip

        @accessible_name == description ? nil : description
      end

      private

      def description_from_aria_described_by
        return if @recurse
        return unless @node.has_attribute?("aria-describedby")

        targets = @node[:"aria-describedby"].to_s.split(R_WHITE_SPACE).filter_map do |id|
          next if id == ""

          @node.document.at_xpath(XPath.anywhere[XPath.attr(:id) == id].to_s)
        end
        # nil when no referenced element exists, so later sources apply;
        # a referenced element with no text still ends the search
        return if targets.empty?

        parts = targets.filter_map do |found|
          recurse_name(found, within_label: true, include_hidden: hidden?(found) || aria_hidden?(found))
        end
        normalised_description(parts.join(" "))
      end

      def description_from_aria_description
        return if @recurse
        return unless @node.has_attribute?("aria-description")

        normalised_description(@node[:"aria-description"])
      end

      def description_from_host_language
        return if @recurse

        case @node.node_name
        when "table"
          description_from_caption
        when "input"
          description_from_value if %w[button submit reset].include?(@node[:type])
        end
      end

      def description_from_tooltip
        normalised_description(@node[:title])
      end

      def description_from_value
        value = normalised_description(@node[:value])

        return if ["", @accessible_name].include?(value)

        value
      end

      def description_from_caption
        node = @node.children.find { _1.node_name == "caption" }
        return unless node

        # Like Chrome, an empty caption ends the search, but one used as the name does not
        caption = recurse_name(node).to_s
        return if caption == @accessible_name

        caption
      end

      def recurse_name(node, within_label: false, include_hidden: @include_hidden)
        AccessibleName.resolve(node, recurse: true, within_label:, include_hidden:, visited: Set[@node])
      end

      def block?(node)
        BLOCK_ELEMENTS.include?(node.node_name)
      end

      # Elements Chrome leaves out of the accessibility tree
      def describable?
        return false if @node.node_name == "input" && @node[:type].to_s.downcase == "hidden"
        return false if %w[rp rt wbr].include?(@node.node_name)
        return false if @node.node_name == "audio" && !@node.has_attribute?("controls")

        true
      end

      def normalised_description(value)
        value.to_s.strip.gsub(/\s+/, " ")
      end
    end
  end
end
