#!/usr/bin/env ruby
require_relative "../../lib/compressor_head"

INPUT = "TOBEORNOTTOBEORTOBEORNOT"

puts "=" * 52
puts "  LZW Compression (Growing Dictionary)"
puts "=" * 52
puts
puts %(Input: "#{INPUT}")
puts "Length: #{INPUT.length} characters"
puts

lzw = CompressorHead::LZ::LZW.new
lzw.compress(INPUT)

# ── Dictionary Growth ────────────────────────────────
puts "── Dictionary Growth " + "─" * 31

[1, 2, 3, 5, 10, lzw.codes.length].uniq.each do |step|
  dict     = lzw.dictionary_at(step: step)
  new_keys = dict.keys.select { |k| k.length > 1 }
  next if new_keys.empty? && step > 0

  puts "  After #{step.to_s.rjust(2)} addition#{"s" if step != 1}:"
  new_keys.last(4).each { |k| puts "    #{dict[k].to_s.rjust(4)} → \"#{k}\"" }
  puts "    (#{dict.size} total entries)" if step > 1
  puts
end

# ── Code Stream ──────────────────────────────────────
puts "── Code Stream " + "─" * 37

puts "  #{lzw.codes.inspect}"
puts
puts "  Input length:  #{INPUT.length} characters"
puts "  Code count:    #{lzw.codes.length}"
puts "  Reduction:     #{format("%.1f", (1 - lzw.codes.length.to_f / INPUT.length) * 100)}% fewer output units"
puts

# ── Decompression ────────────────────────────────────
puts "── Decompression " + "─" * 35

decoded = lzw.decompress
puts "  Decoded: \"#{decoded}\"  #{decoded == INPUT ? "✓" : "✗ MISMATCH"}"
