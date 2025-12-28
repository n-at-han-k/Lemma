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
    class NodeTypeDB
      class << self
        def can_hold_cursor?(node)
          !%w[mathlist list root].include?(node.type)
        end

        def focus_on_click?(node)
          %w[widget placeholder].include?(node.type)
        end

        def whitespace?(node)
          node.type == 'eol' || (node.type == 'char' && node.value.match?(/\s/))
        end

        def subscript?(node)
          return false if node.parent.type == 'root'

          if node.parent.parent.type == 'mathscript'
            return node.parent == node.parent.parent[0]
          end
          false
        end

        def superscript?(node)
          return false if node.parent.type == 'root'

          if node.parent.parent.type == 'mathscript'
            return node.parent == node.parent.parent[1]
          end
          if node.parent.parent.type == 'mathroot'
            return node.parent == node.parent.parent[1]
          end
          false
        end

        def in_fraction?(node)
          return false if node.parent.type == 'root'
          node.parent.parent.type == 'mathfraction'
        end
      end
    end
  end
end
