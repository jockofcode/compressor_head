RSpec.describe CompressorHead::LZ::LZW do
  let(:lzw) { described_class.new }

  describe "#compress" do
    it "returns self to allow method chaining" do
      # ARRANGE / ACT / ASSERT
      expect(lzw.compress("ABC")).to be(lzw)
    end

    it "returns an array of integer codes" do
      # ARRANGE / ACT
      lzw.compress("TOBEORNOTTOBEORTOBEORNOT")

      # ASSERT
      expect(lzw.codes).to all(be_a(Integer))
    end

    it "produces fewer codes than input characters for a repetitive string" do
      # ARRANGE
      input = "TOBEORNOTTOBEORTOBEORNOT"

      # ACT
      lzw.compress(input)

      # ASSERT
      expect(lzw.codes.length).to be < input.length
    end

    it "encodes a single-character string as one code" do
      # ARRANGE / ACT
      lzw.compress("A")

      # ASSERT
      expect(lzw.codes.length).to eq(1)
      expect(lzw.codes.first).to eq("A".ord)
    end
  end

  describe "#decompress" do
    it "reconstructs the original string from the code stream" do
      # ARRANGE
      lzw.compress("TOBEORNOTTOBEORTOBEORNOT")
      codes = lzw.codes

      # ACT
      result = lzw.decompress(codes)

      # ASSERT
      expect(result).to eq("TOBEORNOTTOBEORTOBEORNOT")
    end

    it "round-trips arbitrary ASCII input" do
      # ARRANGE
      input = "the quick brown fox"
      lzw.compress(input)

      # ACT / ASSERT
      expect(lzw.decompress).to eq(input)
    end

    it "handles the missing-code edge case during decompression" do
      # ARRANGE — "ababab..." triggers the edge case where the decoder hasn't
      # yet added the code that the encoder just emitted
      input = "ababababab"
      lzw.compress(input)

      # ACT / ASSERT
      expect(lzw.decompress).to eq(input)
    end

    it "returns an empty string for an empty code stream" do
      # ARRANGE / ACT / ASSERT
      expect(lzw.decompress([])).to eq("")
    end
  end

  describe "#dictionary_at" do
    it "returns the initial 128-entry dictionary at step 0" do
      # ARRANGE
      lzw.compress("TOBEORNOTTOBEORTOBEORNOT")

      # ACT
      dict = lzw.dictionary_at(step: 0)

      # ASSERT
      expect(dict.size).to eq(128)
    end

    it "grows the dictionary by one entry per step" do
      # ARRANGE
      lzw.compress("TOBEORNOTTOBEORTOBEORNOT")

      # ACT
      dict_step1 = lzw.dictionary_at(step: 1)
      dict_step2 = lzw.dictionary_at(step: 2)

      # ASSERT
      expect(dict_step2.size - dict_step1.size).to eq(1)
    end

    it "contains only single-character entries at step 0" do
      # ARRANGE
      lzw.compress("ABAB")

      # ACT
      dict = lzw.dictionary_at(step: 0)

      # ASSERT
      expect(dict.keys).to all(have_attributes(length: 1))
    end

    it "adds multi-character strings as the dictionary grows" do
      # ARRANGE
      lzw.compress("ABABAB")

      # ACT
      dict = lzw.dictionary_at(step: 1)

      # ASSERT
      expect(dict.keys).to include(have_attributes(length: 2))
    end
  end
end
