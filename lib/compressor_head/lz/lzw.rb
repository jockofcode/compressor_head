module CompressorHead
  module LZ
    class LZW
      attr_reader :codes

      def compress(input)
        dict               = initial_dictionary
        @dictionary_states = []
        @codes             = []
        w                  = ""

        input.each_char do |c|
          wc = w + c
          if dict.key?(wc)
            w = wc
          else
            @codes << dict[w] unless w.empty?
            dict[wc] = dict.size
            @dictionary_states << { string: wc, code: dict[wc] }
            w = c
          end
        end
        @codes << dict[w] unless w.empty?

        self
      end

      def decompress(codes = @codes)
        dict   = initial_dictionary.invert  # code => string
        result = +""
        return result if codes.empty?

        w = dict[codes.first]
        result << w

        codes[1..].each do |code|
          entry = if dict.key?(code)
                    dict[code]
                  else
                    # Edge case: encoder added this entry just before emitting it
                    w + w[0]
                  end
          result << entry
          dict[dict.size] = w + entry[0]
          w = entry
        end

        result
      end

      # Returns the dictionary as it existed after `step` entries were added beyond the initial set
      def dictionary_at(step:)
        base = initial_dictionary
        @dictionary_states[0, step].each_with_object(base.dup) do |state, dict|
          dict[state[:string]] = state[:code]
        end
      end

      private

      def initial_dictionary
        (0..127).each_with_object({}) { |i, dict| dict[i.chr] = i }
      end
    end
  end
end
