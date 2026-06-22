module CompressorHead
  module Markov
    # Arithmetic coder whose probability distribution shifts with each symbol
    # based on a Markov model. At each position it asks the model for the
    # probabilities given the recent context, then delegates interval arithmetic
    # to CompressorHead::ArithmeticCoder.
    class ArithmeticCoder
      Result = Struct.new(:value, :precision, :steps)

      def initialize(model)
        @model = model
      end

      def encode(input)
        low   = 0.0
        high  = 1.0
        steps = []

        input.each_char.with_index do |char, i|
          context   = context_at(input, i)
          low, high = coder_for(context).update_range(low, high, char)
          steps << { symbol: char, context: context, low: low, high: high, interval: high - low }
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
          context = context_at(model_input, i)
          coder   = coder_for(context)
          sym     = coder.symbol_at((value - low) / (high - low))
          break unless sym
          result << sym
          low, high = coder.update_range(low, high, sym)
        end

        result
      end

      private

      def context_at(input, i)
        i >= @model.order ? input[i - @model.order, @model.order] : ""
      end

      def coder_for(context)
        probs = @model.transitions[context] || uniform_distribution
        CompressorHead::ArithmeticCoder.new(probs)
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
