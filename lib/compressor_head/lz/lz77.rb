module CompressorHead
  module LZ
    class LZ77
      Token = Struct.new(:offset, :length, :char)

      attr_reader :trace

      def initialize(window_size: 255, lookahead_size: 15)
        @window_size    = window_size
        @lookahead_size = lookahead_size
        @tokens         = nil
        @trace          = nil
      end

      def compress(input)
        @tokens = []
        @trace  = []
        pos     = 0

        while pos < input.length
          window_start        = [0, pos - @window_size].max
          window              = input[window_start...pos]
          lookahead           = input[pos, @lookahead_size]
          best_offset, best_length = find_longest_match(window, lookahead)
          next_char           = input[pos + best_length] || ""
          token               = Token.new(best_offset, best_length, next_char)

          @tokens << token
          @trace  << {
            pos:       pos,
            window:    window,
            lookahead: lookahead,
            token:     { offset: token.offset, length: token.length, char: token.char }
          }

          pos += best_length + 1
        end

        self
      end

      def decompress(tokens = @tokens)
        result = +""
        tokens.each do |tok|
          if tok.length > 0
            start = result.length - tok.offset
            tok.length.times { |i| result << result[start + i] }
          end
          result << tok.char unless tok.char.empty?
        end
        result
      end

      def tokens
        @tokens&.map { |t| { offset: t.offset, length: t.length, char: t.char } }
      end

      private

      # Finds the longest match in window for the start of lookahead.
      # Supports overlapping (run-length) matches: offset < length is valid
      # because decompression copies one character at a time from result.
      def find_longest_match(window, lookahead)
        best_offset = 0
        best_length = 0

        (0...window.length).each do |start_idx|
          offset = window.length - start_idx
          len    = 0
          while len < lookahead.length && window[start_idx + (len % offset)] == lookahead[len]
            len += 1
          end
          if len > best_length
            best_length = len
            best_offset = offset
          end
        end

        [best_offset, best_length]
      end
    end
  end
end
