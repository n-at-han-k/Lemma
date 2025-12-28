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
    class CommandManager
      attr_accessor :document, :undoable_actions, :current_undoable_action, :last_undoable_action
      attr_accessor :commands, :last_command

      COMMAND_CLASSES = {
        'insert' => -> { Commands::Insert },
        'delete' => -> { Commands::Delete },
        'move_cursor_to_node' => -> { Commands::MoveCursorToNode },
        'move_cursor_to_xy' => -> { Commands::MoveCursorToXY },
        'set_link' => -> { Commands::SetLink },
        'add_tag' => -> { Commands::AddTag },
        'remove_tag' => -> { Commands::RemoveTag },
        'set_paragraph_style' => -> { Commands::SetParagraphStyle },
        'set_paragraph_state' => -> { Commands::SetParagraphState },
        'set_indentation_level' => -> { Commands::SetIndentationLevel },
        'resize_widget' => -> { Commands::ResizeWidget },
        'update_implicit_x_position' => -> { Commands::UpdateImplicitXPosition },
        'scroll_to_xy' => -> { Commands::ScrollToXY }
      }.freeze

      def initialize(document)
        @document = document
        @undoable_actions = []
        @current_undoable_action = nil
        @last_undoable_action = -1
        @commands = []
        @last_command = -1
      end

      def start_undoable_action
        @current_undoable_action = []
      end

      def end_undoable_action
        @undoable_actions = @undoable_actions[0..@last_undoable_action] + [@current_undoable_action]
        @last_undoable_action += 1
        @current_undoable_action = nil
      end

      def add_command(name, *parameters)
        command_class = COMMAND_CLASSES[name]&.call
        raise "Unknown command: #{name}" unless command_class

        command = command_class.new(*parameters)
        command.run(@document)
        @document.update

        if @current_undoable_action.nil?
          if @last_undoable_action >= 0 && !@undoable_actions[@last_undoable_action].empty?
            @undoable_actions[@last_undoable_action] << command
          else
            start_undoable_action
            @current_undoable_action << command
            end_undoable_action
          end
        else
          @current_undoable_action << command
        end
      end

      def can_undo?
        @last_undoable_action >= 0
      end

      def can_redo?
        @last_undoable_action < @undoable_actions.length - 1
      end

      def undo
        undoable_action = @undoable_actions[@last_undoable_action]

        undoable_action.reverse_each do |command|
          command.undo(@document)
          @document.update
        end

        @last_undoable_action -= 1
      end

      def redo
        undoable_action = @undoable_actions[@last_undoable_action + 1]

        undoable_action.each do |command|
          command.run(@document)
          @document.update
        end

        @last_undoable_action += 1
      end
    end
  end
end
