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

require 'fileutils'

module Lemma
  module Services
    class Paths
      class << self
        attr_accessor :resources_folder

        def init(resources_folder)
          @resources_folder = resources_folder

          [user_themes_folder, notes_folder, stubs_folder, config_folder].each do |pathname|
            FileUtils.mkdir_p(pathname) unless File.exist?(pathname)
          end
        end

        def config_folder
          xdg_config_home = ENV['XDG_CONFIG_HOME'] || File.join(Dir.home, '.config')
          File.join(xdg_config_home, 'lemma')
        end

        def notes_folder
          File.expand_path(File.join(config_folder, 'notes'))
        end

        def stubs_folder
          File.expand_path(File.join(config_folder, 'stubs'))
        end

        def user_themes_folder
          File.expand_path(File.join(config_folder, 'themes'))
        end

        def resources_folder
          @resources_folder
        end
      end
    end
  end
end
