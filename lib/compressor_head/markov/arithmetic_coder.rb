module CompressorHead
  module Markov
    class ArithmeticCoder
      # Holds the result of an encode call with enough info to decode it
      Result = Struct.new(:value, :precision, :steps)

      def initialize(model)
        @model = model
      end

      def encode(input)
        low    = 0.0
        high   = 1.0
        steps  = []

        input.each_char.with_index do |char, i|
          context    = i >= @model.order ? input[i - @model.order, @model.order] : ""
          range      = high - low
          intervals  = build_intervals(context)

          sym_low, sym_high = intervals[char] || [0.0, 1.0 / intervals.size]

          high = low + range * sym_high
          low  = low + range * sym_low

          steps << {
            symbol:   char,
            context:  context,
            low:      low,
            high:     high,
            interval: high - low
          }
        end

        value     = (low + high) / 2.0
        precision = (-Math.log2(high - low)).ceil

        Result.new(value, precision, steps)
      end

      def decode(value, model_input:, length:)
        result = +""
        low    = 0.0
        high   = 1.0

        length.times do |i|
          range     = high - low
          scaled    = (value - low) / range
          context   = i >= @model.order ? model_input[i - @model.order, @model.order] : ""
          intervals = build_intervals(context)

          sym = intervals.find { |_char, (s_low, s_high)| scaled >= s_low && scaled < s_high }&.first
          break unless sym

          result << sym
          sym_low, sym_high = intervals[sym]
          high = low + range * sym_high
          low  = low + range * sym_low
        end

        result
      end

      private

      # Partition [0, 1) into non-overlapping intervals, one per symbol,
      # sized proportionally to the model's predicted probabilities.
      def build_intervals(context)
        probs = @model.transitions[context] || uniform_distribution

        offset = 0.0
        probs.each_with_object({}) do |(sym, prob), intervals|
          intervals[sym] = [offset, offset + prob]
          offset += prob
        end
      end

      def uniform_distribution
        all_symbols = @model.transitions.values.flat_map(&:keys).uniq.sort
        return { " " => 1.0 } if all_symbols.empty?

        prob = 1.0 / all_symbols.size
        all_symbols.each_with_object({}) { |s, h| h[s] = prob }
      end
    end
  end
end
