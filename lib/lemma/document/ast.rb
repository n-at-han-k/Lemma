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
    class Root
      include Enumerable

      attr_accessor :parent, :paragraphs, :type

      def initialize
        @parent = nil
        end_node = Node.new('end')
        end_node.parent = self
        @paragraphs = [Paragraph.new([end_node])]
        @type = 'root'
        @current_iter_index = [-1, -1]
      end

      def insert_before(child, nodes)
        paragraph_no, offset = paragraph_no_offset(child)
        orig_offset = offset

        nodes.each do |node|
          if node.type == 'eol'
            @paragraphs[paragraph_no].nodes.insert(offset, node)

            new_paragraph = Paragraph.new(@paragraphs[paragraph_no].nodes[(offset + 1)..-1])
            new_paragraph.style = @paragraphs[paragraph_no].style
            new_paragraph.indentation_level = @paragraphs[paragraph_no].indentation_level
            new_paragraph.state = @paragraphs[paragraph_no].state if orig_offset == 0

            @paragraphs.insert(paragraph_no + 1, new_paragraph)
            @paragraphs[paragraph_no].nodes = @paragraphs[paragraph_no].nodes[0..offset]

            paragraph_no += 1
            offset = 0
          else
            @paragraphs[paragraph_no].nodes.insert(offset, node)
            offset += 1
          end

          node.parent = self
        end
      end

      def append(node)
        @paragraphs[-1].nodes.insert(-1, node)
        if node.type == 'eol'
          new_paragraph = Paragraph.new([@paragraphs[-1].nodes[-1]])
          @paragraphs.push(new_paragraph)
          @paragraphs[-2].nodes.pop
        end

        node.parent = self
      end

      def append_paragraph(paragraph)
        @paragraphs[-1].style = paragraph.style
        @paragraphs[-1].indentation_level = paragraph.indentation_level
        @paragraphs[-1].state = paragraph.state

        paragraph.nodes.each do |node|
          @paragraphs[-1].nodes.insert(-1, node)
          node.parent = self
          if node.type == 'eol'
            @paragraphs.push(Paragraph.new([@paragraphs[-1].nodes[-1]]))
            @paragraphs[-2].nodes.pop
          end
        end
      end

      def remove(nodes)
        nodes.each do |node|
          @paragraphs.each_with_index do |paragraph, i|
            if paragraph.nodes.include?(node)
              paragraph.nodes.delete(node)
              if node.type == 'eol'
                if @paragraphs[i].nodes.empty?
                  @paragraphs[i].style = @paragraphs[i + 1].style
                  @paragraphs[i].indentation_level = @paragraphs[i + 1].indentation_level
                end
                @paragraphs[i] = Paragraph.new(paragraph.nodes + @paragraphs[i + 1].nodes)
                @paragraphs.delete_at(i + 1)
              elsif @paragraphs[i].nodes.empty?
                @paragraphs.delete_at(i)
              end
              break
            end
          end
        end
      end

      def remove_range(first_node, last_node)
        paragraph_no_1, offset_1 = paragraph_no_offset(first_node)
        paragraph_no_2, offset_2 = paragraph_no_offset(last_node)

        if paragraph_no_1 != paragraph_no_2
          nodes = []
          nodes += @paragraphs[paragraph_no_1].nodes[offset_1..-1]
          @paragraphs[(paragraph_no_1 + 1)...paragraph_no_2].each do |paragraph|
            nodes += paragraph.nodes
          end
          nodes += @paragraphs[paragraph_no_2].nodes[0...offset_2]

          @paragraphs[paragraph_no_1].nodes = @paragraphs[paragraph_no_1].nodes[0...offset_1] + @paragraphs[paragraph_no_2].nodes[offset_2..-1]

          if offset_1 == 0
            @paragraphs[paragraph_no_1].style = @paragraphs[paragraph_no_2].style
            @paragraphs[paragraph_no_1].indentation_level = @paragraphs[paragraph_no_2].indentation_level
          end

          @paragraphs.slice!((paragraph_no_1 + 1)..(paragraph_no_2))
        else
          nodes = @paragraphs[paragraph_no_1].nodes[offset_1...offset_2]
          @paragraphs[paragraph_no_1].nodes.slice!(offset_1...offset_2)
        end

        nodes
      end

      def index(node)
        count = 0
        @paragraphs.each do |paragraph|
          if paragraph.nodes.include?(node)
            count += paragraph.nodes.index(node)
            return count
          end
          count += paragraph.nodes.length
        end
        nil
      end

      def paragraph_no_offset(node)
        @paragraphs.each_with_index do |paragraph, i|
          if paragraph.nodes.include?(node)
            return [i, paragraph.nodes.index(node)]
          end
        end
        nil
      end

      def index_to_paragraph_no_offset(idx)
        return [0, 0] if idx == 0

        idx += length if idx < 0

        @paragraphs.each_with_index do |paragraph, i|
          if idx < paragraph.nodes.length
            return [i, idx]
          end
          idx -= paragraph.nodes.length
        end
        [0, 0]
      end

      def get_position
        Position.new
      end

      def get_subtree(node1, node2)
        pos1 = node1.get_position
        pos2 = node2.get_position

        pos1, pos2 = [pos1, pos2].minmax
        parent = get_node_at_position(pos1[0...-1])

        parent[pos1[-1]...pos2[-1]]
      end

      def copy
        Root.new
      end

      def length
        @paragraphs.sum { |paragraph| paragraph.nodes.length }
      end

      def each
        return to_enum(:each) unless block_given?

        @paragraphs.each do |paragraph|
          paragraph.nodes.each do |node|
            yield node
          end
        end
      end

      def [](key)
        if key.is_a?(Range)
          return [] if key.size == 0

          index_1 = key.begin
          index_2 = key.end
          index_2 -= 1 if key.exclude_end?

          paragraph_no_1, offset_1 = index_to_paragraph_no_offset(index_1)
          paragraph_no_2, offset_2 = index_to_paragraph_no_offset(index_2 + 1)

          if paragraph_no_1 != paragraph_no_2
            nodes = []
            nodes += @paragraphs[paragraph_no_1].nodes[offset_1..-1]
            @paragraphs[(paragraph_no_1 + 1)...paragraph_no_2].each do |paragraph|
              nodes += paragraph.nodes
            end
            nodes += @paragraphs[paragraph_no_2].nodes[0...offset_2]
          else
            nodes = @paragraphs[paragraph_no_1].nodes[offset_1...offset_2]
          end
          nodes
        else
          paragraph_no, offset = index_to_paragraph_no_offset(key)
          @paragraphs[paragraph_no].nodes[offset]
        end
      end

      def ancestors
        []
      end

      def flatten
        result = [self]
        @paragraphs.each do |paragraph|
          paragraph.nodes.each do |child|
            result += child.flatten
          end
        end
        result
      end

      def get_node_at_position(pos)
        node = self
        pos.each do |idx|
          node = node[idx]
        end
        node
      end

      def get_link_bounds_and_targets
        current_target = nil
        current_bounds = [nil, nil]
        result = []

        each do |node|
          current_bounds[1] = node
          if current_target != node.link
            if current_bounds[0] && current_target
              result << [[current_bounds[0], current_bounds[1]], current_target]
            end
            current_bounds[0] = node
          end
          current_target = node.link
        end

        if current_bounds[0] && current_target
          result << [[current_bounds[0], current_bounds[1]], current_target]
        end

        result
      end

      def to_s
        'root'
      end

      def validate
        @paragraphs.each do |paragraph|
          paragraph.nodes.each do |child|
            valid_types = %w[char placeholder eol widget mathscript mathfraction mathroot end]
            return false unless valid_types.include?(child.type)
            return false unless child.validate
          end
        end
        true
      end
    end

    class Paragraph
      attr_accessor :nodes, :layout, :xml, :style, :indentation_level, :state

      def initialize(nodes = [])
        @nodes = nodes
        @layout = nil
        @xml = nil
        @style = 'p'
        @indentation_level = 0
        @state = nil
      end

      def invalidate
        @layout = nil
        @xml = nil
      end
    end

    class Node
      include Enumerable

      attr_accessor :parent, :children, :type, :value, :tags, :link, :layout

      def initialize(type_str, value = nil)
        @parent = nil
        @children = []
        @type = type_str
        @value = value
        @tags = Set.new
        @link = nil
        @layout = nil
      end

      def insert_before(child, nodes)
        nodes.each do |node|
          idx = index(child)
          @children.insert(idx, node)
          node.parent = self
        end
      end

      def append(node)
        @children.insert(@children.length, node)
        node.parent = self
      end

      def remove(nodes)
        nodes.each do |node|
          @children.delete(node)
        end
      end

      def remove_range(first_node, last_node)
        index_1 = index(first_node)
        index_2 = index(last_node)
        nodes = @children[index_1...index_2]
        @children.slice!(index_1...index_2)
        nodes
      end

      def index(node)
        @children.index(node)
      end

      def get_position
        node = self
        position = []
        while node.type != 'root'
          position.unshift(node.parent.index(node))
          node = node.parent
        end
        Position.new(*position)
      end

      def copy
        node = Node.new(@type, @value)
        node.tags = @tags.dup
        node.link = @link
        node
      end

      def length
        @children.length
      end

      def each(&block)
        @children.each(&block)
      end

      def [](key)
        @children[key]
      end

      def ancestors
        node = self
        ancestors = []
        while node.type != 'root'
          ancestors.unshift(node.parent)
          node = node.parent
        end
        ancestors
      end

      def first_in_parent?
        self == @parent[0]
      end

      def last_in_parent?
        self == @parent[-1]
      end

      def first_in_paragraph?
        return false unless @parent.type == 'root'
        return true if first_in_parent?
        return true if prev_in_parent&.type == 'eol'
        false
      end

      def last_in_paragraph?
        return false unless @parent.type == 'root'
        return true if last_in_parent?
        return true if @type == 'eol'
        false
      end

      def inside_link?
        return false if @link.nil?
        return false if first_in_parent?
        @link == prev_in_parent&.link
      end

      def link_bounds
        return [nil, nil] if @link.nil?
        return [nil, nil] if first_in_parent?

        node1 = self
        node2 = self

        loop do
          next_node = node2.next_in_parent
          if next_node && next_node.link == @link
            node2 = next_node
          else
            node2 = next_node if next_node != self && next_node
            break
          end
        end

        loop do
          prev_node = node1.prev_in_parent
          if prev_node && prev_node.link == @link
            node1 = prev_node
          else
            break
          end
        end

        [node1, node2]
      end

      def word_bounds
        return [nil, nil] if Services::NodeTypeDB.whitespace?(self)

        node1 = self
        node2 = self

        loop do
          next_node = node2.next_in_parent
          break if next_node.nil?
          if Services::NodeTypeDB.whitespace?(next_node)
            node2 = next_node
            break
          else
            node2 = next_node
          end
        end

        loop do
          prev_node = node1.prev_in_parent
          break if prev_node.nil? || Services::NodeTypeDB.whitespace?(prev_node)
          node1 = prev_node
        end

        [node1, node2]
      end

      def paragraph_bounds
        [paragraph_start, paragraph_end]
      end

      def paragraph
        node = self
        node = node.parent until node.parent.type == 'root'
        paragraph_no, _offset = node.parent.paragraph_no_offset(node)
        node.parent.paragraphs[paragraph_no]
      end

      def prev_in_parent(steps = 1)
        return nil if self == @parent[0]
        idx = @parent.index(self) - steps
        @parent[idx]
      end

      def next_in_parent(steps = 1)
        return nil if self == @parent[-1]
        idx = @parent.index(self) + steps
        @parent[idx]
      end

      def prev
        node = self

        if !node.first_in_parent?
          node = node.parent[node.parent.index(node) - 1]
          node = node[-1] until node.children.empty?
        elsif node.parent.type != 'root'
          node = node.parent
        end

        return node.prev unless Services::NodeTypeDB.can_hold_cursor?(node)
        node
      end

      def next
        node = self

        if !node.children.empty?
          node = node[0]
        else
          while node.type != 'root' && node.parent.index(node) == node.parent.length - 1
            node = node.parent
          end
          if node.type != 'root'
            node = node.parent[node.parent.index(node) + 1]
          else
            node = node[-1]
          end
        end

        return node.next unless Services::NodeTypeDB.can_hold_cursor?(node)
        node
      end

      def prev_no_descent
        node = self

        if node != node.parent[0]
          idx = node.parent.index(node) - 1
          node = node.parent[idx]
        elsif node.parent.type != 'root'
          node = node.parent
        end

        return node.prev_no_descent unless Services::NodeTypeDB.can_hold_cursor?(node)
        node
      end

      def next_no_descent
        node = self

        if node != node.parent[-1]
          idx = node.parent.index(node) + 1
          node = node.parent[idx]
        else
          while node.type != 'root' && node.parent.index(node) == node.parent.length - 1
            node = node.parent
          end
          if node.type != 'root'
            node = node.parent[node.parent.index(node) + 1]
          else
            node = node[-1]
          end
        end

        return node.next_no_descent unless Services::NodeTypeDB.can_hold_cursor?(node)
        node
      end

      def flatten
        result = [self]
        @children.each do |child|
          result += child.flatten
        end
        result
      end

      def paragraph_start
        paragraph.nodes[0]
      end

      def paragraph_end
        paragraph.nodes[-1]
      end

      def to_s
        "#{@type}:#{@value}"
      end

      def validate
        case @type
        when 'root'
          valid_types = %w[char placeholder eol widget mathscript mathfraction mathroot]
          @children.all? { |c| valid_types.include?(c.type) && c.validate }
        when 'mathscript'
          @children.length == 2 &&
            @children.all? { |c| c.type == 'mathlist' && c.validate }
        when 'mathfraction'
          @children.length == 2 &&
            @children.all? { |c| c.type == 'mathlist' && c.validate }
        when 'mathroot'
          @children.length == 2 &&
            @children.all? { |c| c.type == 'mathlist' && c.validate }
        when 'mathlist'
          @children.empty? ||
            @children.all? do |c|
              %w[char placeholder end].include?(c.type) && c.validate
            end
        when 'char', 'widget', 'placeholder', 'eol', 'end'
          @children.empty?
        else
          true
        end
      end
    end

    class Position
      include Comparable

      attr_reader :level_positions

      def initialize(*level_positions)
        @level_positions = level_positions.to_a
      end

      def to_s
        @level_positions.to_s
      end

      def length
        @level_positions.length
      end

      def each(&block)
        @level_positions.each(&block)
      end

      def [](key)
        @level_positions[key]
      end

      def <=>(other)
        return nil if other.nil?

        min_len = [length, other.length].min
        min_len.times do |i|
          return -1 if self[i] < other[i]
          return 1 if self[i] > other[i]
        end

        length <=> other.length
      end

      def ==(other)
        return false if other.nil?
        (self <=> other) == 0
      end
    end

    class Cursor
      attr_accessor :document, :node_insert, :node_selection, :implicit_x_position

      def initialize(document, node_insert = nil, node_selection = nil)
        @document = document
        @node_insert = node_insert
        @node_selection = node_selection
        @implicit_x_position = 0
      end

      def set_insert_selection_nodes(node_insert, node_selection)
        @node_insert = node_insert
        @node_selection = node_selection
        restore_selection_invariant
      end

      def move_insert_to_node(node)
        return if node.nil?
        set_insert_selection_nodes(node, node)
      end

      def move_insert_to_node_with_selection(node)
        return if node.nil?
        @node_insert = node
        restore_selection_invariant
      end

      def set_state(position)
        @node_insert = @document.ast.get_node_at_position(position[0])
        @node_selection = @document.ast.get_node_at_position(position[1])
      end

      def update_implicit_x_position(x)
        @implicit_x_position = x
      end

      def get_state
        [insert_position, selection_position]
      end

      def insert_node
        @node_insert
      end

      def selection_node
        @node_selection
      end

      def insert_position
        @node_insert.get_position
      end

      def selection_position
        @node_selection.get_position
      end

      def first_and_last_node
        if insert_position < selection_position
          [@node_insert, @node_selection]
        else
          [@node_selection, @node_insert]
        end
      end

      def has_selection?
        insert_node != selection_node
      end

      def restore_selection_invariant
        return unless has_selection?
        return if @node_insert.parent == @node_selection.parent

        ancestors = @node_insert.ancestors + [@node_insert]
        selection_ancestors = @node_selection.ancestors + [@node_selection]
        paired = ancestors.zip(selection_ancestors)

        common_ancestors_and_children = paired.select do |node_1, node_2|
          node_1 && node_2 && (node_1.parent == node_2.parent || node_1.type == 'root')
        end

        sca = nil
        common_ancestors_and_children.reverse_each do |node_1, node_2|
          if Services::NodeTypeDB.can_hold_cursor?(node_1) && Services::NodeTypeDB.can_hold_cursor?(node_2)
            sca = node_1.parent
            break
          end
        end

        return unless sca

        sca_pos = sca.get_position
        pos1 = selection_position
        pos2 = insert_position
        pos1, pos2 = [pos1, pos2].minmax

        if pos1.length > sca_pos.length + 1
          pos1 = Position.new(*pos1[0..sca_pos.length])
        end
        if pos2.length > sca_pos.length + 1
          new_positions = pos2[0..sca_pos.length]
          new_positions[-1] += 1
          pos2 = Position.new(*new_positions)
        end

        if insert_position < selection_position
          @node_insert = @document.ast.get_node_at_position(pos1.level_positions)
          @node_selection = @document.ast.get_node_at_position(pos2.level_positions)
        else
          @node_insert = @document.ast.get_node_at_position(pos2.level_positions)
          @node_selection = @document.ast.get_node_at_position(pos1.level_positions)
        end
      end
    end
  end
end
