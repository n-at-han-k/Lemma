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
    class Document
      attr_accessor :last_modified, :last_cursor_movement, :last_scrolling_movement
      attr_accessor :id, :title, :ast, :cursor, :plaintext, :xml, :links
      attr_accessor :change_flag, :query_cache
      attr_accessor :command_manager, :layouter, :clipping, :plaintext_scanner, :links_scanner, :xml_scanner

      def initialize(id = nil)
        @last_modified = Time.now.to_f
        @last_cursor_movement = Time.now.to_f
        @last_scrolling_movement = Time.now.to_f

        @id = id
        @title = ''
        @ast = Root.new
        @cursor = Cursor.new(self, @ast[0], @ast[0])
        @plaintext = nil
        @xml = nil
        @links = Set.new

        @change_flag = {}
        @query_cache = {}

        @command_manager = CommandManager.new(self)
        @layouter = Layouter.new(self)
        @clipping = Clipping.new(self)
        @plaintext_scanner = PlaintextScanner.new(self)
        @links_scanner = LinksScanner.new(self)
        @xml_scanner = XMLScanner.new(self)
      end

      def start_undoable_action
        @command_manager.start_undoable_action
      end

      def end_undoable_action
        @command_manager.end_undoable_action
      end

      def undoable_action
        start_new_action = @command_manager.current_undoable_action.nil?
        @command_manager.start_undoable_action if start_new_action
        yield
        @command_manager.end_undoable_action if start_new_action
      end

      def insert_xml(xml)
        undoable_action do
          parser = Services::XMLParser.new

          if has_selection? && xml.include?('<placeholder marks="prev_selection"/>')
            unless has_multiple_lines_selected?
              prev_selection = selected_nodes
              prev_selection_xml = Services::XMLExporter.export_paragraph(prev_selection)
              start_idx = prev_selection_xml.index('>') + 1
              end_idx = prev_selection_xml.rindex('<')
              xml = xml.gsub('<placeholder marks="prev_selection"/>', prev_selection_xml[start_idx...end_idx])
            end
          end

          nodes = []
          paragraphs = parser.parse(xml)
          paragraphs.each do |paragraph|
            nodes += paragraph.nodes
          end

          selection_from = first_selection_bound
          selection_to = last_selection_bound
          node_before = selection_from.prev_in_parent
          node_after = selection_to

          delete_selected_nodes
          insert_nodes(@cursor.insert_node, nodes)

          paragraphs.each do |paragraph|
            if paragraph == paragraphs[0]
              next if node_before && node_before.type != 'eol'
              next if node_after.type != 'eol' && paragraphs.length == 1 && paragraphs[-1].nodes[-1].type != 'eol'
            elsif paragraph == paragraphs[-1]
              next if node_after != 'eol'
              next if node_before && node_before.type != 'eol' && paragraphs.length == 1 && paragraphs[-1].nodes[-1].type != 'eol'
            end
            next if paragraphs.length == 1 && paragraphs[-1].nodes[-1].type != 'eol' && !paragraph.style.start_with?('h')
            next if paragraphs.length == 1 && paragraphs[-1].nodes.length == 1 && paragraphs[-1].nodes[-1].type == 'eol'

            @command_manager.add_command('set_paragraph_style', paragraph.nodes[0].paragraph, paragraph.style)
            @command_manager.add_command('set_indentation_level', paragraph.nodes[0].paragraph, paragraph.indentation_level)
          end

          paragraphs.each do |paragraph|
            if paragraph.style == 'cl'
              paragraph_in_ast = paragraph.nodes[0].paragraph
              @command_manager.add_command('set_paragraph_state', paragraph_in_ast, paragraph.state)
            end
          end

          placeholder_found = false
          nodes.each do |node|
            node.flatten.each do |n|
              if n.type == 'placeholder'
                select_node(n)
                placeholder_found = true
                break
              end
            end
            break if placeholder_found
          end

          @command_manager.add_command('update_implicit_x_position')
        end
      end

      def insert_nodes(cursor, nodes)
        undoable_action do
          @command_manager.add_command('insert', cursor, nodes)
        end
      end

      def replace_max_string_before_cursor
        undoable_action do
          last_node = @cursor.insert_node.prev_in_parent
          first_node = last_node
          5.times do
            prev_node = first_node.prev_in_parent
            if prev_node && prev_node.type == 'char'
              first_node = prev_node
            else
              break
            end
          end

          subtree = @ast.get_subtree(first_node, last_node)
          chars = subtree.map { |node| node.value }.join
          if chars.length >= 2
            (chars.length - 1).times do |i|
              if Services::CharacterDB.has_replacement?(chars[i..-1])
                length = chars.length - i
                text = Services::XMLHelpers.escape(Services::CharacterDB.replacement(chars[i..-1]))
                xml = Services::XMLHelpers.embellish_with_link_and_tags(text, nil, first_node.tags)
                parser = Services::XMLParser.new

                nodes = []
                paragraphs = parser.parse(xml)
                paragraphs.each do |paragraph|
                  nodes += paragraph.nodes
                end

                @command_manager.add_command('delete', last_node.prev_in_parent(length), last_node)
                @command_manager.add_command('insert', last_node, nodes)
                @command_manager.add_command('move_cursor_to_node', last_node.next_in_parent)
                @command_manager.add_command('update_implicit_x_position')
                break
              end
            end
          end
        end
      end

      def delete_selected_nodes
        undoable_action do
          node_from = first_selection_bound
          node_to = last_selection_bound
          delete_nodes(node_from, node_to)
        end
      end

      def delete_nodes(node_from, node_to)
        undoable_action do
          @command_manager.add_command('delete', node_from, node_to)
        end
      end

      def resize_widget(node, new_width)
        return unless node.type == 'widget'
        undoable_action do
          @command_manager.add_command('resize_widget', node, new_width)
        end
      end

      def add_tag(tagname)
        undoable_action do
          @command_manager.add_command('add_tag', tagname)
        end
      end

      def remove_tag(tagname)
        undoable_action do
          @command_manager.add_command('remove_tag', tagname)
        end
      end

      def set_link(bounds, target)
        undoable_action do
          char_nodes = @ast.get_subtree(*bounds).select { |node| node.type == 'char' }
          @command_manager.add_command('set_link', char_nodes, target)
        end
      end

      def set_paragraph_style(paragraph, style)
        undoable_action do
          @command_manager.add_command('set_paragraph_style', paragraph, style)
        end
      end

      def set_indentation_level(paragraph, level)
        undoable_action do
          @command_manager.add_command('set_indentation_level', paragraph, level)
        end
      end

      def set_paragraph_state(paragraph, state)
        undoable_action do
          @command_manager.add_command('set_paragraph_state', paragraph, state)
        end
      end

      def set_insert_and_selection_node(new_insert, new_selection_bound = nil)
        @command_manager.add_command('move_cursor_to_node', new_insert, new_selection_bound)
      end

      def move_cursor_to_xy(x, y, do_selection)
        @command_manager.add_command('move_cursor_to_xy', x, y, do_selection)
      end

      def select_node(node)
        next_node = node.next_in_parent
        @command_manager.add_command('move_cursor_to_node', node, next_node)
      end

      def update_implicit_x_position
        @command_manager.add_command('update_implicit_x_position')
      end

      def scroll_insert_on_screen(window_height, animation_type = nil)
        insert_node = @cursor.insert_node
        insert_position = get_absolute_xy(insert_node.layout)

        content_offset = Services::LayoutInfo.normal_document_offset
        insert_y = insert_position[1] + content_offset
        insert_height = insert_node.layout['height']
        scrolling_offset_y = current_scrolling_offsets[1]
        content_height = height + Services::LayoutInfo.document_padding_bottom + Services::LayoutInfo.normal_document_offset + ApplicationState::ApplicationState.value('title_buttons_height')

        new_position = if window_height <= 0
                         [0, 0]
                       elsif get_absolute_xy(line_layout_at_y(insert_position[1]))[1] == 0
                         [0, 0]
                       elsif insert_y < scrolling_offset_y
                         if insert_height > window_height
                           [0, insert_y - window_height + insert_height]
                         else
                           [0, insert_y]
                         end
                       elsif insert_position[1] >= height - insert_height && content_height >= window_height
                         [0, height + content_offset + Services::LayoutInfo.document_padding_bottom - window_height]
                       elsif insert_y > scrolling_offset_y - insert_height + window_height
                         [0, insert_y - window_height + insert_height]
                       else
                         @clipping.target_offsets
                       end

        if new_position[0] != @clipping.target_x || new_position[1] != @clipping.target_y
          @command_manager.add_command('scroll_to_xy', *new_position, animation_type)
        end
      end

      def scroll_to_xy(x, y, animation_type = nil)
        @command_manager.add_command('scroll_to_xy', x, y, animation_type)
      end

      def undo
        @command_manager.undo
      end

      def redo
        @command_manager.redo
      end

      def update_last_modified
        @change_flag.each_key { |client| @change_flag[client] = true }
        @last_modified = Time.now.to_f
        @last_cursor_movement = Time.now.to_f
        @query_cache = {}
      end

      def update_last_cursor_movement
        @last_cursor_movement = Time.now.to_f
        @query_cache = {}
      end

      def update_last_scrolling_movement
        @last_scrolling_movement = Time.now.to_f
        @query_cache = {}
      end

      def update
        @layouter.update
        @plaintext_scanner.update
        @links_scanner.update
        @xml_scanner.update
      end

      def has_changed?(client)
        @change_flag[client] = true unless @change_flag.key?(client)
        result = @change_flag[client]
        @change_flag[client] = false
        result
      end

      def has_multiple_lines_selected?
        @query_cache['multiple_lines_selected'] ||= selected_nodes.any? { |node| node.type == 'eol' }
        @query_cache['multiple_lines_selected']
      end

      def cursor_at_paragraph_start?
        @query_cache['cursor_at_paragraph_start'] ||= (@cursor.insert_node == @cursor.insert_node.paragraph_start)
        @query_cache['cursor_at_paragraph_start']
      end

      def cursor_inside_link?
        @query_cache['cursor_inside_link'] ||= (!has_selection? && @cursor.insert_node.inside_link?)
        @query_cache['cursor_inside_link']
      end

      def links_inside_selection?
        @query_cache['links_inside_selection'] ||= selected_nodes.any? { |node| !node.link.nil? }
        @query_cache['links_inside_selection']
      end

      def whole_selection_is_one_link?
        @query_cache['whole_selection_is_one_link'] ||= begin
          nodes = selected_nodes
          links_inside_selection? && nodes.all? { |node| node.link == nodes[0].link }
        end
        @query_cache['whole_selection_is_one_link']
      end

      def widget_selected?
        @query_cache['widget_selected'] ||= begin
          nodes = selected_nodes
          nodes.length == 1 && nodes[0].type == 'widget'
        end
        @query_cache['widget_selected']
      end

      def selected_widget_is_max?
        @query_cache['selected_widget_is_max'] ||= begin
          nodes = selected_nodes
          widget_selected? && (nodes[0].value.width == Services::LayoutInfo.max_layout_width || !nodes[0].value.resizable?)
        end
        @query_cache['selected_widget_is_max']
      end

      def selected_widget_is_min?
        @query_cache['selected_widget_is_min'] ||= begin
          nodes = selected_nodes
          widget_selected? && (nodes[0].value.width == nodes[0].value.minimum_width || !nodes[0].value.resizable?)
        end
        @query_cache['selected_widget_is_min']
      end

      def insert_node
        @cursor.insert_node
      end

      def selection_node
        @cursor.selection_node
      end

      def insert_parent_is_root?
        @query_cache['insert_parent_is_root'] ||= (@cursor.insert_node.parent.type == 'root')
        @query_cache['insert_parent_is_root']
      end

      def has_selection?
        @query_cache['has_selection'] ||= @cursor.has_selection?
        @query_cache['has_selection']
      end

      def selected_nodes
        @query_cache['selected_nodes'] ||= @ast.get_subtree(insert_node, selection_node)
        @query_cache['selected_nodes']
      end

      def first_selection_bound
        @query_cache['selection_bounds'] ||= @cursor.first_and_last_node
        @query_cache['selection_bounds'][0]
      end

      def last_selection_bound
        @query_cache['selection_bounds'] ||= @cursor.first_and_last_node
        @query_cache['selection_bounds'][1]
      end

      def implicit_x_position
        @cursor.implicit_x_position
      end

      def can_undo?
        @query_cache['can_undo'] ||= @command_manager.can_undo?
        @query_cache['can_undo']
      end

      def can_redo?
        @query_cache['can_redo'] ||= @command_manager.can_redo?
        @query_cache['can_redo']
      end

      def height
        @query_cache['height'] ||= @ast.paragraphs[-1].layout['y'] + @ast.paragraphs[-1].layout['height']
        @query_cache['height']
      end

      def width
        @ast.paragraphs[0].layout['width']
      end

      def current_scrolling_offsets
        @clipping.current_offsets
      end

      def link_at_xy(x, y)
        layout = leaf_layout_at_xy(x, y)
        layout ? layout['node'].link : nil
      end

      def get_ancestors(layout)
        ancestors = []
        while layout['parent']
          ancestors << layout['parent']
          layout = layout['parent']
        end
        ancestors
      end

      def leaf_layout_at_xy(x, y)
        line = line_layout_at_y(y)
        return nil unless line

        if y >= line['y'] + line['parent']['y'] && y < line['y'] + line['parent']['y'] + line['height']
          @layouter.flatten_layout(line).each do |layout|
            next unless layout['node']
            next unless %w[char widget placeholder eol end].include?(layout['node'].type)

            layout_x, layout_y = get_absolute_xy(layout)
            if x >= layout_x && x <= layout_x + layout['width'] && y >= layout_y && y <= layout_y + layout['height']
              return layout
            end
          end
        end
        nil
      end

      def cursor_holding_layout_close_to_xy(x, y)
        x = 0 if y < 0
        x = Services::LayoutInfo.max_layout_width if y > height

        hbox = line_layout_at_y(y)
        if y >= hbox['y'] + hbox['parent']['y'] && y < hbox['y'] + hbox['parent']['y'] + hbox['height']
          @layouter.flatten_layout(hbox).each do |layout|
            next unless layout['type'] == 'hbox'

            layout_x, layout_y = get_absolute_xy(layout)
            if x >= layout_x && x <= layout_x + layout['width'] &&
               y >= layout_y && y <= layout_y + layout['height'] &&
               get_ancestors(layout).include?(hbox)
              hbox = layout
            end
          end
        end

        closest_layout = nil
        min_distance = 10_000
        hbox['children'].each do |layout|
          layout_x, _layout_y = get_absolute_xy(layout)
          distance = (layout_x - x).abs
          if distance < min_distance
            closest_layout = layout
            min_distance = distance
          end
        end

        closest_layout
      end

      def line_layout_at_y(y)
        if y < 0
          @ast.paragraphs[0].layout['children'][0]
        elsif y > height
          @ast.paragraphs[-1].layout['children'][-1]
        else
          @ast.paragraphs.each do |paragraph|
            if y >= paragraph.layout['y'] && y < paragraph.layout['y'] + paragraph.layout['height']
              adjusted_y = y - paragraph.layout['y']
              paragraph.layout['children'].each do |line|
                if adjusted_y >= line['y'] && adjusted_y < line['y'] + line['height']
                  return line
                end
              end
            end
          end
          nil
        end
      end

      def get_absolute_xy(layout)
        x = 0
        y = 0
        while layout
          x += layout['x']
          y += layout['y']
          layout = layout['parent']
        end
        [x, y]
      end
    end
  end
end
