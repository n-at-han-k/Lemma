# frozen_string_literal: true

# Copyright (C) 2017-present Robert Griesel
# This program is free software: you can redistribute it and/or modify
# it under the terms of the GNU General Public License as published by
# the Free Software Foundation, either version 3 of the License, or
# (at your option) any later version.
#
# This program is distributed in the hope that it will be useful,
# but WITHOUT ANY WARRANTY; without even the implied warranty of
# MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See the
# GNU General Public License for more details.
#
# You should have received a copy of the GNU General Public License
# along with this program. If not, see <http://www.gnu.org/licenses/>

module Lemma
  module Services
    module XMLHelpers
      ESCAPE_MAP = {
        '<' => '&lt;',
        '>' => '&gt;',
        '&' => '&amp;',
        "'" => '&apos;',
        '"' => '&quot;'
      }.freeze

      class << self
        def escape(text)
          text.gsub(/[<>&'"]/) { |char| ESCAPE_MAP[char] }
        end

        def unescape(text)
          text.gsub('&lt;', '<')
              .gsub('&gt;', '>')
              .gsub('&amp;', '&')
              .gsub('&apos;', "'")
              .gsub('&quot;', '"')
        end

        def embellish_with_link_and_tags(xml, link, tags)
          xml = "<em>#{xml}</em>" if tags.include?('italic')
          xml = "<strong>#{xml}</strong>" if tags.include?('bold')
          xml = "<a href=\"#{escape(link)}\">#{xml}</a>" if link
          xml
        end
      end
    end
  end
end
