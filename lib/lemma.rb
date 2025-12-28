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

require_relative 'lemma/version'

# Document model
require_relative 'lemma/document/ast'
require_relative 'lemma/document/document'
require_relative 'lemma/document/command_manager'
require_relative 'lemma/document/layouter'
require_relative 'lemma/document/plaintext_scanner'
require_relative 'lemma/document/links_scanner'
require_relative 'lemma/document/clipping'
require_relative 'lemma/document/xml_scanner'

# Commands
require_relative 'lemma/document/commands/insert'
require_relative 'lemma/document/commands/delete'
require_relative 'lemma/document/commands/move_cursor_to_node'
require_relative 'lemma/document/commands/move_cursor_to_xy'
require_relative 'lemma/document/commands/set_link'
require_relative 'lemma/document/commands/add_tag'
require_relative 'lemma/document/commands/remove_tag'
require_relative 'lemma/document/commands/set_paragraph_style'
require_relative 'lemma/document/commands/set_paragraph_state'
require_relative 'lemma/document/commands/set_indentation_level'
require_relative 'lemma/document/commands/resize_widget'
require_relative 'lemma/document/commands/update_implicit_x_position'
require_relative 'lemma/document/commands/scroll_to_xy'

# Services
require_relative 'lemma/services/settings'
require_relative 'lemma/services/paths'
require_relative 'lemma/services/app_info'
require_relative 'lemma/services/timer'
require_relative 'lemma/services/text_shaper'
require_relative 'lemma/services/text_renderer'
require_relative 'lemma/services/node_type_db'
require_relative 'lemma/services/character_db'
require_relative 'lemma/services/layout_info'
require_relative 'lemma/services/xml_helpers'
require_relative 'lemma/services/xml_parser'
require_relative 'lemma/services/xml_exporter'
require_relative 'lemma/services/html_parser'
require_relative 'lemma/services/html_exporter'
require_relative 'lemma/services/color_manager'
require_relative 'lemma/services/autocomplete_db'
require_relative 'lemma/services/file_format_db'
require_relative 'lemma/services/message_bus'

# Repositories
require_relative 'lemma/repos/document_repo'
require_relative 'lemma/repos/workspace_repo'

# Workspace
require_relative 'lemma/workspace/workspace'

# Application State
require_relative 'lemma/application_state/application_state'

# Widgets
require_relative 'lemma/widgets/image'

# Use Cases
require_relative 'lemma/use_cases/use_cases'

# UI
require_relative 'lemma/ui/application'
require_relative 'lemma/ui/colors'
require_relative 'lemma/ui/actions'
require_relative 'lemma/ui/shortcuts'
require_relative 'lemma/ui/window_state'
require_relative 'lemma/ui/document_view'
require_relative 'lemma/ui/document_view_controller'
require_relative 'lemma/ui/document_view_presenter'
require_relative 'lemma/ui/document_title'
require_relative 'lemma/ui/document_list'
require_relative 'lemma/ui/document_draft'
require_relative 'lemma/ui/document_pinning'
require_relative 'lemma/ui/document_context_menu'
require_relative 'lemma/ui/history'
require_relative 'lemma/ui/backlinks'
require_relative 'lemma/ui/toolbars'
require_relative 'lemma/ui/scrollbars'
require_relative 'lemma/ui/cursor_state'
require_relative 'lemma/ui/autocomplete'
require_relative 'lemma/ui/sidebar_emojis'
require_relative 'lemma/ui/sidebar_math'

# UI Views
require_relative 'lemma/ui/views/main_window_view'
require_relative 'lemma/ui/views/document_view_view'
require_relative 'lemma/ui/views/document_list_view'
require_relative 'lemma/ui/views/document_draft_view'
require_relative 'lemma/ui/views/history_view'
require_relative 'lemma/ui/views/backlinks_view'
require_relative 'lemma/ui/views/headerbar_view'
require_relative 'lemma/ui/views/navigation_sidebar_view'
require_relative 'lemma/ui/views/toolbars_view'
require_relative 'lemma/ui/views/welcome_view'
require_relative 'lemma/ui/views/pin_buttons'
require_relative 'lemma/ui/views/context_menu'
require_relative 'lemma/ui/views/autocomplete_view'
require_relative 'lemma/ui/views/scrolling_widget'
require_relative 'lemma/ui/views/animated_paned'
require_relative 'lemma/ui/views/filechooser_button_save'

# UI Dialogs
require_relative 'lemma/ui/dialogs/dialog_locator'
require_relative 'lemma/ui/dialogs/dialog_view'
require_relative 'lemma/ui/dialogs/dialog_view_action'
require_relative 'lemma/ui/dialogs/settings'
require_relative 'lemma/ui/dialogs/settings_view'
require_relative 'lemma/ui/dialogs/settings_page_colors'
require_relative 'lemma/ui/dialogs/settings_page_workspace'
require_relative 'lemma/ui/dialogs/settings_page_toolbars'
require_relative 'lemma/ui/dialogs/settings_page_storage'
require_relative 'lemma/ui/dialogs/settings_page_autocomplete'
require_relative 'lemma/ui/dialogs/about'
require_relative 'lemma/ui/dialogs/keyboard_shortcuts'
require_relative 'lemma/ui/dialogs/insert_image'
require_relative 'lemma/ui/dialogs/export_markdown'
require_relative 'lemma/ui/dialogs/export_image'
require_relative 'lemma/ui/dialogs/export_bulk'
require_relative 'lemma/ui/dialogs/export_bulk_view'
require_relative 'lemma/ui/dialogs/import_documents'
require_relative 'lemma/ui/dialogs/import_documents_view'

# UI Popovers
require_relative 'lemma/ui/popovers/popover_manager'
require_relative 'lemma/ui/popovers/popover_menu_builder'
require_relative 'lemma/ui/popovers/popover_templates'
require_relative 'lemma/ui/popovers/hamburger_menu'
require_relative 'lemma/ui/popovers/document_menu'
require_relative 'lemma/ui/popovers/paragraph_style'
require_relative 'lemma/ui/popovers/link_autocomplete'
require_relative 'lemma/ui/popovers/pin_edit_menu'

# UI Helpers
require_relative 'lemma/ui/helpers/cairo'
require_relative 'lemma/ui/helpers/observable'

module Lemma
end
