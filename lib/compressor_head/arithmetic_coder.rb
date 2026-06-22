module CompressorHead
  # Encodes a string as a single fraction in [0, 1) using a fixed probability
  # distribution. Pass any {symbol => probability} hash — the distribution does
  # not change between symbols.
  #
  # For an adaptive distribution (one that shifts per symbol based on context)
  # see CompressorHead::Markov::ArithmeticCoder, which composes this class.
  class ArithmeticCoder
    Result = Struct.new(:value, :precision, :steps)

    def initialize(probabilities)
      @intervals = build_intervals(probabilities)
    end

    def encode(input)
      low   = 0.0
      high  = 1.0
      steps = []

      input.each_char do |char|
        low, high = update_range(low, high, char)
        steps << { symbol: char, low: low, high: high, interval: high - low }
      end

      value     = (low + high) / 2.0
      precision = (-Math.log2(high - low)).ceil
      Result.new(value, precision, steps)
    end

    def decode(value, length:)
      result = +""
      low    = 0.0
      high   = 1.0

      length.times do
        sym = symbol_at((value - low) / (high - low))
        break unless sym
        result << sym
        low, high = update_range(low, high, sym)
      end

      result
    end

    # Narrows [low, high] by the interval assigned to symbol.
    # Called by Markov::ArithmeticCoder to share this logic across contexts.
    def update_range(low, high, symbol)
      sym_low, sym_high = interval_for(symbol)
      range = high - low
      [low + range * sym_low, low + range * sym_high]
    end

    # Returns the symbol whose interval contains `scaled` (a value in [0, 1)).
    # Called by Markov::ArithmeticCoder during decoding.
    def symbol_at(scaled)
      @intervals.find { |_, (s, e)| scaled >= s && scaled < e }&.first
    end

    def interval_for(symbol)
      @intervals[symbol] || raise(ArgumentError, "Unknown symbol: #{symbol.inspect}")
    end

    private

    def build_intervals(probabilities)
      offset = 0.0
      probabilities.each_with_object({}) do |(sym, prob), intervals|
        intervals[sym] = [offset, offset + prob]
        offset += prob
      end
    end
  end
end
