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
require 'fileutils'

module Lemma
  module Repos
    class DocumentRepo
      @document_stubs_by_id = {}
      @max_document_id = 0

      class << self
        attr_accessor :document_stubs_by_id, :max_document_id

        def init
          @document_stubs_by_id = {}
          stubs = {}

          # Load stubs
          Dir.glob(File.join(Services::Paths.stubs_folder, '*')).each do |stub_path|
            next unless File.file?(stub_path)

            begin
              stub = YAML.load_file(stub_path)
              stubs[File.basename(stub_path).to_i] = stub
            rescue StandardError
              # Skip invalid stubs
            end
          end

          # Load documents
          Dir.glob(File.join(Services::Paths.notes_folder, '*')).each do |doc_path|
            next unless File.file?(doc_path)

            basename = File.basename(doc_path)
            next unless basename.match?(/^\d+$/)

            document_id = basename.to_i
            mtime = File.mtime(doc_path).to_f

            if stubs[document_id] && mtime <= stubs[document_id]['last_modified']
              @document_stubs_by_id[document_id] = stubs[document_id]
              stubs.delete(document_id)
            else
              document = get_by_id(document_id)
              if document
                @document_stubs_by_id[document_id] = {
                  'id' => document_id,
                  'last_modified' => document.last_modified,
                  'title' => document.title,
                  'plaintext' => document.plaintext,
                  'links' => document.links
                }
                save_stub(document_id)
              end
              stubs.delete(document_id)
            end
          end

          # Remove orphaned stubs
          stubs.each_key do |document_id|
            stub_path = File.join(Services::Paths.stubs_folder, document_id.to_s)
            FileUtils.rm_f(stub_path)
          end

          @max_document_id = @document_stubs_by_id.keys.max || 0
        end

        def list
          @document_stubs_by_id.values.sort_by { |stub| -stub['last_modified'] }
        end

        def list_by_search_terms(terms, limit: nil)
          return list if terms.empty?

          results = []
          list.each do |doc_stub|
            matches = terms.all? do |term|
              doc_stub['plaintext'].to_s.downcase.include?(term.downcase) ||
                doc_stub['title'].to_s.downcase.include?(term.downcase)
            end
            results << doc_stub if matches
            break if limit && results.length >= limit
          end
          results
        end

        def list_by_link_target(title)
          list.select { |stub| stub['links']&.include?(title) }
        end

        def list_by_terms_in_title(terms, limit: nil)
          results = []
          list.each do |doc_stub|
            if terms.empty? || terms.all? { |t| doc_stub['title'].to_s.downcase.include?(t.downcase) }
              results << doc_stub
            end
            break if limit && results.length >= limit
          end
          results
        end

        def list_by_title(title)
          list.select { |stub| stub['title'] == title }
        end

        def stub_by_id(document_id)
          @document_stubs_by_id[document_id]
        end

        def get_by_id(document_id)
          pathname = File.join(Services::Paths.notes_folder, document_id.to_s)
          return nil unless File.file?(pathname)

          document = Document::Document.new(document_id)
          document.last_modified = File.mtime(pathname).to_f

          xml = File.read(pathname)
          parser = Services::XMLParser.new
          paragraphs = parser.parse(xml)

          paragraphs&.each do |paragraph|
            document.ast.append_paragraph(paragraph)
          end

          document.title = parser.title
          document.cursor.set_state([document.ast[0].get_position, document.ast[0].get_position])
          document.update
          document.change_flag[DocumentRepo] = false

          document
        end

        def add(document)
          return if @document_stubs_by_id.key?(document.id)

          pathname = File.join(Services::Paths.notes_folder, document.id.to_s)
          File.write(pathname, document.xml)

          @document_stubs_by_id[document.id] = {
            'id' => document.id,
            'last_modified' => document.last_modified,
            'title' => document.title,
            'plaintext' => document.plaintext,
            'links' => document.links
          }
          save_stub(document.id)

          @max_document_id = [document.id, @max_document_id].max
        end

        def delete(document_id)
          return unless @document_stubs_by_id.key?(document_id)

          pathname = File.join(Services::Paths.notes_folder, document_id.to_s)
          FileUtils.rm_f(pathname)

          @document_stubs_by_id.delete(document_id)

          stub_path = File.join(Services::Paths.stubs_folder, document_id.to_s)
          FileUtils.rm_f(stub_path)
        end

        def update(document)
          return unless document.has_changed?(DocumentRepo)

          pathname = File.join(Services::Paths.notes_folder, document.id.to_s)
          File.write(pathname, document.xml)

          @document_stubs_by_id[document.id] = {
            'id' => document.id,
            'last_modified' => document.last_modified,
            'title' => document.title,
            'plaintext' => document.plaintext,
            'links' => document.links
          }
          save_stub(document.id)
        end

        private

        def save_stub(document_id)
          pathname = File.join(Services::Paths.stubs_folder, document_id.to_s)
          File.write(pathname, @document_stubs_by_id[document_id].to_yaml)
        end
      end
    end
  end
end
