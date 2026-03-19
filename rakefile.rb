# frozen_string_literal: true

desc 'Run bundle'
task :bundle do
  sh 'ruby bundler.rb'
end

desc 'Run rubocop'
task :rubocop do
  sh 'bundle exec rubocop -A'
end

desc 'Run tests'
task :test, [:files] => :bundle do |_t, _args|
  sh "bundle exec rspec #{ARGV[1..].join(' ')}"
end

desc 'Run the bundle, ruboco and tests scripts'
task :fullbundle, [:files] => %i[bundle rubocop test] do
  puts 'Finish build'
end
