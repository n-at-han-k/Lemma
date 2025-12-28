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
      class MoveCursorToXY
        attr_accessor :x, :y, :do_selection, :state

        def initialize(x, y, do_selection = false)
          @x = x
          @y = y
          @do_selection = do_selection
          @state = {}
        end

        def run(document)
          @state['cursor_state_before'] = document.cursor.get_state

          layout = document.cursor_holding_layout_close_to_xy(@x, @y)

          if @do_selection
            document.cursor.move_insert_to_node_with_selection(layout['node'])
          else
            document.cursor.move_insert_to_node(layout['node'])
          end

          document.update_last_cursor_movement
        end

        def undo(document)
          document.cursor.set_state(@state['cursor_state_before'])

          document.update_last_cursor_movement
        end
      end
    end
  end
end
