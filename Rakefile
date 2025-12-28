# frozen_string_literal: true

require 'bundler/gem_tasks'
require 'rake/testtask'

Rake::TestTask.new(:test) do |t|
  t.libs << 'test'
  t.libs << 'lib'
  t.test_files = FileList['test/**/*_test.rb']
end

desc 'Run the Lemma application'
task :run do
  exec 'ruby bin/lemma'
end

desc 'Install dependencies'
task :install do
  sh 'bundle install'
end

task default: :test
