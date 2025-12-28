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
      class SetLink
        attr_accessor :nodes, :target, :state

        def initialize(nodes, target = nil)
          @nodes = nodes
          @target = target
          @state = {}
        end

        def run(document)
          @state['cursor_state_before'] = document.cursor.get_state

          prev_links = []
          @nodes.each do |node|
            prev_links << node.link
            node.link = @target
          end
          @state['nodes_and_prev_target'] = @nodes.zip(prev_links)

          unless @nodes.empty?
            first_para = document.ast.paragraph_no_offset(@nodes[0])[0]
            last_para = document.ast.paragraph_no_offset(@nodes[-1])[0]
            (first_para..last_para).each do |paragraph_no|
              document.ast.paragraphs[paragraph_no].invalidate
            end
            document.update_last_modified
          end
        end

        def undo(document)
          @state['nodes_and_prev_target'].each do |node, prev_link|
            node.link = prev_link
          end
          document.cursor.set_state(@state['cursor_state_before'])

          unless @nodes.empty?
            first_para = document.ast.paragraph_no_offset(@nodes[0])[0]
            last_para = document.ast.paragraph_no_offset(@nodes[-1])[0]
            (first_para..last_para).each do |paragraph_no|
              document.ast.paragraphs[paragraph_no].invalidate
            end
            document.update_last_modified
          end
        end
      end
    end
  end
end
