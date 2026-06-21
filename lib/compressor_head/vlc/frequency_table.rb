module CompressorHead
  module VLC
    class FrequencyTable
      attr_reader :frequencies

      def self.build(input)
        new(input.chars.tally)
      end

      def initialize(frequencies)
        @frequencies = frequencies
      end

      def total
        @total ||= frequencies.values.sum
      end

      def probabilities
        frequencies.transform_values { |count| count.to_f / total }
      end

      # Shannon entropy: theoretical minimum bits per symbol for this source
      def entropy
        probabilities.values.sum { |p| p > 0 ? -p * Math.log2(p) : 0.0 }
      end
    end
  end
end
