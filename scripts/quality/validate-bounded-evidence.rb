#!/usr/bin/env ruby
# frozen_string_literal: true

MAX_FILE_BYTES = 524_288
MAX_FILE_LINES = 4_800
MAX_RECORD_BYTES = 65_536
MAX_RECORD_LINES = 600

print_mode = ARGV.first == "--print-mode"
ARGV.shift if print_mode
abort "Usage: validate-bounded-evidence.rb [--print-mode] <evidence.log>" unless ARGV.length == 1

path = ARGV.fetch(0)
content = File.binread(path).force_encoding(Encoding::UTF_8).scrub
abort "bounded evidence exceeds the file byte limit" if content.bytesize > MAX_FILE_BYTES
abort "bounded evidence exceeds the file line limit" if content.lines.count > MAX_FILE_LINES

records = content.split(/(?=^Evidence format: bounded-v1$)/)
records.reject! { |record| record.strip.empty? }
abort "bounded evidence has no records" if records.empty?

def header(record)
  boundary = record.index("\n## Command\n")
  abort "evidence record is missing its metadata boundary" unless boundary

  record[0...boundary]
end

def result_sections(record)
  tool_versions = record.index("\n## Tool Versions\n")
  result_start = tool_versions && record.index("\n## Result\n\n", tool_versions)
  summary_start = result_start && record.index("\n## Output Summary\n", result_start)
  abort "evidence record is missing its result metadata boundary" unless result_start && summary_start

  metadata_start = result_start + "\n## Result\n\n".length
  {
    metadata: record[metadata_start...summary_start],
    output: record[(summary_start + 1)..]
  }
end

def metadata(section, pattern, label)
  matches = section.scan(pattern).flatten
  abort "#{label} metadata must appear exactly once" unless matches.length == 1

  matches.first
end

gate_mode = records.any? { |record| header(record).match?(/^Gate:|^Attempt:/) }
gate_groups = {}
gate_order = []

records.each_with_index do |record, index|
  label = "record #{index + 1}"
  abort "#{label} has an unknown evidence format" unless record.start_with?("Evidence format: bounded-v1\n")
  abort "#{label} exceeds the byte limit" if record.bytesize > MAX_RECORD_BYTES
  abort "#{label} exceeds the line limit" if record.lines.count > MAX_RECORD_LINES
  %w[Command Tool\ Versions Result Output\ Summary].each do |heading|
    abort "#{label} is missing #{heading}" unless record.include?("## #{heading.tr('\\', '')}\n")
  end

  sections = result_sections(record)
  result = sections.fetch(:metadata)
  exit_code = metadata(result, /^Exit code: (-?\d+)$/, "#{label} Exit code")
  metadata(result, /^Output SHA-256: ([0-9a-f]{64})$/, "#{label} Output SHA-256")
  metadata(result, /^Original output bytes: (\d+)$/, "#{label} Original output bytes")
  metadata(result, /^Original output lines: (\d+)$/, "#{label} Original output lines")
  summary_bytes = metadata(result, /^Summary output bytes: (\d+)$/, "#{label} Summary output bytes")
  summary_lines = metadata(result, /^Summary output lines: (\d+)$/, "#{label} Summary output lines")
  truncated = metadata(result, /^Truncated: (yes|no)$/, "#{label} Truncated")
  metadata(
    result,
    /^Selection: (success-stable-lines-v1|failure-root-context-v1)$/,
    "#{label} Selection"
  )

  record_header = header(record)
  gate_matches = record_header.scan(/^Gate: (.*)$/).flatten
  attempt_matches = record_header.scan(/^Attempt: (.*)$/).flatten
  if gate_mode
    abort "#{label} must declare exactly one Gate and Attempt" unless gate_matches.length == 1 &&
      attempt_matches.length == 1
    gate = gate_matches.first
    attempt = attempt_matches.first
    abort "#{label} has an invalid Gate ID" unless gate.match?(/\A[a-z0-9]+(?:-[a-z0-9]+)*\z/)
    abort "#{label} has an unknown Attempt" unless %w[first-failure latest].include?(attempt)
    abort "Gate records must remain in stable contiguous groups" if gate_groups.key?(gate) && gate_order.last != gate
    unless gate_groups.key?(gate)
      gate_order << gate
      gate_groups[gate] = []
    end
    gate_groups.fetch(gate) << { attempt: attempt, exit_code: Integer(exit_code, 10) }
  elsif !gate_matches.empty? || !attempt_matches.empty?
    abort "legacy and Gate evidence must not be mixed"
  end

  output = sections.fetch(:output)[/^## Output Summary\n\n```text\n(.*?)\n```\s*\z/m, 1]
  abort "#{label} has an invalid summary block" unless output
  abort "#{label} summary byte count drifted" unless output.bytesize == Integer(summary_bytes, 10)
  abort "#{label} summary line count drifted" unless output.lines.count == Integer(summary_lines, 10)
  if truncated == "yes" && !output.include?("use the redacted CI artifact for full output")
    abort "#{label} is missing the explicit truncation marker"
  end
end

if gate_mode
  gate_groups.each do |gate, attempts|
    abort "Gate #{gate} exceeds the two-record limit" if attempts.length > 2
    names = attempts.map { |attempt| attempt.fetch(:attempt) }
    abort "Gate #{gate} must contain exactly one latest attempt" unless names.count("latest") == 1
    abort "Gate #{gate} contains multiple first-failure attempts" if names.count("first-failure") > 1
    abort "Gate #{gate} attempts are out of order" unless names == %w[latest] ||
      names == %w[first-failure latest]
    first_failure = attempts.find { |attempt| attempt.fetch(:attempt) == "first-failure" }
    if first_failure && first_failure.fetch(:exit_code).zero?
      abort "Gate #{gate} first-failure must have a non-zero exit code"
    end
  end
end

puts(gate_mode ? "gate" : "legacy") if print_mode
