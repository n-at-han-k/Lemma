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

require 'gtk4'

module Lemma
  module UI
    class Application < Gtk::Application
      attr_reader :main_window

      def initialize
        super(application_id: 'org.cvfosammmm.Lemma')

        signal_connect('activate') do
          on_activate
        end
      end

      def on_activate
        @main_window = Views::MainWindow.new(self)

        Services::ColorManager.init(@main_window)
        @main_window.add_widgets
        Dialogs::DialogLocator.init_dialogs(@main_window)

        @colors = Colors.new(@main_window)
        @popover_manager = Popovers::PopoverManager.new(@main_window)
        @history = History.new(@main_window)
        @document_view = DocumentView.new(@main_window, self)
        @document_title = DocumentTitle.new(@main_window, self)
        @scrollbars = Scrollbars.new(@main_window, self)
        @context_menu_document = DocumentContextMenu.new(@main_window, self)
        @cursor_state = CursorState.new(@main_window)
        @toolbars = ToolBars.new(@main_window)
        @document_pinning = DocumentPinning.new(@main_window, self)
        @document_draft = DocumentDraft.new(@main_window)
        @document_list = DocumentList.new(@main_window)
        @backlinks = Backlinks.new(@main_window)
        @actions = Actions.new(@main_window, self)
        @sidebar_emojis = SidebarEmojis.new(@main_window, self)
        @sidebar_math = SidebarMath.new(@main_window, self)
        @autocomplete = Autocomplete.new(@main_window, self)
        @shortcuts = Shortcuts.new(@main_window, self)
        @window_state = WindowState.new(@main_window)

        @actions.actions['quit'].signal_connect('activate') do
          on_quit_action
        end

        @main_window.signal_connect('close-request') do
          on_window_close
        end

        @main_window.add_tick_callback do |widget, frame_clock|
          animate(widget, frame_clock)
        end
      end

      def animate(widget, frame_clock)
        @colors&.animate
        @actions&.animate
        @shortcuts&.animate
        @window_state&.animate
        @popover_manager&.animate
        @document_list&.animate
        @history&.animate
        @backlinks&.animate
        @document_draft&.animate
        @document_view&.animate
        @document_title&.animate
        @context_menu_document&.animate
        @autocomplete&.animate
        @scrollbars&.animate
        @cursor_state&.animate
        @toolbars&.animate
        @document_pinning&.animate
        @sidebar_emojis&.animate
        @sidebar_math&.animate

        true
      end

      def on_window_close(window = nil, parameter = nil)
        save_quit
        true
      end

      def on_quit_action(action = nil, parameter = nil)
        save_quit
      end

      def save_quit
        @window_state&.save_window_state
        quit
      end
    end
  end
end
