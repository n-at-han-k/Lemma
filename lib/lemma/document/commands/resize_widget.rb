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
      class ResizeWidget
        attr_accessor :node, :width, :state

        def initialize(node, width)
          @node = node
          @width = width.to_i
          @state = {}
        end

        def run(document)
          @state['width_before'] = nil

          widget = @node.value
          @state['width_before'] = widget.width
          widget.width = @width

          @node.paragraph.invalidate
          document.update_last_modified
        end

        def undo(document)
          if @state['width_before']
            widget = @node.value
            widget.width = @state['width_before']
          end

          @node.paragraph.invalidate
          document.update_last_modified
        end
      end
    end
  end
end
