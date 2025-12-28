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
      class ScrollToXY
        attr_accessor :x, :y, :animation_type, :state

        def initialize(x, y, animation_type)
          @x = x
          @y = y
          @animation_type = animation_type
          @state = {}
        end

        def run(document)
          @state['clipping_state_before'] = document.clipping.get_state

          document.clipping.set_target(@x.to_i, @y.to_i, @animation_type)

          document.update_last_scrolling_movement
        end

        def undo(document)
          document.clipping.set_state(@state['clipping_state_before'])

          document.update_last_scrolling_movement
        end
      end
    end
  end
end
