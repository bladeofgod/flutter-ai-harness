#!/usr/bin/env ruby
# frozen_string_literal: true

abort "Usage: update-gate-evidence.rb <existing.log> <latest-record> <output.tmp>" unless ARGV.length == 3

existing_path, latest_path, output_path = ARGV

def read_utf8(path)
  File.open(path, "rb") do |file|
    file.rewind
    file.read
  end.force_encoding(Encoding::UTF_8).scrub
end

def records(content)
  content.split(/(?=^Evidence format: bounded-v1$)/).reject { |record| record.strip.empty? }
end

def header(record)
  boundary = record.index("\n## Command\n")
  abort "evidence record is missing its metadata boundary" unless boundary

  record[0...boundary]
end

def result_metadata(record)
  tool_versions = record.index("\n## Tool Versions\n")
  start = tool_versions && record.index("\n## Result\n\n", tool_versions)
  finish = start && record.index("\n## Output Summary\n", start)
  abort "evidence record is missing its result metadata boundary" unless start && finish

  record[(start + "\n## Result\n\n".length)...finish]
end

def metadata(section, pattern, label)
  matches = section.scan(pattern).flatten
  abort "#{label} metadata must appear exactly once" unless matches.length == 1

  matches.first
end

latest = read_utf8(latest_path)
latest_header = header(latest)
latest_gate = metadata(latest_header, /^Gate: (.+)$/, "Gate")
latest_attempt = metadata(latest_header, /^Attempt: (.+)$/, "Attempt")
abort "new Gate evidence record must be latest" unless latest_attempt == "latest"

groups = {}
order = []
records(read_utf8(existing_path)).each do |record|
  gate = metadata(header(record), /^Gate: (.+)$/, "Gate")
  order << gate unless groups.key?(gate)
  groups[gate] ||= []
  groups.fetch(gate) << record
end

unless groups.key?(latest_gate)
  order << latest_gate
  groups[latest_gate] = []
end

previous = groups.fetch(latest_gate)
first_failure = previous.find do |record|
  metadata(header(record), /^Attempt: (.+)$/, "Attempt") == "first-failure"
end
previous_latest = previous.find do |record|
  metadata(header(record), /^Attempt: (.+)$/, "Attempt") == "latest"
end
if first_failure.nil? && previous_latest
  exit_code = Integer(metadata(result_metadata(previous_latest), /^Exit code: (-?\d+)$/, "Exit code"), 10)
  first_failure = previous_latest.sub(/^Attempt: latest$/, "Attempt: first-failure") unless exit_code.zero?
end

groups[latest_gate] = [first_failure, latest].compact
normalized = order.flat_map { |gate| groups.fetch(gate) }
  .map { |record| record.sub(/\n*\z/, "\n") }
File.binwrite(output_path, normalized.join("\n"))
