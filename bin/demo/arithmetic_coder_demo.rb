#!/usr/bin/env ruby
require_relative "../../lib/compressor_head"

puts "=" * 52
puts "  Arithmetic Coding (Standalone)"
puts "=" * 52
puts
puts "Arithmetic coding encodes a string as a single"
puts "fraction in [0, 1). Each symbol narrows the interval"
puts "proportionally to its probability."
puts

# ── Part 1: Custom Distribution ──────────────────────
puts "── Part 1: Custom Distribution " + "─" * 21

PROBS = { "a" => 0.5, "b" => 0.25, "c" => 0.25 }
INPUT = "aabac"

puts "Probabilities: #{PROBS.map { |s, p| "\"#{s}\"=>#{p}" }.join(", ")}"
puts %(Input: "#{INPUT}")
puts

coder  = CompressorHead::ArithmeticCoder.new(PROBS)
result = coder.encode(INPUT)

puts "  #{"sym".ljust(5)}  #{"low".rjust(10)}  #{"high".rjust(10)}  interval"
puts "  " + "-" * 44
result.steps.each do |step|
  puts "  #{%("#{step[:symbol]}").ljust(5)}  #{format("%10.6f", step[:low])}  #{format("%10.6f", step[:high])}  #{format("%.6f", step[:interval])}"
end
puts
puts "  Encoded value: #{format("%.8f", result.value)}"
puts "  Precision:     #{result.precision} bits"
puts "  Original:      #{INPUT.length * 8} bits  (#{INPUT.length} chars × 8)"
puts
decoded = coder.decode(result.value, length: INPUT.length)
puts "  Decoded: \"#{decoded}\"  #{decoded == INPUT ? "✓" : "✗ MISMATCH"}"
puts

# ── Part 2: FrequencyTable → ArithmeticCoder ─────────
puts "── Part 2: FrequencyTable → ArithmeticCoder " + "─" * 8

# Use an extremely skewed distribution to show where arithmetic
# beats Huffman: "aaaaaab" has two symbols, so Huffman must use
# 1 bit per symbol (7 bits total), but arithmetic coding respects
# the actual probabilities and needs far fewer.
INPUT2 = "aaaaaab"

table = CompressorHead::VLC::FrequencyTable.build(INPUT2)
puts %(Input: "#{INPUT2}")
puts
puts "  FrequencyTable probabilities:"
table.probabilities.sort_by { |_, p| -p }.each do |sym, prob|
  puts "    \"#{sym}\"  #{format("%.3f", prob)}"
end
puts "  Shannon entropy: #{format("%.3f", table.entropy)} bits/symbol"
puts "  Minimum bits for #{INPUT2.length} symbols: #{(table.entropy * INPUT2.length).ceil}"
puts

# Arithmetic coding with exact symbol probabilities
ac_coder  = CompressorHead::ArithmeticCoder.new(table.probabilities)
ac_result = ac_coder.encode(INPUT2)

# Huffman coding
huff_coder  = CompressorHead::VLC::HuffmanCoder.new(INPUT2)
huff_bits   = huff_coder.encode.length
entropy_bits = (table.entropy * INPUT2.length).ceil

puts "── Huffman vs Arithmetic " + "─" * 27
puts
puts "  #{"Method".ljust(22)}  #{"Bits".rjust(5)}  #{"Bits/sym".rjust(8)}  vs entropy"
puts "  " + "-" * 50
puts "  #{"Entropy floor".ljust(22)}  #{entropy_bits.to_s.rjust(5)}  #{format("%8.3f", table.entropy)}  —"
puts "  #{"Arithmetic coding".ljust(22)}  #{ac_result.precision.to_s.rjust(5)}  #{format("%8.3f", ac_result.precision.to_f / INPUT2.length)}  +#{format("%.3f", (ac_result.precision.to_f / INPUT2.length) - table.entropy)}"
puts "  #{"Huffman coding".ljust(22)}  #{huff_bits.to_s.rjust(5)}  #{format("%8.3f", huff_bits.to_f / INPUT2.length)}  +#{format("%.3f", (huff_bits.to_f / INPUT2.length) - table.entropy)}"
puts
puts "  Huffman is limited to integer code lengths. With only two"
puts "  symbols it must assign 1 bit to each — even \"a\" at 85.7%."
puts "  Arithmetic coding has no integer constraint and stays"
puts "  within 1 bit of the entropy floor."
puts
ac_decoded = ac_coder.decode(ac_result.value, length: INPUT2.length)
puts "  Decoded: \"#{ac_decoded}\"  #{ac_decoded == INPUT2 ? "✓" : "✗ MISMATCH"}"
