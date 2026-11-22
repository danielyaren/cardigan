# frozen_string_literal: true

require "rake/testtask"

Rake::TestTask.new(:test) do |t|
  t.libs << "lib"
  t.libs << "test"
  t.test_files = FileList["test/*_test.rb"]
end

desc "Run RuboCop linter"
task :lint do
  sh "bundle exec rubocop"
end

desc "Auto-format code with RuboCop"
task :format do
  sh "bundle exec rubocop -A"
end

desc "Run Sorbet static type checker"
task :typecheck do
  sh "bundle exec srb tc"
end

desc "Run all guardrails: lint, typecheck, and test"
task check: %i[lint typecheck test]

task default: :check
