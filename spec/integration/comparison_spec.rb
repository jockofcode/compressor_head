RSpec.describe "Cross-algorithm comparison" do
  let(:input)  { "TOBEORNOTTOBEORTOBEORNOT" }
  let(:corpus) { input }

  let(:huffman) { CompressorHead::VLC::HuffmanCoder.new(input) }

  let(:lz77) do
    CompressorHead::LZ::LZ77.new(window_size: 255, lookahead_size: 15).tap { |lz| lz.compress(input) }
  end

  let(:lzw) do
    CompressorHead::LZ::LZW.new.tap { |lz| lz.compress(input) }
  end

  let(:markov_result) do
    model = CompressorHead::Markov::Model.new(order: 1).train(corpus)
    coder = CompressorHead::Markov::ArithmeticCoder.new(model)
    { coder: coder, result: coder.encode(input), model: model }
  end

  it "all four approaches recover the original string without loss" do
    # ARRANGE — build all
    huff_decoded   = huffman.decode
    lz77_decoded   = lz77.decompress
    lzw_decoded    = lzw.decompress
    ac             = markov_result
    markov_decoded = ac[:coder].decode(ac[:result].value, model_input: input, length: input.length)

    # ASSERT
    expect(huff_decoded).to   eq(input)
    expect(lz77_decoded).to   eq(input)
    expect(lzw_decoded).to    eq(input)
    expect(markov_decoded).to eq(input)
  end

  it "all compression ratios are greater than 1 for repetitive input" do
    # ARRANGE
    huffman_ratio = huffman.compression_ratio
    lz77_ratio    = input.length.to_f / lz77.tokens.length
    lzw_ratio     = input.length.to_f / lzw.codes.length
    markov_ratio  = (input.length * 8).to_f / markov_result[:result].precision

    # ASSERT
    [huffman_ratio, lz77_ratio, lzw_ratio, markov_ratio].each do |ratio|
      expect(ratio).to be > 1.0
    end
  end

  it "Huffman code table covers exactly the symbols present in input" do
    # ARRANGE
    input_symbols = input.chars.uniq.sort

    # ACT
    code_symbols = huffman.tree.code_table.keys.sort

    # ASSERT
    expect(code_symbols).to eq(input_symbols)
  end

  it "LZ77 and LZW token/code counts decrease as input gets more repetitive" do
    # ARRANGE
    sparse   = "ABCDEFGHIJKLMNOPQRSTUVWX"  # no repetition, same length as input
    repeated = input                        # highly repetitive

    lz77_sparse   = CompressorHead::LZ::LZ77.new.tap { |lz| lz.compress(sparse) }
    lz77_repeated = CompressorHead::LZ::LZ77.new.tap { |lz| lz.compress(repeated) }

    lzw_sparse   = CompressorHead::LZ::LZW.new.tap { |lz| lz.compress(sparse) }
    lzw_repeated = CompressorHead::LZ::LZW.new.tap { |lz| lz.compress(repeated) }

    # ASSERT — repetitive input → fewer output units
    expect(lz77_repeated.tokens.length).to be < lz77_sparse.tokens.length
    expect(lzw_repeated.codes.length).to   be < lzw_sparse.codes.length
  end

  it "Markov model trained on input predicts its own symbols better than a foreign model" do
    # ARRANGE
    trained_model = CompressorHead::Markov::Model.new(order: 1).train(input)
    foreign_model = CompressorHead::Markov::Model.new(order: 1).train("xyzxyzxyzxyz")

    trained_coder = CompressorHead::Markov::ArithmeticCoder.new(trained_model)
    foreign_coder = CompressorHead::Markov::ArithmeticCoder.new(foreign_model)

    # ACT — encode a substring that both models will see
    sample = input[0, 8]
    trained_precision = trained_coder.encode(sample).precision
    foreign_precision = foreign_coder.encode(sample).precision

    # ASSERT — a model that knows the source needs fewer bits
    expect(trained_precision).to be < foreign_precision
  end
end
