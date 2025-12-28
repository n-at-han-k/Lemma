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
  module Services
    class Timer
      @in_progress = []
      @times = []
      @times_by_name = {}
      @hierarchy = { 'count' => 0, 'time' => 0, 'children' => {} }

      class << self
        attr_accessor :in_progress, :times, :times_by_name, :hierarchy

        def start(name)
          @in_progress ||= []
          @in_progress << [name, Time.now.to_f]
        end

        def stop(name)
          @hierarchy ||= { 'count' => 0, 'time' => 0, 'children' => {} }
          @in_progress ||= []

          node = @hierarchy
          @in_progress.each do |ancestor|
            node['children'][ancestor[0]] ||= { 'count' => 0, 'time' => 0, 'children' => {} }
            node = node['children'][ancestor[0]]
          end

          exectime = Time.now.to_f - @in_progress.pop[1]
          node['count'] += 1
          node['time'] += exectime
        end

        def print_times(only_cumulative = true)
          @times ||= []
          @hierarchy ||= { 'count' => 0, 'time' => 0, 'children' => {} }

          @times.each do |name, time|
            unless only_cumulative
              puts "#{name}: #{' ' * (25 - name.length)}#{format('%.6f', time)} seconds"
            end
          end

          unless only_cumulative
            puts "\n-------------------\nCumulative Times\n-------------------\n"
          end

          print_hierarchy(@hierarchy, 0)
        end

        def print_hierarchy(hierarchy, spaces)
          sorted_children = hierarchy['children'].sort_by { |_name, data| -data['time'] }
          sorted_children.each do |name, data|
            count = data['count']
            total = data['time'] * 1000
            avg = total / count
            puts "#{' ' * spaces}#{name}: #{' ' * (60 - name.length - spaces)}#{format('%8.3f', total)}#{format('%7d', count)} #{format('%8.3f', avg)}"
            print_hierarchy(data, spaces + 2)
          end
        end
      end
    end

    # Module for timing methods (decorator-like behavior)
    module Timed
      def self.included(base)
        base.extend(ClassMethods)
      end

      module ClassMethods
        def timed(method_name)
          original_method = instance_method(method_name)
          define_method(method_name) do |*args, &block|
            full_name = "#{self.class.name.sub('Lemma::', '')}.#{method_name}"
            Timer.start(full_name)
            result = original_method.bind(self).call(*args, &block)
            Timer.stop(full_name)
            result
          end
        end
      end
    end
  end
end
