# frozen_string_literal: true

require "capybara_accessible_selectors/nokogiri/accessible_description"
require "capybara_accessible_selectors/generic/accessible_description"

module CapybaraAccessibleSelectors
  module DriverNodeExtensions
    def accessible_description
      raise NotImplementedError
    end
  end

  module NodeElementExtensions
    def accessible_description
      synchronize { base.accessible_description }
    end
  end

  module SeleniumNodeExtensions
    def accessible_description
      Generic::AccessibleDescription.resolve(self) || ""
    end
  end

  module RackTestNodeExtensions
    def accessible_description
      Nokogiri::AccessibleDescription.resolve(native) || ""
    end
  end

  module CupriteNodeExtensions
    def accessible_description
      # Chrome's own computed description. A node outside the accessibility tree has none
      description = node.ax_node&.description.to_s.strip.gsub(/\s+/, " ")
      # Match the other drivers by dropping a description that repeats the name
      description == accessible_name ? "" : description
    end
  end
end
