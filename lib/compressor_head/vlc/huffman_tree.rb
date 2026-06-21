module CompressorHead
  module VLC
    class HuffmanTree
      Node = Struct.new(:weight, :symbol, :left, :right) do
        def leaf?
          !symbol.nil?
        end
      end

      attr_reader :root, :build_steps

      def self.build(frequency_table)
        new(frequency_table)
      end

      def initialize(frequency_table)
        @frequency_table = frequency_table
        @build_steps = []
        @root = build_tree
      end

      def code_table
        @code_table ||= traverse(root, "")
      end

      def average_length
        @frequency_table.probabilities.sum do |symbol, prob|
          prob * code_table[symbol].length
        end
      end

      # How close to the theoretical entropy minimum (1.0 = perfect)
      def efficiency
        @frequency_table.entropy / average_length
      end

      private

      def build_tree
        forest = @frequency_table.frequencies
          .map { |symbol, weight| Node.new(weight, symbol, nil, nil) }
          .sort_by(&:weight)

        snapshot(forest)

        while forest.size > 1
          left  = forest.shift
          right = forest.shift
          parent = Node.new(left.weight + right.weight, nil, left, right)
          forest.push(parent)
          forest.sort_by!(&:weight)
          snapshot(forest)
        end

        forest.first
      end

      def snapshot(forest)
        @build_steps << forest.map { |n| { symbol: n.symbol, weight: n.weight } }
      end

      def traverse(node, code)
        # Single-symbol edge case: assign "0" so the tree is still encodable
        return { node.symbol => code.empty? ? "0" : code } if node.leaf?

        traverse(node.left, "#{code}0").merge(traverse(node.right, "#{code}1"))
      end
    end
  end
end
