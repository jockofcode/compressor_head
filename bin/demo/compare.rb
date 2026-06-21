#!/usr/bin/env ruby
require_relative "../../lib/compressor_head"

INPUT  = "TOBEORNOTTOBEORTOBEORNOT"
CORPUS = INPUT  # use the same text as the Markov training corpus

puts "=" * 60
puts "  Compression Algorithm Comparison"
puts "=" * 60
puts
puts %(Input:  "#{INPUT}")
puts "Length: #{INPUT.length} characters  /  #{INPUT.length * 8} bits"
puts

results = {}

# ── Huffman (VLC) ────────────────────────────────────
coder = CompressorHead::VLC::HuffmanCoder.new(INPUT)
table = coder.frequency_table
tree  = coder.tree
bits  = coder.encode.length

results[:huffman] = {
  label:     "Huffman (VLC)",
  bits:      bits,
  ratio:     coder.compression_ratio,
  note:      "entropy #{format("%.2f", table.entropy)} b/sym, tree efficiency #{format("%.1f", tree.efficiency * 100)}%"
}

# ── LZ77 ─────────────────────────────────────────────
lz77 = CompressorHead::LZ::LZ77.new(window_size: 255, lookahead_size: 15)
lz77.compress(INPUT)
back_refs = lz77.tokens.count { |t| t[:length] > 0 }

results[:lz77] = {
  label: "LZ77",
  bits:  nil,
  ratio: INPUT.length.to_f / lz77.tokens.length,
  note:  "#{lz77.tokens.length} tokens (#{back_refs} back-refs, #{lz77.tokens.length - back_refs} literals)"
}

# ── LZW ──────────────────────────────────────────────
lzw = CompressorHead::LZ::LZW.new
lzw.compress(INPUT)

avg_code_bits = Math.log2(128 + lzw.codes.length).ceil
lzw_bits      = lzw.codes.length * avg_code_bits

results[:lzw] = {
  label: "LZW",
  bits:  lzw_bits,
  ratio: (INPUT.length * 8).to_f / lzw_bits,
  note:  "#{lzw.codes.length} codes × ~#{avg_code_bits} bits each"
}

# ── Markov + Arithmetic ───────────────────────────────
model = CompressorHead::Markov::Model.new(order: 1).train(CORPUS)
ac    = CompressorHead::Markov::ArithmeticCoder.new(model)
enc   = ac.encode(INPUT)

results[:markov] = {
  label: "Markov + Arithmetic",
  bits:  enc.precision,
  ratio: (INPUT.length * 8).to_f / enc.precision,
  note:  "order-1 model, #{format("%.2f", model.transitions.values.map { |v| -v.values.sum { |p| p > 0 ? p * Math.log2(p) : 0 } }.sum / model.transitions.size)} avg context entropy"
}

# ── Results Table ────────────────────────────────────
puts "── Results " + "─" * 49

col_w = [20, 8, 7, 0]
header = "  #{"Algorithm".ljust(col_w[0])}  #{"Bits".rjust(col_w[1])}  #{"Ratio".rjust(col_w[2])}  Notes"
puts header
puts "  " + "-" * 56

results.each_value do |r|
  bits_s  = r[:bits] ? r[:bits].to_s.rjust(col_w[1]) : "#{"(tokens)".rjust(col_w[1])}"
  ratio_s = format("%.2f×", r[:ratio]).rjust(col_w[2])
  puts "  #{r[:label].ljust(col_w[0])}  #{bits_s}  #{ratio_s}  #{r[:note]}"
end

puts
puts "  Original: #{INPUT.length * 8} bits"
puts
puts "── Round-trip Verification " + "─" * 33
puts

[
  ["Huffman",            CompressorHead::VLC::HuffmanCoder.new(INPUT).decode],
  ["LZ77",              lz77.decompress],
  ["LZW",               lzw.decompress],
  ["Markov+Arithmetic", ac.decode(enc.value, model_input: INPUT, length: INPUT.length)]
].each do |name, decoded|
  status = decoded == INPUT ? "✓  lossless" : "✗  MISMATCH: #{decoded.inspect}"
  puts "  #{name.ljust(20)}  #{status}"
end
