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
    class LayoutInfo
      class << self
        def max_layout_width
          670
        end

        def title_width
          500
        end

        def title_height
          54
        end

        def subtitle_height
          51
        end

        def document_padding_left
          48
        end

        def document_padding_bottom
          120
        end

        def document_padding_top
          48
        end

        def normal_document_offset
          153 # padding + title
        end

        def indentation(paragraph_style, indentation_level = 0)
          indent = case paragraph_style
                   when 'ul', 'ol', 'cl'
                     36
                   else
                     0
                   end
          indent + (indentation_level * 36)
        end

        def ul_bullet_padding
          16
        end

        def ol_bullet_padding
          12
        end

        def min_image_size
          16
        end
      end
    end
  end
end
