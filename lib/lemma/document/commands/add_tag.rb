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
      class AddTag
        attr_accessor :tag_name, :state

        def initialize(tag_name)
          @tag_name = tag_name
          @state = {}
        end

        def run(document)
          char_nodes = document.selected_nodes.select { |node| node.type == 'char' }

          @state['affected_nodes'] = []
          char_nodes.each do |node|
            unless node.tags.include?(@tag_name)
              @state['affected_nodes'] << node
              node.tags.add(@tag_name)
            end
          end

          unless char_nodes.empty?
            first_para = document.ast.paragraph_no_offset(char_nodes[0])[0]
            last_para = document.ast.paragraph_no_offset(char_nodes[-1])[0]
            (first_para..last_para).each do |paragraph_no|
              document.ast.paragraphs[paragraph_no].invalidate
            end
            document.update_last_modified
          end
        end

        def undo(document)
          @state['affected_nodes'].each do |node|
            node.tags.delete(@tag_name)
          end

          unless @state['affected_nodes'].empty?
            first_para = document.ast.paragraph_no_offset(@state['affected_nodes'][0])[0]
            last_para = document.ast.paragraph_no_offset(@state['affected_nodes'][-1])[0]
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
