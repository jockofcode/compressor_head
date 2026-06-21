RSpec.describe CompressorHead::VLC::HuffmanCoder do
  let(:coder) { described_class.new("banana") }

  describe "#encode" do
    it "returns a string containing only 0s and 1s" do
      # ARRANGE / ACT
      bits = coder.encode

      # ASSERT
      expect(bits).to match(/\A[01]+\z/)
    end

    it "produces fewer bits than naive 8-bit ASCII encoding" do
      # ARRANGE
      naive_bits = "banana".length * 8

      # ACT
      encoded_bits = coder.encode.length

      # ASSERT
      expect(encoded_bits).to be < naive_bits
    end

    it "returns the same bit string on repeated calls (memoized)" do
      # ARRANGE / ACT / ASSERT
      expect(coder.encode.object_id).to eq(coder.encode.object_id)
    end
  end

  describe "#decode" do
    it "reconstructs the original input from the encoded bit string" do
      # ARRANGE
      bits = coder.encode

      # ACT
      decoded = coder.decode(bits)

      # ASSERT
      expect(decoded).to eq("banana")
    end

    it "round-trips arbitrary input without loss" do
      # ARRANGE
      input = "abracadabra"
      c     = described_class.new(input)

      # ACT
      result = c.decode(c.encode)

      # ASSERT
      expect(result).to eq(input)
    end
  end

  describe "#compression_ratio" do
    it "returns a ratio greater than 1 for compressible input" do
      # ARRANGE / ACT
      ratio = coder.compression_ratio

      # ASSERT
      expect(ratio).to be > 1.0
    end

    it "reflects how many original bits each encoded bit replaces" do
      # ARRANGE
      original_bits = "banana".length * 8

      # ACT
      ratio = coder.compression_ratio

      # ASSERT
      expect(ratio).to be_within(0.01).of(original_bits.to_f / coder.encode.length)
    end
  end
end
