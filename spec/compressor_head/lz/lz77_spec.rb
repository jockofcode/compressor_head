RSpec.describe CompressorHead::LZ::LZ77 do
  let(:lz) { described_class.new(window_size: 10, lookahead_size: 4) }

  describe "#compress" do
    it "returns self to allow method chaining" do
      # ARRANGE / ACT / ASSERT
      expect(lz.compress("abc")).to be(lz)
    end

    it "encodes a string with no repetition as all literal tokens" do
      # ARRANGE / ACT
      lz.compress("abcd")

      # ASSERT — every token should be a (0, 0, char) literal
      expect(lz.tokens).to all(include(offset: 0, length: 0))
    end

    it "uses a back-reference token when a pattern repeats" do
      # ARRANGE / ACT
      lz.compress("abcabc")

      # ASSERT — at least one token should have a non-zero offset/length
      expect(lz.tokens).to include(include(offset: be >= 1, length: be >= 1))
    end

    it "encodes a run-length repetition with offset 1" do
      # ARRANGE / ACT
      lz.compress("aaaa")
      tokens = lz.tokens

      # ASSERT — second token covers the run: offset 1 because it copies from one step back
      run_token = tokens.find { |t| t[:length] > 0 }
      expect(run_token[:offset]).to eq(1)
      expect(run_token[:length]).to eq(3)
    end
  end

  describe "#tokens" do
    it "returns an array of hashes with offset, length, and char keys" do
      # ARRANGE / ACT
      lz.compress("hello")

      # ASSERT
      lz.tokens.each do |token|
        expect(token).to include(:offset, :length, :char)
        expect(token[:offset]).to be_a(Integer)
        expect(token[:length]).to be_a(Integer)
        expect(token[:char]).to be_a(String)
      end
    end
  end

  describe "#decompress" do
    it "reconstructs the original string from the token stream" do
      # ARRANGE
      lz.compress("abracadabra")

      # ACT
      result = lz.decompress

      # ASSERT
      expect(result).to eq("abracadabra")
    end

    it "round-trips a string with no repeated patterns" do
      # ARRANGE
      input = "xyz"
      lz.compress(input)

      # ACT / ASSERT
      expect(lz.decompress).to eq(input)
    end

    it "round-trips a run-length string" do
      # ARRANGE
      input = "aaaaaaa"
      lz.compress(input)

      # ACT / ASSERT
      expect(lz.decompress).to eq(input)
    end

    it "round-trips a complex repeated pattern" do
      # ARRANGE
      input = "TOBEORNOTTOBEORTOBEORNOT"
      lz.compress(input)

      # ACT / ASSERT
      expect(lz.decompress).to eq(input)
    end
  end

  describe "#trace" do
    it "records one entry per emitted token" do
      # ARRANGE / ACT
      lz.compress("abcabc")
      tokens = lz.tokens

      # ASSERT
      expect(lz.trace.length).to eq(tokens.length)
    end

    it "captures the window and lookahead at each step" do
      # ARRANGE / ACT
      lz.compress("abcabc")

      # ASSERT
      lz.trace.each do |step|
        expect(step).to include(:pos, :window, :lookahead, :token)
      end
    end

    it "starts with an empty window at position 0" do
      # ARRANGE / ACT
      lz.compress("abc")

      # ASSERT
      expect(lz.trace.first[:window]).to eq("")
      expect(lz.trace.first[:pos]).to eq(0)
    end
  end
end
