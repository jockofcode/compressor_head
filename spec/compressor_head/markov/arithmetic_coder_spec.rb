RSpec.describe CompressorHead::Markov::ArithmeticCoder do
  let(:model) do
    CompressorHead::Markov::Model.new(order: 1).train("abcabcabcabc")
  end
  let(:coder) { described_class.new(model) }

  describe "#encode" do
    it "returns a Result with a value between 0 and 1" do
      # ARRANGE / ACT
      result = coder.encode("abc")

      # ASSERT
      expect(result.value).to be_between(0.0, 1.0)
    end

    it "returns a positive precision (bits needed)" do
      # ARRANGE / ACT
      result = coder.encode("abc")

      # ASSERT
      expect(result.precision).to be > 0
    end

    it "records one step per input symbol" do
      # ARRANGE / ACT
      result = coder.encode("abc")

      # ASSERT
      expect(result.steps.length).to eq(3)
    end

    it "never increases the interval across successive symbols" do
      # ARRANGE / ACT
      result = coder.encode("abc")

      # ASSERT — interval multiplies by probability (≤ 1) so it can only shrink or hold.
      # When a prediction is certain (prob=1.0) the interval stays the same, costing 0 bits.
      intervals = result.steps.map { |s| s[:interval] }
      intervals.each_cons(2) do |prev, curr|
        expect(curr).to be <= prev
      end
    end

    it "records the symbol and context at each step" do
      # ARRANGE / ACT
      result = coder.encode("abc")

      # ASSERT
      result.steps.each do |step|
        expect(step).to include(:symbol, :context, :low, :high, :interval)
      end
    end
  end

  describe "#decode" do
    it "reconstructs the original string from the encoded value" do
      # ARRANGE
      input  = "abc"
      result = coder.encode(input)

      # ACT
      decoded = coder.decode(result.value, model_input: input, length: input.length)

      # ASSERT
      expect(decoded).to eq(input)
    end
  end
end
