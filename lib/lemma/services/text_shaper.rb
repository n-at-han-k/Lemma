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

# Note: This module requires ruby-harfbuzz and ruby-freetype2 gems
# The exact implementation depends on the availability of these bindings

module Lemma
  module Services
    class TextShaper
      @fonts = {}
      @harfbuzz_buffer = nil

      class << self
        attr_accessor :fonts

        def add_font(name, filename, size, ascend, descend, padding_top, padding_bottom)
          @fonts ||= {}
          @fonts[name] = {
            'filename' => filename,
            'size' => size,
            'ascend' => ascend,
            'descend' => -descend,
            'line_height' => ascend + descend,
            'padding_top' => padding_top,
            'padding_bottom' => padding_bottom,
            'char_extents' => {}
          }

          # Initialize HarfBuzz font (requires ruby-harfbuzz)
          # This is a placeholder - actual implementation requires HarfBuzz bindings
          begin
            require 'harfbuzz'
            blob = HarfBuzz::Blob.new_from_file(filename)
            face = HarfBuzz::Face.new(blob, 0)
            @fonts[name]['harfbuzz_font'] = HarfBuzz::Font.new(face)
            @fonts[name]['harfbuzz_font'].scale = [size * 64, size * 64]
          rescue LoadError
            # HarfBuzz not available, use fallback measurements
            @fonts[name]['harfbuzz_font'] = nil
          end
        end

        def descend(fontname: 'book')
          @fonts[fontname]['descend']
        end

        def ascend(fontname: 'book')
          @fonts[fontname]['ascend']
        end

        def padding_top(fontname: 'book')
          @fonts[fontname]['padding_top']
        end

        def padding_bottom(fontname: 'book')
          @fonts[fontname]['padding_bottom']
        end

        def measure_single(char, fontname: 'book')
          @fonts[fontname]['char_extents'][char] ||= load_glyph(char, fontname)
          @fonts[fontname]['char_extents'][char]
        end

        def measure(text, fontname: 'book')
          line_height = @fonts[fontname]['line_height']

          # If HarfBuzz available, use it for proper text shaping
          if @fonts[fontname]['harfbuzz_font']
            begin
              buffer = HarfBuzz::Buffer.new
              buffer.add_utf8(text)
              buffer.guess_segment_properties
              @fonts[fontname]['harfbuzz_font'].shape(buffer)

              positions = buffer.glyph_positions
              return positions.map { |pos| [(pos.x_advance / 64).to_i, line_height] }
            rescue StandardError
              # Fallback to simple measurement
            end
          end

          # Fallback: measure each character individually
          text.chars.map { |char| measure_single(char, fontname: fontname) }
        end

        private

        def load_glyph(char, fontname)
          # Placeholder implementation - returns estimated width
          # Actual implementation requires FreeType2 bindings
          line_height = @fonts[fontname]['line_height']

          # Estimate width based on character
          width = case char
                  when "\n", "\r"
                    0
                  when ' '
                    (@fonts[fontname]['size'] * 0.3).to_i
                  when /[a-z]/
                    (@fonts[fontname]['size'] * 0.5).to_i
                  when /[A-Z]/
                    (@fonts[fontname]['size'] * 0.7).to_i
                  when /[0-9]/
                    (@fonts[fontname]['size'] * 0.5).to_i
                  else
                    (@fonts[fontname]['size'] * 0.6).to_i
                  end

          [width, line_height]
        end
      end
    end
  end
end
