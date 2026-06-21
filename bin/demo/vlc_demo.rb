#!/usr/bin/env ruby
require_relative "../../lib/compressor_head"

INPUT = "mississippi"

puts "=" * 52
puts "  Huffman Coding (Variable Length Codes)"
puts "=" * 52
puts
puts %(Input: "#{INPUT}")
puts

# ── Step 1: Frequency Analysis ───────────────────────
puts "── Frequency Analysis " + "─" * 30

table = CompressorHead::VLC::FrequencyTable.build(INPUT)
bar_max = table.frequencies.values.max

table.frequencies.sort_by { |_, c| -c }.each do |sym, count|
  label = sym == " " ? "' '" : %("#{sym}")
  bar   = "█" * ((count.to_f / bar_max) * 20).round
  prob  = format("%.3f", table.probabilities[sym])
  puts "  #{label.ljust(4)} #{count.to_s.rjust(2)}×  #{bar.ljust(20)}  #{prob}"
end
puts
puts "  Shannon entropy: #{format("%.3f", table.entropy)} bits/symbol"
puts "  (theoretical minimum bits needed per character)"
puts

# ── Step 2: Building the Huffman Tree ────────────────
puts "── Building Huffman Tree " + "─" * 27

tree = CompressorHead::VLC::HuffmanTree.build(table)

tree.build_steps.each_with_index do |step, i|
  label = i == 0 ? "initial" : "merge #{i}"
  nodes = step.map { |n| n[:symbol] ? %("#{n[:symbol]}"[#{n[:weight]}]) : "[internal](#{n[:weight]})" }
  puts "  Step #{i + 1} (#{label}): #{nodes.join("  ")}"
end
puts

# ── Step 3: Code Table ───────────────────────────────
puts "── Code Table " + "─" * 38

tree.code_table.sort_by { |_, code| [code.length, code] }.each do |sym, code|
  label = sym == " " ? "' '" : %("#{sym}")
  puts "  #{label.ljust(4)} → #{code.ljust(8)} (#{code.length} bit#{code.length == 1 ? "" : "s"})"
end
puts
puts "  Average code length: #{format("%.3f", tree.average_length)} bits/symbol"
puts "  Efficiency vs entropy: #{format("%.1f", tree.efficiency * 100)}%"
puts

# ── Step 4: Encoding & Decoding ──────────────────────
puts "── Encode / Decode " + "─" * 33

coder         = CompressorHead::VLC::HuffmanCoder.new(INPUT)
encoded       = coder.encode
decoded       = coder.decode(encoded)
original_bits = INPUT.length * 8

puts "  Encoded:  #{encoded}"
puts "  Decoded:  #{decoded}  #{decoded == INPUT ? "✓" : "✗ MISMATCH"}"
puts
puts "  Original: #{original_bits} bits  (#{INPUT.length} chars × 8)"
puts "  Encoded:  #{encoded.length} bits"
puts "  Ratio:    #{format("%.2f", coder.compression_ratio)}×"
