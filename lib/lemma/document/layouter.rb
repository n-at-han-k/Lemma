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
    class Layouter
      attr_accessor :document, :paragraph_style

      def initialize(document)
        @document = document
        @paragraph_style = nil
      end

      def update
        update_layout if @document.has_changed?(self)
      end

      def update_layout
        y_offset = 0
        @document.ast.paragraphs.each do |paragraph|
          if paragraph.layout.nil?
            @paragraph_style = paragraph.style

            indentation = Services::LayoutInfo.indentation(paragraph.style, paragraph.indentation_level)
            width = Services::LayoutInfo.max_layout_width - indentation

            layout_tree = make_layout_tree_paragraph(@document.ast, paragraph)
            layout_paragraph(layout_tree, width, indentation)
            paragraph.layout = layout_tree
          else
            layout_tree = paragraph.layout
          end
          layout_tree['y'] = y_offset
          y_offset += layout_tree['height']
        end
      end

      def make_layout_tree_paragraph(root, paragraph)
        layout_tree = {
          'type' => 'paragraph',
          'fixed' => false,
          'node' => paragraph,
          'parent' => nil,
          'children' => [],
          'x' => 0,
          'y' => 0,
          'width' => 0,
          'height' => 0,
          'fontname' => nil
        }

        nodes = paragraph.nodes
        group_words(nodes).each do |child|
          if child.is_a?(Array)
            char_nodes = child
            text = char_nodes.map(&:value).join
            fontname = fontname_from_node(char_nodes[0])
            subtree = {
              'type' => 'word',
              'fixed' => false,
              'node' => root,
              'parent' => layout_tree,
              'children' => [],
              'x' => 0,
              'y' => 0,
              'width' => 0,
              'height' => 0,
              'fontname' => fontname
            }
            extents_list = Services::TextShaper.measure(text, fontname: fontname)
            char_nodes.zip(extents_list).each do |char_node, extents|
              subsubtree = {
                'type' => 'char',
                'fixed' => true,
                'node' => char_node,
                'parent' => subtree,
                'children' => [],
                'x' => 0,
                'y' => 0,
                'width' => extents[0],
                'height' => extents[1],
                'fontname' => fontname
              }
              char_node.layout = subsubtree
              subtree['children'] << subsubtree
            end
          else
            subtree = make_layout_tree(child, layout_tree)
          end
          layout_tree['children'] << subtree
        end

        layout_tree
      end

      def make_layout_tree(node, parent = nil)
        if node.type == 'char'
          fontname = fontname_from_node(node)
          width, height = Services::TextShaper.measure_single(node.value, fontname: fontname)
          layout_tree = {
            'type' => 'char',
            'fixed' => true,
            'node' => node,
            'parent' => parent,
            'children' => [],
            'x' => 0,
            'y' => 0,
            'width' => width,
            'height' => height,
            'fontname' => fontname
          }
          node.layout = layout_tree
          return layout_tree
        end

        layout_tree = {
          'type' => nil,
          'fixed' => false,
          'node' => node,
          'parent' => parent,
          'children' => [],
          'x' => 0,
          'y' => 0,
          'width' => 0,
          'height' => 0,
          'fontname' => nil
        }

        case node.type
        when 'eol'
          layout_tree['type'] = 'eol'
          layout_tree['fixed'] = true
          layout_tree['fontname'] = fontname_from_node(node)
          layout_tree['width'] = 1
          _width, height = Services::TextShaper.measure_single("\n", fontname: layout_tree['fontname'])
          layout_tree['height'] = height
          node.layout = layout_tree
        when 'end'
          layout_tree['type'] = 'end'
          layout_tree['fixed'] = true
          layout_tree['fontname'] = fontname_from_node(node)
          layout_tree['width'] = 1
          _width, height = Services::TextShaper.measure_single("\n", fontname: layout_tree['fontname'])
          layout_tree['height'] = height
          node.layout = layout_tree
        when 'placeholder'
          layout_tree['type'] = 'placeholder'
          layout_tree['fixed'] = true
          layout_tree['fontname'] = fontname_from_node(node)
          width, height = Services::TextShaper.measure_single("\u25AF", fontname: layout_tree['fontname'])
          layout_tree['width'] = width
          layout_tree['height'] = height
          node.layout = layout_tree
        when 'widget'
          layout_tree['type'] = 'widget'
          layout_tree['fixed'] = true
          layout_tree['fontname'] = fontname_from_node(node)
          node.layout = layout_tree
          width = layout_tree['node'].value.width
          height = layout_tree['node'].value.height
          height -= 2 * Services::TextShaper.descend(fontname: layout_tree['fontname'])
          layout_tree['width'] = width
          layout_tree['height'] = height
        when 'mathscript'
          layout_tree['type'] = 'mathscript'
          layout_tree['fixed'] = false
          layout_tree['fontname'] = fontname_from_node(node)
          node.layout = layout_tree
        when 'mathfraction'
          layout_tree['type'] = 'mathfraction'
          layout_tree['fixed'] = false
          layout_tree['fontname'] = fontname_from_node(node)
          node.layout = layout_tree
        when 'mathroot'
          layout_tree['type'] = 'mathroot'
          layout_tree['fixed'] = false
          layout_tree['fontname'] = fontname_from_node(node)
          node.layout = layout_tree
        when 'mathlist'
          layout_tree['type'] = 'hbox'
          layout_tree['fixed'] = false
          layout_tree['fontname'] = fontname_from_node(node)
        else
          return nil
        end

        node.each do |child|
          subtree = make_layout_tree(child, layout_tree)
          layout_tree['children'] << subtree if subtree
        end

        layout_tree
      end

      def group_words(nodes)
        last_type = nil
        last_tags = Set.new
        result = []

        nodes.each do |node|
          if node.type != 'char' || Services::NodeTypeDB.whitespace?(node) ||
             Services::CharacterDB.mathsymbol?(node.value) || Services::CharacterDB.emoji?(node.value)
            result << node
            last_type = nil
            last_tags = Set.new
          elsif node.type != last_type || !(node.tags ^ last_tags).empty?
            result << []
            last_type = node.type
            last_tags = node.tags
            result[-1] << node
          else
            result[-1] << node
          end
        end
        result
      end

      def layout(layout_tree)
        case layout_tree['type']
        when 'word'
          layout_word(layout_tree)
        when 'hbox'
          layout_hbox(layout_tree)
        when 'vbox'
          layout_vbox(layout_tree)
        when 'mathscript'
          layout_mathscript(layout_tree)
        when 'mathfraction'
          layout_mathfraction(layout_tree)
        when 'mathroot'
          layout_mathroot(layout_tree)
        end
      end

      def layout_word(layout_tree)
        layout_tree['width'] = 0
        layout_tree['height'] = 0
        layout_tree['children'].each do |child|
          child['x'] = layout_tree['width']
          layout_tree['width'] += child['width']
          layout_tree['height'] = [layout_tree['height'], child['height']].max
        end
      end

      def layout_paragraph(layout_tree, layout_width, indentation)
        layout_tree['children'].each do |child|
          layout(child) unless child['fixed']
        end

        lines = []
        current_line = {
          'type' => 'hbox',
          'fixed' => false,
          'node' => nil,
          'parent' => layout_tree,
          'children' => [],
          'x' => 0,
          'y' => 0,
          'width' => 0,
          'height' => 0,
          'fontname' => nil
        }
        current_line_width = 0

        layout_tree['children'].each do |child|
          if child['type'] == 'eol' || child['type'] == 'end'
            current_line['children'] << child
            child['parent'] = current_line
          else
            break_after_char = child['type'] == 'char' && Services::NodeTypeDB.whitespace?(child['node'])
            if break_after_char
              current_line['children'] << child
              child['parent'] = current_line
              current_line_width += child['width']
              if current_line_width > 0 && child['width'] + current_line_width > layout_width
                lines << current_line
                current_line = {
                  'type' => 'hbox',
                  'fixed' => false,
                  'node' => nil,
                  'parent' => layout_tree,
                  'children' => [],
                  'x' => 0,
                  'y' => 0,
                  'width' => 0,
                  'height' => 0,
                  'fontname' => nil
                }
                current_line_width = 0
              end
            else
              if current_line_width > 0 && child['width'] + current_line_width > layout_width
                lines << current_line
                current_line = {
                  'type' => 'hbox',
                  'fixed' => false,
                  'node' => nil,
                  'parent' => layout_tree,
                  'children' => [],
                  'x' => 0,
                  'y' => 0,
                  'width' => 0,
                  'height' => 0,
                  'fontname' => nil
                }
                current_line_width = 0
              end
              current_line['children'] << child
              child['parent'] = current_line
              current_line_width += child['width']
            end
          end
        end
        lines << current_line

        layout_tree['height'] = 0
        lines.each do |line|
          layout_hbox(line)
          line['x'] = indentation
          line['y'] = layout_tree['height']
          layout_tree['height'] += line['height']
        end
        layout_tree['children'] = lines
        layout_tree['width'] = layout_width
        layout_tree['x'] = 0
        layout_tree['y'] = 0
      end

      def layout_vbox(layout_tree)
        layout_tree['children'].each do |child|
          layout(child) unless child['fixed']
        end

        layout_tree['width'] = 0
        layout_tree['height'] = 0
        layout_tree['children'].each do |child|
          child['x'] = 0
          child['y'] = layout_tree['height']
          layout_tree['height'] += child['height']
          layout_tree['width'] = [layout_tree['width'], child['width']].max
        end

        layout_tree['x'] = nil
        layout_tree['y'] = nil
      end

      def layout_hbox(layout_tree)
        new_children = []
        layout_tree['children'].each do |child|
          if child['type'] == 'word'
            child['children'].each do |word_child|
              word_child['parent'] = layout_tree
              new_children << word_child
            end
          else
            new_children << child
          end
        end
        layout_tree['children'] = new_children

        layout_tree['children'].each do |child|
          layout(child) unless child['fixed']
        end

        min_descend = 0
        layout_tree['children'].each do |child|
          min_descend = [min_descend, Services::TextShaper.descend(fontname: child['fontname'])].min
        end

        layout_tree['children'].each do |child|
          child['height'] -= min_descend - Services::TextShaper.descend(fontname: child['fontname'])
        end

        layout_tree['width'] = 0
        layout_tree['height'] = 0
        layout_tree['children'].each do |child|
          child['x'] = layout_tree['width']
          layout_tree['width'] += child['width']
          adjusted_height = child['height'] - min_descend + Services::TextShaper.descend(fontname: child['fontname'])
          layout_tree['height'] = [layout_tree['height'], adjusted_height].max
        end

        layout_tree['children'].each do |child|
          child['y'] = layout_tree['height'] - child['height']
        end
      end

      def layout_mathscript(layout_tree)
        if layout_tree['children'].length == 2
          layout_tree['children'].each do |child|
            layout(child) unless child['fixed']
          end

          vbox = {
            'type' => 'vbox',
            'fixed' => false,
            'node' => nil,
            'parent' => layout_tree,
            'children' => [],
            'x' => 0,
            'y' => 0,
            'width' => 0,
            'height' => 0,
            'fontname' => nil
          }
          height = 0
          layout_tree['children'].each do |child|
            child['parent'] = vbox
            child['x'] = 0
            child['y'] = height
            height += child['height']
            vbox['children'].unshift(child)
          end

          layout_tree['children'] = [vbox]
        end

        layout_tree['children'].each do |child|
          layout(child) unless child['fixed']
        end

        if layout_tree['children'][0]['children'][0]['height'] == 0
          layout_tree['children'][0]['children'][0]['height'] = layout_tree['children'][0]['children'][1]['height']
          layout_tree['children'][0]['children'][1]['y'] = layout_tree['children'][0]['children'][1]['height']
          layout_tree['children'][0]['height'] += layout_tree['children'][0]['children'][0]['height']
        end

        if layout_tree['children'][0]['children'][1]['height'] == 0
          layout_tree['children'][0]['children'][1]['height'] = layout_tree['children'][0]['children'][0]['height']
          layout_tree['children'][0]['height'] += layout_tree['children'][0]['children'][1]['height']
        end

        fontname = fontname_from_node(layout_tree['node'])
        extents = Services::TextShaper.measure_single(' ', fontname: fontname)

        layout_tree['children'][0]['x'] = 1
        layout_tree['children'][0]['y'] = extents[1] / 2.0 - layout_tree['children'][0]['height'] / 2.0

        layout_tree['width'] = layout_tree['children'][0]['width'] + 1
        layout_tree['height'] = layout_tree['children'][0]['height']
        layout_tree['x'] = nil
        layout_tree['y'] = nil
      end

      def layout_mathfraction(layout_tree)
        if layout_tree['children'].length == 2
          layout_tree['children'].each do |child|
            layout(child) unless child['fixed']
          end

          vbox = {
            'type' => 'vbox',
            'fixed' => false,
            'node' => nil,
            'parent' => layout_tree,
            'children' => [],
            'x' => 0,
            'y' => 0,
            'width' => 0,
            'height' => 0,
            'fontname' => nil
          }
          height = 0
          layout_tree['children'].each do |child|
            child['parent'] = vbox
            child['x'] = 0
            child['y'] = height
            height += child['height']
            vbox['children'] << child
          end

          layout_tree['children'] = [vbox]
        end

        layout_tree['children'].each do |child|
          layout(child) unless child['fixed']
        end

        # centering
        if layout_tree['children'][0]['children'][0]['width'] < layout_tree['children'][0]['children'][1]['width']
          min_child = layout_tree['children'][0]['children'][0]
          padding = (layout_tree['children'][0]['width'] - layout_tree['children'][0]['children'][0]['width']) / 2.0
        else
          min_child = layout_tree['children'][0]['children'][1]
          padding = (layout_tree['children'][0]['width'] - layout_tree['children'][0]['children'][1]['width']) / 2.0
        end
        min_child['children'].each do |child|
          child['x'] += padding
        end
        layout_tree['children'][0]['children'][0]['width'] = layout_tree['children'][0]['width']
        layout_tree['children'][0]['children'][1]['width'] = layout_tree['children'][0]['width']

        layout_tree['children'][0]['children'][1]['children'].each do |child|
          child['y'] += 2
        end

        fontname = fontname_from_node(layout_tree['node'])
        extents = Services::TextShaper.measure_single(' ', fontname: fontname)

        layout_tree['children'][0]['x'] = 1
        layout_tree['children'][0]['y'] = extents[1] / 2.0 - layout_tree['children'][0]['height'] / 2.0

        layout_tree['width'] = layout_tree['children'][0]['width'] + 2
        layout_tree['height'] = layout_tree['children'][0]['height']
        layout_tree['x'] = nil
        layout_tree['y'] = nil
      end

      def layout_mathroot(layout_tree)
        layout_tree['children'].each do |child|
          layout(child) unless child['fixed']
        end

        layout_tree['children'][0]['x'] = [7, layout_tree['children'][1]['width']].max + 10
        layout_tree['children'][0]['y'] = 0
        layout_tree['children'][1]['x'] = 1
        layout_tree['children'][1]['y'] = layout_tree['children'][0]['height'] - 13 - layout_tree['children'][1]['height']

        layout_tree['width'] = layout_tree['children'][0]['width'] + [7, layout_tree['children'][1]['width']].max + 10
        layout_tree['height'] = layout_tree['children'][0]['height']
        layout_tree['x'] = nil
        layout_tree['y'] = nil
      end

      def fontname_from_node(node = nil)
        return 'math_small' if Services::NodeTypeDB.subscript?(node) || Services::NodeTypeDB.superscript?(node)
        return 'math_small' if Services::NodeTypeDB.in_fraction?(node)
        return 'math' if node.type == 'char' && Services::CharacterDB.mathsymbol?(node.value)
        return 'math' if node.value && node.type == 'char' && node.value.match?(/\A\d+\z/)
        return 'math' if node.type == 'placeholder'
        return 'emojis' if node.type == 'char' && Services::CharacterDB.emoji?(node.value)
        return @paragraph_style if @paragraph_style&.start_with?('h')
        return 'bold' if node.tags.include?('bold') && !node.tags.include?('italic')
        return 'bolditalic' if node.tags.include?('bold') && node.tags.include?('italic')
        return 'italic' if !node.tags.include?('bold') && node.tags.include?('italic')

        'book'
      end

      def flatten_layout(layout_tree)
        result = [layout_tree]
        layout_tree['children'].each do |child|
          result += flatten_layout(child)
        end
        result
      end
    end
  end
end
