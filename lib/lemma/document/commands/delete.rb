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
      class Delete
        attr_accessor :node_from, :node_to, :state

        def initialize(node_from, node_to)
          @node_from = node_from
          @node_to = node_to
          @state = {}
        end

        def run(document)
          @state['cursor_state_before'] = document.cursor.get_state
          @state['deleted_nodes'] = []

          @node_from.paragraph.invalidate
          @node_to.paragraph.invalidate

          if @node_from.parent == @node_to.parent
            @state['deleted_nodes'] = @node_from.parent.remove_range(@node_from, @node_to)
            document.cursor.set_insert_selection_nodes(@node_to, @node_to)
          end

          document.update_last_modified
        end

        def undo(document)
          @node_to.paragraph.invalidate

          @node_to.parent.insert_before(@node_to, @state['deleted_nodes'])

          document.cursor.set_state(@state['cursor_state_before'])

          document.update_last_modified
        end
      end
    end
  end
end
