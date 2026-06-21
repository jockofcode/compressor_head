#!/usr/bin/env ruby
require_relative "../../lib/compressor_head"

INPUT         = "abracadabra"
WINDOW_SIZE   = 8
LOOKAHEAD     = 4

puts "=" * 52
puts "  LZ77 Compression (Sliding Window)"
puts "=" * 52
puts
puts %(Input:     "#{INPUT}")
puts "Window:    #{WINDOW_SIZE} chars"
puts "Lookahead: #{LOOKAHEAD} chars"
puts

# ── Compression Trace ────────────────────────────────
puts "── Compression Trace " + "─" * 31

lz = CompressorHead::LZ::LZ77.new(window_size: WINDOW_SIZE, lookahead_size: LOOKAHEAD)
lz.compress(INPUT)

puts "  #{"pos".rjust(3)}  #{"window".ljust(WINDOW_SIZE + 2)}  #{"lookahead".ljust(LOOKAHEAD + 2)}  token"
puts "  " + "-" * 48

lz.trace.each do |step|
  t       = step[:token]
  pos_s   = step[:pos].to_s.rjust(3)
  win_s   = %("#{step[:window]}").ljust(WINDOW_SIZE + 2)
  look_s  = %("#{step[:lookahead]}").ljust(LOOKAHEAD + 2)
  tok_s   = "(#{t[:offset]}, #{t[:length]}, #{t[:char].inspect})"
  note    = t[:length] == 0 ? "  literal" : "  back-ref [#{t[:length]} char#{t[:length] == 1 ? "" : "s"} from -#{t[:offset]}]"
  puts "  #{pos_s}  #{win_s}  #{look_s}  #{tok_s}#{note}"
end
puts

# ── Token Summary ────────────────────────────────────
puts "── Token Summary " + "─" * 35

tokens      = lz.tokens
back_refs   = tokens.count { |t| t[:length] > 0 }
chars_saved = tokens.sum { |t| t[:length] }

puts "  Total tokens:    #{tokens.length}  (for #{INPUT.length} input characters)"
puts "  Literals:        #{tokens.length - back_refs}"
puts "  Back-references: #{back_refs}  (encoded #{chars_saved} characters by reference)"
puts

# ── Decompression ────────────────────────────────────
puts "── Decompression " + "─" * 35

decoded = lz.decompress
puts "  Decoded: \"#{decoded}\"  #{decoded == INPUT ? "✓" : "✗ MISMATCH"}"
