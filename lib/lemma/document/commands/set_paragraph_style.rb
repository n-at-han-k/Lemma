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
  module Document
    module Commands
      class SetParagraphStyle
        attr_accessor :paragraph, :style, :state

        def initialize(paragraph, style)
          @paragraph = paragraph
          @style = style
          @state = {}
        end

        def run(document)
          @state['previous_style'] = @paragraph.style

          @paragraph.style = @style
          @paragraph.invalidate

          document.update_last_modified
        end

        def undo(document)
          @paragraph.style = @state['previous_style']
          @paragraph.invalidate

          document.update_last_modified
        end
      end
    end
  end
end
