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
  module Workspace
    class Workspace
      HISTORY_LIMIT = 100

      attr_accessor :active_document, :history, :pinned_documents, :draft

      def initialize
        @active_document = nil
        @history = []
        @pinned_documents = []
        @draft = nil
      end

      def set_active_document(document)
        return if document == @active_document

        @active_document = document
        add_to_history(document) if document
      end

      def add_to_history(document)
        @history.delete(document)
        @history.unshift(document)
        @history = @history.first(HISTORY_LIMIT)
      end

      def pin_document(document)
        return if @pinned_documents.include?(document)

        @pinned_documents << document
      end

      def unpin_document(document)
        @pinned_documents.delete(document)
      end

      def pinned?(document)
        @pinned_documents.include?(document)
      end
    end
  end
end
