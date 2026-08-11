#!/usr/bin/env ruby
# frozen_string_literal: true

VALID_MODES = %w[creatable-file directory file file-or-missing].freeze

abort "Usage: validate-evidence-path.rb <creatable-file|directory|file|file-or-missing> <path> <trusted-root>..." unless ARGV.length >= 3

mode, raw_path, *raw_roots = ARGV
abort "unknown evidence path validation mode: #{mode}" unless VALID_MODES.include?(mode)

path = File.expand_path(raw_path)
roots = raw_roots.map { |root| File.expand_path(root) }.uniq
root = roots
  .select { |candidate| path == candidate || path.start_with?("#{candidate}#{File::SEPARATOR}") }
  .max_by(&:length)
abort "evidence path is outside the trusted roots: #{raw_path}" unless root

def safe_lstat(path)
  File.lstat(path)
rescue Errno::ENOENT, Errno::ENOTDIR
  nil
end

root_stat = safe_lstat(root)
abort "trusted evidence root must be a regular directory: #{root}" unless root_stat&.directory? && !root_stat.symlink?

relative = path.delete_prefix(root).delete_prefix(File::SEPARATOR)
segments = relative.empty? ? [] : relative.split(File::SEPARATOR)
current = root

segments.each_with_index do |segment, index|
  current = File.join(current, segment)
  stat = safe_lstat(current)
  leaf = index == segments.length - 1
  if stat.nil?
    if mode == "creatable-file" || (leaf && mode == "file-or-missing")
      exit 0
    end
    abort "evidence path component is missing: #{current}"
  end
  abort "evidence path must not contain symbolic links: #{current}" if stat.symlink?
  if leaf
    expected = mode == "directory" ? stat.directory? : stat.file?
    abort "evidence path has an invalid node type: #{current}" unless expected
  else
    abort "evidence path parent must be a regular directory: #{current}" unless stat.directory?
  end
end

if segments.empty?
  expected = mode == "directory" ? root_stat.directory? : root_stat.file?
  abort "evidence path has an invalid node type: #{path}" unless expected
end
