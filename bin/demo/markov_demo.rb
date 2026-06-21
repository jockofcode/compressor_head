#!/usr/bin/env ruby
require_relative "../../lib/compressor_head"

CORPUS = "the cat sat on the mat the rat sat on a mat"
INPUT  = "the cat"
ORDER  = 1

puts "=" * 52
puts "  Markov Chain + Arithmetic Coding"
puts "=" * 52
puts
puts %(Corpus: "#{CORPUS}")
puts "Order:  #{ORDER}  (#{ORDER}-character context window)"
puts %(Input:  "#{INPUT}")
puts

model = CompressorHead::Markov::Model.new(order: ORDER)
model.train(CORPUS)

# ── Transition Table ─────────────────────────────────
puts "── Transition Table (top contexts) " + "─" * 17

model.transitions
  .sort_by { |_, v| -v.values.max }
  .first(8)
  .each do |context, successors|
    ctx_label = context == " " ? "' '" : %("#{context}")
    bar_parts = successors.sort_by { |_, p| -p }.map do |sym, prob|
      sym_label = sym == " " ? "' '" : %("#{sym}")
      "#{sym_label}:#{format("%.2f", prob)}"
    end
    puts "  #{ctx_label.ljust(5)} → #{bar_parts.join("  ")}"
  end
puts

# ── Prediction Examples ──────────────────────────────
puts "── Prediction Examples " + "─" * 29

[["t"], ["th"], ["h"], ["ca"]].each do |ctx_chars|
  ctx  = ctx_chars.join
  pred = model.predict(ctx)
  prob = model.probability(pred.to_s, given: ctx)
  next unless pred

  puts "  After \"#{ctx}\" → predicts \"#{pred}\"  (p=#{format("%.2f", prob)})"
end
puts

# ── Arithmetic Encoding ──────────────────────────────
puts "── Arithmetic Encoding of \"#{INPUT}\" " + "─" * (18 - INPUT.length)

coder  = CompressorHead::Markov::ArithmeticCoder.new(model)
result = coder.encode(INPUT)

puts "  #{"sym".ljust(5)}  #{"context".ljust(8)}  #{"low".rjust(8)}  #{"high".rjust(8)}  interval"
puts "  " + "-" * 48

result.steps.each do |step|
  sym_l = (step[:symbol] == " " ? "' '" : %("#{step[:symbol]}")).ljust(5)
  ctx_l = (step[:context].empty? ? "(none)" : %("#{step[:context]}")).ljust(8)
  puts "  #{sym_l}  #{ctx_l}  #{format("%8.6f", step[:low])}  #{format("%8.6f", step[:high])}  #{format("%.6f", step[:interval])}"
end
puts
puts "  Encoded value: #{format("%.8f", result.value)}"
puts "  Precision:     #{result.precision} bits"
puts "  Original:      #{INPUT.length * 8} bits  (#{INPUT.length} chars × 8)"
puts "  Savings:       #{INPUT.length * 8 - result.precision} bits"
puts

# ── Decoding ─────────────────────────────────────────
puts "── Decoding " + "─" * 41

decoded = coder.decode(result.value, model_input: INPUT, length: INPUT.length)
puts "  Decoded: \"#{decoded}\"  #{decoded == INPUT ? "✓" : "✗ MISMATCH"}"
