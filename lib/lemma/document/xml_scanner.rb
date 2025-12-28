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
    class XMLScanner
      attr_accessor :document

      def initialize(document)
        @document = document
      end

      def update
        update_xml if @document.has_changed?(self)
      end

      def update_xml
        xml = '<head><title>' + Services::XMLHelpers.escape(@document.title) + '</title></head>'

        xml += '<root>'
        @document.ast.paragraphs.each do |paragraph|
          if paragraph.xml.nil?
            paragraph.xml = Services::XMLExporter.export_paragraph(
              paragraph.nodes,
              paragraph.style,
              paragraph.indentation_level,
              paragraph.state
            )
          end
          xml += paragraph.xml
        end
        xml += '</root>'

        @document.xml = xml
      end
    end
  end
end
