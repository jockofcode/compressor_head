RSpec.describe "Markov pipeline" do
  let(:corpus) { "the cat sat on the mat the rat sat on a mat" }
  let(:model)  { CompressorHead::Markov::Model.new(order: 1).train(corpus) }
  let(:coder)  { CompressorHead::Markov::ArithmeticCoder.new(model) }

  describe "Model → ArithmeticCoder" do
    it "encodes and decodes a string losslessly" do
      # ARRANGE
      input  = "the cat"

      # ACT
      result  = coder.encode(input)
      decoded = coder.decode(result.value, model_input: input, length: input.length)

      # ASSERT
      expect(decoded).to eq(input)
    end

    it "produces a value strictly between 0 and 1" do
      # ARRANGE / ACT
      result = coder.encode("the")

      # ASSERT
      expect(result.value).to be > 0.0
      expect(result.value).to be < 1.0
    end

    it "records one step per encoded symbol with narrowing or stable intervals" do
      # ARRANGE
      input = "sat"

      # ACT
      result = coder.encode(input)

      # ASSERT
      expect(result.steps.length).to eq(input.length)
      result.steps.each_cons(2) do |prev, curr|
        expect(curr[:interval]).to be <= prev[:interval]
      end
    end

    it "requires fewer bits when model transitions are more certain" do
      # ARRANGE
      # certain_model: "ab" alternates perfectly → after first char every step is prob 1.0
      certain_model = CompressorHead::Markov::Model.new(order: 1).train("ababababab")
      # uncertain_model: "a" can be followed by many different symbols
      uncertain_model = CompressorHead::Markov::Model.new(order: 1).train("abacadaeaf")

      certain_coder   = CompressorHead::Markov::ArithmeticCoder.new(certain_model)
      uncertain_coder = CompressorHead::Markov::ArithmeticCoder.new(uncertain_model)

      # ACT — encode the same string with both models
      certain_bits   = certain_coder.encode("ab").precision
      uncertain_bits = uncertain_coder.encode("ab").precision

      # ASSERT — certain model needs fewer bits because it can predict each symbol
      expect(certain_bits).to be < uncertain_bits
    end

    it "higher-order model trains successfully and has multi-character context keys" do
      # ARRANGE / ACT
      order2_model = CompressorHead::Markov::Model.new(order: 2).train(corpus)

      # ASSERT
      expect(order2_model.transitions.keys).to all(have_attributes(length: 2))
    end
  end
end
