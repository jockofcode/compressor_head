RSpec.describe CompressorHead::VLC::HuffmanTree do
  let(:table) { CompressorHead::VLC::FrequencyTable.build("banana") }
  let(:tree)  { described_class.build(table) }

  describe "#code_table" do
    it "assigns a binary code to every symbol in the frequency table" do
      # ARRANGE / ACT
      codes = tree.code_table

      # ASSERT
      expect(codes.keys).to match_array(%w[b a n])
      expect(codes.values).to all(match(/\A[01]+\z/))
    end

    it "assigns a shorter code to the most frequent symbol" do
      # ARRANGE / ACT
      codes = tree.code_table

      # ASSERT — "a" appears most often and should have the shortest code
      expect(codes["a"].length).to be < codes["b"].length
    end

    it "produces prefix-free codes so no code is a prefix of another" do
      # ARRANGE / ACT
      codes = tree.code_table.values

      # ASSERT
      codes.each do |code|
        other_codes = codes - [code]
        other_codes.each { |other| expect(other).not_to start_with(code) }
      end
    end
  end

  describe "#build_steps" do
    it "records the initial forest state plus one snapshot per merge" do
      # ARRANGE / ACT — 3 unique symbols requires 2 merges = 3 snapshots
      steps = tree.build_steps

      # ASSERT
      expect(steps.length).to eq(3)
    end

    it "starts with all symbols as individual leaf nodes" do
      # ARRANGE / ACT
      first_step = tree.build_steps.first

      # ASSERT
      expect(first_step.map { |n| n[:symbol] }).to match_array(%w[b a n])
    end

    it "ends with a single root node that has the total symbol count as weight" do
      # ARRANGE / ACT
      last_step = tree.build_steps.last

      # ASSERT — "banana" has 6 characters, root weight must equal 6
      expect(last_step.length).to eq(1)
      expect(last_step.first[:weight]).to eq(6)
    end
  end

  describe "#average_length" do
    it "returns the probability-weighted mean code length" do
      # ARRANGE / ACT
      avg = tree.average_length

      # ASSERT — must be at or above entropy (1.459) and below 3 bits/symbol
      expect(avg).to be >= table.entropy
      expect(avg).to be < 3.0
    end
  end

  describe "#efficiency" do
    it "returns a value between 0 and 1 indicating proximity to entropy" do
      # ARRANGE / ACT
      eff = tree.efficiency

      # ASSERT
      expect(eff).to be_between(0.0, 1.0)
    end
  end

  context "with a single unique symbol" do
    let(:table) { CompressorHead::VLC::FrequencyTable.build("aaaa") }

    it "still assigns a valid code to the symbol" do
      # ARRANGE / ACT
      codes = tree.code_table

      # ASSERT
      expect(codes["a"]).to eq("0")
    end
  end
end
