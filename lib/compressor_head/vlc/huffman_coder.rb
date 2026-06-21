module CompressorHead
  module VLC
    class HuffmanCoder
      attr_reader :input, :tree, :frequency_table

      def initialize(input)
        @input          = input
        @frequency_table = FrequencyTable.build(input)
        @tree            = HuffmanTree.build(@frequency_table)
      end

      def encode
        @encoded ||= input.chars.map { |c| tree.code_table[c] }.join
      end

      def decode(bits = encode)
        result = +""
        node   = tree.root

        bits.each_char do |bit|
          node = bit == "0" ? node.left : node.right
          if node.leaf?
            result << node.symbol
            node = tree.root
          end
        end

        result
      end

      def compression_ratio
        (input.length * 8).to_f / encode.length
      end
    end
  end
end
