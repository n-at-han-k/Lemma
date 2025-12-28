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
      class MoveCursorToNode
        attr_accessor :insert, :selection_bound, :state

        def initialize(insert, selection_bound = nil)
          @insert = insert
          @selection_bound = selection_bound || insert
          @state = {}
        end

        def run(document)
          @state['cursor_state_before'] = document.cursor.get_state

          document.cursor.set_insert_selection_nodes(@insert, @selection_bound)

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
