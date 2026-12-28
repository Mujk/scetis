# frozen_string_literal: true

require_relative "lib/scetis/version"

Gem::Specification.new do |spec|
  spec.name = "scetis"
  spec.version = Scetis::VERSION
  spec.authors = ["Florian Mujkanovic"]
  spec.email = ["mujk@proton.me"]

  spec.summary = "Hybrid note manager combining SQLite and plain text"
  spec.homepage = "https://github.com/Mujk/scetis"
  spec.license = "MIT"
  spec.required_ruby_version = ">= 3.2.0"

  spec.files = Dir.glob("{exe,lib,sig}/**/*", base: __dir__) + %w[LICENSE.txt README.md]
  spec.bindir = "exe"
  spec.executables = ["scetis"]

  spec.add_dependency "sqlite3", "~> 2.12"
  spec.add_dependency "thor", "~> 1.5"
end
