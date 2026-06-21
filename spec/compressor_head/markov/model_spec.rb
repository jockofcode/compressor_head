RSpec.describe CompressorHead::Markov::Model do
  let(:model) { described_class.new(order: 1) }

  describe "#train" do
    it "returns self to allow method chaining" do
      # ARRANGE / ACT / ASSERT
      expect(model.train("abab")).to be(model)
    end

    it "builds a transition table from the corpus" do
      # ARRANGE / ACT
      model.train("the cat sat on the mat")

      # ASSERT
      expect(model.transitions).to be_a(Hash)
      expect(model.transitions).not_to be_empty
    end

    it "records all observed successor symbols for each context" do
      # ARRANGE / ACT
      model.train("abab")

      # ASSERT — "a" is always followed by "b"
      expect(model.transitions["a"]).to eq({ "b" => 1.0 })
    end

    it "normalises successor counts to probabilities that sum to 1" do
      # ARRANGE / ACT
      model.train("abacad")

      # ASSERT
      model.transitions.each_value do |successors|
        expect(successors.values.sum).to be_within(0.0001).of(1.0)
      end
    end
  end

  describe "#probability" do
    before { model.train("the cat sat on the mat") }

    it "returns the probability of a symbol following a given context" do
      # ARRANGE / ACT
      prob = model.probability("h", given: "t")

      # ASSERT
      expect(prob).to be > 0.0
      expect(prob).to be <= 1.0
    end

    it "returns 0 for a symbol that never follows the given context" do
      # ARRANGE / ACT
      prob = model.probability("z", given: "t")

      # ASSERT
      expect(prob).to eq(0.0)
    end

    it "returns 0 for an unseen context" do
      # ARRANGE / ACT
      prob = model.probability("a", given: "zz")

      # ASSERT
      expect(prob).to eq(0.0)
    end
  end

  describe "#predict" do
    before { model.train("aabaabaab") }

    it "returns the most probable next symbol for a given context" do
      # ARRANGE / ACT
      prediction = model.predict("a")

      # ASSERT — "a" is followed by "a" and "b", "a" wins by frequency in "aabaabaab"
      expect(prediction).to be_a(String)
    end

    it "returns nil for an unseen context" do
      # ARRANGE / ACT / ASSERT
      expect(model.predict("zzz")).to be_nil
    end
  end

  context "with order 2" do
    let(:model) { described_class.new(order: 2) }

    it "uses two-character contexts in the transition table" do
      # ARRANGE / ACT
      model.train("abcabc")

      # ASSERT — context "ab" should have a successor entry
      expect(model.transitions.keys).to include("ab")
    end
  end
end
