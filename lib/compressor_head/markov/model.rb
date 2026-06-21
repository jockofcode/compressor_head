module CompressorHead
  module Markov
    class Model
      attr_reader :order, :transitions

      def initialize(order: 1)
        @order       = order
        @transitions = {}
      end

      # Builds a probability table from corpus: context => { next_symbol => probability }
      def train(corpus)
        counts = Hash.new { |h, k| h[k] = Hash.new(0) }

        corpus.each_char.with_index do |_char, i|
          context    = corpus[i, @order]
          next_sym   = corpus[i + @order]
          break unless next_sym

          counts[context][next_sym] += 1
        end

        @transitions = counts.transform_values do |next_counts|
          total = next_counts.values.sum.to_f
          next_counts.transform_values { |c| c / total }
        end

        self
      end

      def probability(symbol, given:)
        (@transitions[given] || {})[symbol] || 0.0
      end

      def predict(context)
        probs = @transitions[context] || {}
        return nil if probs.empty?

        probs.max_by { |_sym, prob| prob }&.first
      end
    end
  end
end
