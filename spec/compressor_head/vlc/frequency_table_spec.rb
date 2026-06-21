RSpec.describe CompressorHead::VLC::FrequencyTable do
  describe ".build" do
    it "counts symbol frequencies from an input string" do
      # ARRANGE / ACT
      table = described_class.build("banana")

      # ASSERT
      expect(table.frequencies).to eq({ "b" => 1, "a" => 3, "n" => 2 })
    end

    it "treats each character as a distinct symbol" do
      # ARRANGE / ACT
      table = described_class.build("aab")

      # ASSERT
      expect(table.frequencies.keys).to match_array(["a", "b"])
    end
  end

  describe "#probabilities" do
    it "converts frequencies to proportional probabilities that sum to 1" do
      # ARRANGE
      table = described_class.build("banana")

      # ACT
      probs = table.probabilities

      # ASSERT
      expect(probs["a"]).to be_within(0.001).of(0.5)
      expect(probs["n"]).to be_within(0.001).of(0.333)
      expect(probs["b"]).to be_within(0.001).of(0.167)
      expect(probs.values.sum).to be_within(0.0001).of(1.0)
    end
  end

  describe "#entropy" do
    it "calculates Shannon entropy in bits per symbol" do
      # ARRANGE
      table = described_class.build("banana")

      # ACT
      e = table.entropy

      # ASSERT
      expect(e).to be_within(0.001).of(1.459)
    end

    it "returns 0 for a source with only one unique symbol" do
      # ARRANGE
      table = described_class.build("aaaa")

      # ACT / ASSERT
      expect(table.entropy).to eq(0.0)
    end

    it "returns log2(n) for n equally probable symbols" do
      # ARRANGE — 4 symbols each appearing once → entropy = log2(4) = 2.0
      table = described_class.build("abcd")

      # ACT / ASSERT
      expect(table.entropy).to be_within(0.001).of(2.0)
    end
  end
end
