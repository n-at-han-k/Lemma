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

require 'yaml'

module Lemma
  module Services
    class Settings
      DEFAULTS = {
        'color_scheme' => 'default',
        'update_backlinks' => true,
        'stylized_latex_autocomplete' => true,
        'width' => 1020,
        'height' => 550,
        'is_maximized' => false,
        'sidebar_position' => 250,
        'show_tools_sidebar' => false,
        'tools_sidebar_active_tab' => 'math',
        'tools_sidebar_position' => -1,
        'show_backlinks' => false,
        'navbar_paned_position' => -1,
        'last_export_folder' => nil,
        'last_image_export_folder' => nil,
        'last_bulk_export_folder' => nil,
        'last_import_folder' => nil,
        'button_visible_bold' => true,
        'button_visible_italic' => true,
        'button_visible_ul' => false,
        'button_visible_ol' => false,
        'button_visible_cl' => false,
        'button_visible_decrease_indent' => false,
        'button_visible_increase_indent' => false,
        'button_visible_insert_image' => true,
        'button_visible_insert_link' => true
      }.freeze

      class << self
        attr_accessor :data

        def init
          @defaults = DEFAULTS.dup
          @data = @defaults.dup

          settings_file = File.join(Paths.config_folder, 'settings.yml')
          if File.exist?(settings_file)
            begin
              loaded_data = YAML.load_file(settings_file)
              @data = loaded_data if loaded_data.is_a?(Hash)
            rescue StandardError
              # Keep defaults if loading fails
            end
          end
          true
        end

        def value(item)
          @data ||= DEFAULTS.dup
          unless @data.key?(item)
            @data[item] = DEFAULTS[item]
          end
          @data[item]
        end

        def set_value(item, value)
          @data ||= {}
          @data[item] = value
        end

        def save
          settings_file = File.join(Paths.config_folder, 'settings.yml')
          begin
            File.write(settings_file, @data.to_yaml)
            true
          rescue StandardError
            false
          end
        end
      end
    end
  end
end
