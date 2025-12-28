# frozen_string_literal: true

require_relative 'lib/lemma/version'

Gem::Specification.new do |spec|
  spec.name = 'lemma'
  spec.version = Lemma::VERSION
  spec.authors = ['Robert Griesel']
  spec.email = ['']

  spec.summary = 'A note-taking application for GNU/Linux'
  spec.description = 'Lemma is a desktop note-taking application with advanced text editing and organization features.'
  spec.homepage = 'https://github.com/cvfosammmm/Lemma'
  spec.license = 'GPL-3.0-or-later'
  spec.required_ruby_version = '>= 3.0.0'

  spec.files = Dir.chdir(__dir__) do
    `git ls-files -z`.split("\x0").reject do |f|
      (File.expand_path(f) == __FILE__) ||
        f.start_with?(*%w[bin/ test/ spec/ features/ .git .circleci appveyor Gemfile])
    end
  end
  spec.bindir = 'bin'
  spec.executables = ['lemma']
  spec.require_paths = ['lib']

  spec.add_dependency 'cairo', '~> 1.17'
  spec.add_dependency 'gtk4', '~> 4.2'
  spec.add_dependency 'kramdown', '~> 2.4'
  spec.add_dependency 'mini_magick', '~> 4.12'
  spec.add_dependency 'nokogiri', '~> 1.15'
  spec.add_dependency 'pango', '~> 4.2'
  spec.add_dependency 'xdg', '~> 7.0'
end
