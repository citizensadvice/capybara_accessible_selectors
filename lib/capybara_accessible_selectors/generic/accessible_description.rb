# frozen_string_literal: true

# https://www.w3.org/TR/accname-1.2/#mapping_additional_nd_description
# https://www.w3.org/TR/html-aam-1.0/#accessible-name-and-description-computation
# https://www.w3.org/TR/wai-aria-1.3/

module CapybaraAccessibleSelectors
  module Generic
    class AccessibleDescription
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
        @accessible_name = @node.accessible_name

        resolved = description_from_aria_described_by ||
                   description_from_attribute(:"aria-description") ||
                   description_from_host_language ||
                   description_from_attribute(:title)

        resolved == @accessible_name ? nil : resolved
      end

      private

      def description_from_aria_described_by
        described_by = @node[:"aria-describedby"]
        return unless described_by

        ids = described_by.split(/\s+/).compact
        normalised(elements_by_ids_in_order(ids).map { _1.visible? ? _1.visible_text : _1.all_text }.join(" "))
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
        text = normalised(@node.find_xpath(XPath.child(:caption).to_s).first&.visible_text)
        return if text == ""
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

      def elements_by_ids_in_order(ids)
        return [] if ids.nil? || ids.empty?

        # Like getElementById, the first element in document order wins for a duplicate id
        by_id = {}
        @node.find_xpath(XPath.anywhere[ids.map { |id| XPath.attr(:id) == id }.reduce(:|)].to_s)
             .each { |n| by_id[n[:id]] ||= n }
        ids.filter_map { |id| by_id[id] }
      end
    end
  end
end
