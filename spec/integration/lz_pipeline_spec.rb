RSpec.describe "LZ pipeline" do
  let(:input) { "TOBEORNOTTOBEORTOBEORNOT" }

  describe "LZ77 and LZW on the same input" do
    it "both algorithms recover the original string losslessly" do
      # ARRANGE
      lz77 = CompressorHead::LZ::LZ77.new(window_size: 255, lookahead_size: 15)
      lzw  = CompressorHead::LZ::LZW.new

      # ACT
      lz77.compress(input)
      lzw.compress(input)

      # ASSERT
      expect(lz77.decompress).to eq(input)
      expect(lzw.decompress).to  eq(input)
    end

    it "both produce fewer output units than the input has characters" do
      # ARRANGE
      lz77 = CompressorHead::LZ::LZ77.new(window_size: 255, lookahead_size: 15)
      lzw  = CompressorHead::LZ::LZW.new

      # ACT
      lz77.compress(input)
      lzw.compress(input)

      # ASSERT
      expect(lz77.tokens.length).to be < input.length
      expect(lzw.codes.length).to   be < input.length
    end

    it "LZ77 trace has the same number of entries as the token stream" do
      # ARRANGE
      lz77 = CompressorHead::LZ::LZ77.new(window_size: 10, lookahead_size: 4)

      # ACT
      lz77.compress(input)

      # ASSERT — one trace entry per emitted token
      expect(lz77.trace.length).to eq(lz77.tokens.length)
    end

    it "LZW dictionary grows monotonically across steps" do
      # ARRANGE
      lzw = CompressorHead::LZ::LZW.new
      lzw.compress(input)
      steps = (0..5).map { |s| lzw.dictionary_at(step: s).size }

      # ASSERT — each step adds exactly one entry
      steps.each_cons(2) do |prev, curr|
        expect(curr).to eq(prev + 1)
      end
    end

    it "LZ77 back-references correctly reconstruct overlapping (run-length) patterns" do
      # ARRANGE — "aaaaa" forces the decoder to copy a character into itself
      repeated = "aaaaa"
      lz77     = CompressorHead::LZ::LZ77.new(window_size: 10, lookahead_size: 10)

      # ACT
      lz77.compress(repeated)
      run_token = lz77.tokens.find { |t| t[:length] > 1 }

      # ASSERT
      expect(lz77.decompress).to eq(repeated)
      expect(run_token[:offset]).to eq(1)
    end
  end
end
