RSpec.describe "VLC pipeline" do
  describe "FrequencyTable → HuffmanTree → HuffmanCoder" do
    it "produces a lossless round-trip from analysis through encode/decode" do
      # ARRANGE
      input = "mississippi"

      # ACT — chain through all three classes as a real caller would
      table   = CompressorHead::VLC::FrequencyTable.build(input)
      tree    = CompressorHead::VLC::HuffmanTree.build(table)
      coder   = CompressorHead::VLC::HuffmanCoder.new(input)
      encoded = coder.encode
      decoded = coder.decode(encoded)

      # ASSERT
      expect(decoded).to eq(input)
      expect(tree.code_table.keys).to match_array(table.frequencies.keys)
      expect(coder.compression_ratio).to be > 1.0
    end

    it "exposes intermediate state at each stage of the pipeline" do
      # ARRANGE
      input = "banana"

      # ACT
      table = CompressorHead::VLC::FrequencyTable.build(input)
      tree  = CompressorHead::VLC::HuffmanTree.build(table)
      coder = CompressorHead::VLC::HuffmanCoder.new(input)

      # ASSERT — each stage has observable internal state
      expect(table.frequencies).not_to be_empty
      expect(table.entropy).to be > 0
      expect(tree.build_steps).not_to be_empty
      expect(tree.code_table).not_to be_empty
      expect(coder.encode).to match(/\A[01]+\z/)
    end

    it "tree average length is always at or above the entropy floor" do
      # ARRANGE
      ["hello world", "aaabbbccc", "abcdefghij"].each do |input|
        # ACT
        table = CompressorHead::VLC::FrequencyTable.build(input)
        tree  = CompressorHead::VLC::HuffmanTree.build(table)

        # ASSERT — Huffman is optimal but cannot beat entropy
        expect(tree.average_length).to be >= table.entropy - 0.0001
      end
    end

    it "uniform distributions achieve higher efficiency than highly skewed ones" do
      # ARRANGE
      # "abcd": 4 equally likely symbols → entropy = 2.0, each code = 2 bits → efficiency 1.0
      # "aaab": heavily skewed → entropy = 0.811 but integer codes force avg ≥ 1 bit → efficiency < 1
      uniform = CompressorHead::VLC::FrequencyTable.build("abcd")
      skewed  = CompressorHead::VLC::FrequencyTable.build("aaab")

      # ACT
      uniform_tree = CompressorHead::VLC::HuffmanTree.build(uniform)
      skewed_tree  = CompressorHead::VLC::HuffmanTree.build(skewed)

      # ASSERT — Huffman is optimal for uniform distributions; skewed inputs waste bits
      # because integer code lengths can't match fractional entropy perfectly
      expect(uniform_tree.efficiency).to be > skewed_tree.efficiency
    end
  end
end
