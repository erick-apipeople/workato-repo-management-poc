# frozen_string_literal: true

require 'set'

OUTPUT_FILE = 'connector.rb'
ENTRY_FILE  = 'connector-template.rb'

def inline_file(path, seen = Set.new)
  return '' if seen.include?(path)

  seen << path

  code = File.read(path)
  dir  = File.dirname(path)

  code = code.gsub(/^require_relative ['"](.+?)['"]/) do
    rel_path = File.expand_path(File.join(dir, "#{Regexp.last_match(1)}.rb"))
    inline_file(rel_path, seen)
  end

  code.to_s
end

File.write(OUTPUT_FILE, inline_file(ENTRY_FILE))
puts "✅ Bundled into #{OUTPUT_FILE}"
