RSpec.describe CompressorHead::ArithmeticCoder do
  let(:probs) { { "a" => 0.5, "b" => 0.25, "c" => 0.25 } }
  let(:coder) { described_class.new(probs) }

  describe "#encode" do
    it "returns a value between 0 and 1" do
      # ARRANGE / ACT
      result = coder.encode("abc")

      # ASSERT
      expect(result.value).to be_between(0.0, 1.0)
    end

    it "returns a positive precision" do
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
      result = coder.encode("abca")

      # ASSERT — interval = (high - low) multiplies by probability ≤ 1 each step
      result.steps.each_cons(2) do |prev, curr|
        expect(curr[:interval]).to be <= prev[:interval]
      end
    end

    it "assigns more precision to less probable symbol sequences" do
      # ARRANGE — "aaa" uses the highest-prob symbol; "bbb" uses a low-prob symbol
      aaa_bits = coder.encode("aaa").precision
      bbb_bits = coder.encode("bbb").precision

      # ASSERT — low-probability sequences need more bits
      expect(bbb_bits).to be > aaa_bits
    end

    it "records low, high, and interval at each step" do
      # ARRANGE / ACT
      result = coder.encode("ab")

      # ASSERT
      result.steps.each do |step|
        expect(step).to include(:symbol, :low, :high, :interval)
        expect(step[:interval]).to be_within(0.0001).of(step[:high] - step[:low])
      end
    end
  end

  describe "#decode" do
    it "recovers the original string from the encoded value" do
      # ARRANGE
      input  = "abc"
      result = coder.encode(input)

      # ACT
      decoded = coder.decode(result.value, length: input.length)

      # ASSERT
      expect(decoded).to eq(input)
    end

    it "round-trips a repeated symbol string" do
      # ARRANGE
      input  = "aaaa"
      result = coder.encode(input)

      # ACT / ASSERT
      expect(coder.decode(result.value, length: input.length)).to eq(input)
    end

    it "round-trips with a uniform distribution" do
      # ARRANGE
      uniform = described_class.new({ "x" => 0.5, "y" => 0.5 })
      input   = "xyxy"
      result  = uniform.encode(input)

      # ACT / ASSERT
      expect(uniform.decode(result.value, length: input.length)).to eq(input)
    end
  end

  describe "#update_range" do
    it "narrows [low, high] to the sub-interval for the given symbol" do
      # ARRANGE — probs: "a"=>[0, 0.5), "b"=>[0.5, 0.75), "c"=>[0.75, 1.0)

      # ACT
      low, high = coder.update_range(0.0, 1.0, "a")

      # ASSERT
      expect(low).to  be_within(0.0001).of(0.0)
      expect(high).to be_within(0.0001).of(0.5)
    end

    it "scales correctly when already inside a narrowed range" do
      # ARRANGE
      low, high = coder.update_range(0.0, 0.5, "b")

      # ASSERT — "b" occupies [0.5, 0.75) of the full range;
      # scaled into [0, 0.5) that becomes [0.25, 0.375)
      expect(low).to  be_within(0.0001).of(0.25)
      expect(high).to be_within(0.0001).of(0.375)
    end

    it "raises ArgumentError for an unknown symbol" do
      # ARRANGE / ACT / ASSERT
      expect { coder.update_range(0.0, 1.0, "z") }.to raise_error(ArgumentError)
    end
  end

  describe "#symbol_at" do
    it "returns the symbol whose interval contains the given position" do
      # ARRANGE — "a"=>[0, 0.5), "b"=>[0.5, 0.75), "c"=>[0.75, 1.0)

      # ACT / ASSERT
      expect(coder.symbol_at(0.25)).to eq("a")
      expect(coder.symbol_at(0.60)).to eq("b")
      expect(coder.symbol_at(0.80)).to eq("c")
    end

    it "returns nil for a position outside [0, 1)" do
      # ARRANGE / ACT / ASSERT
      expect(coder.symbol_at(1.5)).to be_nil
    end
  end

  describe "#interval_for" do
    it "returns the [low, high) interval assigned to a symbol" do
      # ARRANGE / ACT
      low, high = coder.interval_for("a")

      # ASSERT
      expect(low).to  be_within(0.0001).of(0.0)
      expect(high).to be_within(0.0001).of(0.5)
    end

    it "assigns contiguous non-overlapping intervals that span [0, 1)" do
      # ARRANGE / ACT
      intervals = probs.keys.map { |s| coder.interval_for(s) }

      # ASSERT — each interval starts where the previous ended
      intervals.each_cons(2) do |(_, prev_high), (curr_low, _)|
        expect(curr_low).to be_within(0.0001).of(prev_high)
      end
      expect(intervals.last.last).to be_within(0.0001).of(1.0)
    end

    it "raises ArgumentError for an unknown symbol" do
      # ARRANGE / ACT / ASSERT
      expect { coder.interval_for("z") }.to raise_error(ArgumentError)
    end
  end
end
