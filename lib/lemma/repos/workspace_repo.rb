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
  module Repos
    class WorkspaceRepo
      @workspace = nil
      @document_repo = nil

      class << self
        attr_accessor :workspace, :document_repo

        def init(document_repo)
          @document_repo = document_repo
          @workspace = Workspace::Workspace.new

          pathname = File.join(Services::Paths.notes_folder, 'workspace')
          if File.exist?(pathname)
            begin
              data = YAML.load_file(pathname)
              load_workspace_data(data) if data.is_a?(Hash)
            rescue StandardError
              # Use default workspace
            end
          end
        end

        def get
          @workspace
        end

        def save
          pathname = File.join(Services::Paths.notes_folder, 'workspace')
          data = {
            'active_document_id' => @workspace.active_document&.id,
            'history_document_ids' => @workspace.history.map(&:id),
            'pinned_document_ids' => @workspace.pinned_documents.map(&:id)
          }
          File.write(pathname, data.to_yaml)
        rescue StandardError
          false
        end

        private

        def load_workspace_data(data)
          if data['active_document_id']
            doc = @document_repo.get_by_id(data['active_document_id'])
            @workspace.active_document = doc if doc
          end

          data['history_document_ids']&.each do |doc_id|
            doc = @document_repo.get_by_id(doc_id)
            @workspace.history << doc if doc
          end

          data['pinned_document_ids']&.each do |doc_id|
            doc = @document_repo.get_by_id(doc_id)
            @workspace.pinned_documents << doc if doc
          end
        end
      end
    end
  end
end
