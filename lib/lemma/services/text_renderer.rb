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

# Note: This module requires cairo and rsvg bindings for Ruby

module Lemma
  module Services
    class TextRenderer
      @fonts = {}
      @icon_cache = {}

      class << self
        attr_accessor :fonts, :icon_cache

        def add_font(name, filename, size, ascend, descend)
          @fonts ||= {}
          @fonts[name] = {
            'size' => size,
            'filename' => filename,
            'ascend' => ascend,
            'descend' => -descend,
            'line_height' => ascend + descend,
            'cache' => {}
          }

          # Initialize FreeType face (requires ruby-freetype2)
          begin
            require 'freetype'
            library = FreeType::Library.new
            @fonts[name]['face'] = library.new_face(filename)
          rescue LoadError
            @fonts[name]['face'] = nil
          end
        end

        def icon_surface(icon_name, scale: 1, default_color: nil, highlight_color: nil)
          highlight_color ||= default_color
          cache_key = [icon_name, scale, default_color, highlight_color]

          @icon_cache ||= {}
          @icon_cache[cache_key] ||= load_icon_surface(icon_name, scale, default_color, highlight_color)
          @icon_cache[cache_key]
        end

        def glyph(char, fontname: 'book', color: nil, scale: 1)
          cache_key = [char, color, scale]
          @fonts[fontname]['cache'][cache_key] ||= load_glyph(char, fontname, color, scale)
          @fonts[fontname]['cache'][cache_key]
        end

        private

        def load_icon_surface(icon_name, scale, default_color, highlight_color)
          res_path = Paths.resources_folder
          svg_path = File.join(res_path, 'icons', "#{icon_name}.svg")

          begin
            require 'cairo'
            require 'rsvg2'

            handle = RSVG::Handle.new_from_file(svg_path)

            if default_color
              css = "path, rect {fill: #{default_color};}\npath.highlight, rect.highlight {fill: #{highlight_color};}"
              handle.set_stylesheet(css)
            end

            width = handle.width * scale
            height = handle.height * scale

            surface = Cairo::ImageSurface.new(Cairo::FORMAT_ARGB32, width.to_i, height.to_i)
            context = Cairo::Context.new(surface)
            context.scale(scale, scale)
            handle.render_cairo(context)

            surface
          rescue LoadError, StandardError
            nil
          end
        end

        def load_glyph(char, fontname, color, scale)
          return load_emoji(char, scale) if fontname == 'emojis'
          load_glyph_from_font(char, fontname, color, scale)
        end

        def load_emoji(char, scale)
          # Placeholder for emoji loading
          # Actual implementation requires RSVG and Cairo
          [nil, 0, 0]
        end

        def load_glyph_from_font(char, fontname, color, scale)
          font = @fonts[fontname]
          return [nil, 0, 0] unless font && font['face']

          begin
            face = font['face']
            face.set_char_size(font['size'] * scale, 0, 72, 72)
            face.load_char(char.ord, FreeType::Load::DEFAULT)

            glyph = face.glyph
            glyph.render(FreeType::RenderMode::NORMAL)

            bitmap = glyph.bitmap
            return [nil, 0, 0] if bitmap.width == 0

            # Create Cairo surface from bitmap
            require 'cairo'
            surface = Cairo::ImageSurface.new(Cairo::FORMAT_ARGB32, bitmap.width, bitmap.rows)
            # Copy bitmap data to surface
            # Actual implementation depends on how bitmap data is accessed

            left = glyph.bitmap_left
            top = -glyph.bitmap_top

            [surface, left, top]
          rescue StandardError
            [nil, 0, 0]
          end
        end
      end
    end
  end
end
